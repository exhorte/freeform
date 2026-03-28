package com.freeform.app

import android.app.*
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.PixelFormat
import android.hardware.display.DisplayManager
import android.hardware.display.VirtualDisplay
import android.media.ImageReader
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.os.Build
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat
import java.io.File
import java.io.FileOutputStream

/**
 * Service MediaProjection conforme Android 14+.
 * - foregroundServiceType="mediaProjection" déclaré dans AndroidManifest
 * - Jeton à usage unique, demandé à chaque session
 * - Throttling des frames pour l'OCR temps réel
 */
class MediaProjectionService : Service() {

    companion object {
        const val TAG = "FreeformProjection"
        const val CHANNEL_ID = "freeform_projection"
        const val NOTIF_ID = 1002
        const val TARGET_WIDTH = 720   // Résolution de travail
        const val TARGET_HEIGHT = 1280
        const val FRAME_INTERVAL_MS = 200L // ~5 fps pour l'OCR
    }

    private var mediaProjection: MediaProjection? = null
    private var virtualDisplay: VirtualDisplay? = null
    private var imageReader: ImageReader? = null
    private var lastFrameTime = 0L

    // Callback pour envoyer le texte OCR à Flutter
    var onTextExtracted: ((String) -> Unit)? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        createNotifChannel()
        startForeground(NOTIF_ID, buildNotif())
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val resultCode = intent?.getIntExtra("resultCode", -1) ?: -1
        val data = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent?.getParcelableExtra("data", Intent::class.java)
        } else {
            @Suppress("DEPRECATION") intent?.getParcelableExtra("data")
        }

        if (resultCode != -1 && data != null) {
            initProjection(resultCode, data)
        }
        return START_NOT_STICKY // Ne pas redémarrer automatiquement
    }

    private fun initProjection(resultCode: Int, data: Intent) {
        val manager = getSystemService(MEDIA_PROJECTION_SERVICE) as MediaProjectionManager

        // Android 14+ : callback obligatoire pour la gestion du cycle de vie
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            mediaProjection = manager.getMediaProjection(resultCode, data)
            mediaProjection?.registerCallback(object : MediaProjection.Callback() {
                override fun onStop() {
                    Log.d(TAG, "MediaProjection arrêtée par le système")
                    cleanup()
                }
            }, null)
        } else {
            mediaProjection = manager.getMediaProjection(resultCode, data)
        }

        setupImageReader()
    }

    private fun setupImageReader() {
        imageReader = ImageReader.newInstance(
            TARGET_WIDTH, TARGET_HEIGHT,
            PixelFormat.RGBA_8888, 2
        )

        imageReader?.setOnImageAvailableListener({ reader ->
            val now = System.currentTimeMillis()
            if (now - lastFrameTime < FRAME_INTERVAL_MS) {
                reader.acquireLatestImage()?.close() // Discard frame trop récent
                return@setOnImageAvailableListener
            }
            lastFrameTime = now

            val image = reader.acquireLatestImage() ?: return@setOnImageAvailableListener
            try {
                val planes = image.planes
                val buffer = planes[0].buffer
                val pixelStride = planes[0].pixelStride
                val rowStride = planes[0].rowStride
                val rowPadding = rowStride - pixelStride * TARGET_WIDTH
                val bmp = Bitmap.createBitmap(
                    TARGET_WIDTH + rowPadding / pixelStride,
                    TARGET_HEIGHT, Bitmap.Config.ARGB_8888
                )
                bmp.copyPixelsFromBuffer(buffer)
                // Envoyer à OCR via callback ou channel
                processFrameForOCR(bmp)
            } finally {
                image.close()
            }
        }, null)

        val metrics = resources.displayMetrics
        virtualDisplay = mediaProjection?.createVirtualDisplay(
            "FreeformCapture",
            TARGET_WIDTH, TARGET_HEIGHT,
            metrics.densityDpi,
            DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR,
            imageReader?.surface, null, null
        )
    }

    private fun processFrameForOCR(bitmap: Bitmap) {
        // Cette méthode sera appelée depuis OCRService via binding ou BroadcastReceiver
        // Pour le MVP : sauvegarder en temp et notifier Flutter via MethodChannel
        val tempFile = File(cacheDir, "freeform_frame.png")
        FileOutputStream(tempFile).use { bitmap.compress(Bitmap.CompressFormat.PNG, 85, it) }
        Log.d(TAG, "Frame prête pour OCR : ${tempFile.absolutePath}")
    }

    fun captureCurrentFrame(cropRect: android.graphics.Rect? = null): Bitmap? {
        val image = imageReader?.acquireLatestImage() ?: return null
        return try {
            val planes = image.planes
            val buffer = planes[0].buffer
            val pixelStride = planes[0].pixelStride
            val rowStride = planes[0].rowStride
            val rowPadding = rowStride - pixelStride * TARGET_WIDTH
            val full = Bitmap.createBitmap(
                TARGET_WIDTH + rowPadding / pixelStride,
                TARGET_HEIGHT, Bitmap.Config.ARGB_8888
            )
            full.copyPixelsFromBuffer(buffer)
            cropRect?.let { Bitmap.createBitmap(full, it.left, it.top, it.width(), it.height()) }
                ?: full
        } finally {
            image.close()
        }
    }

    private fun cleanup() {
        virtualDisplay?.release()
        imageReader?.close()
        mediaProjection?.stop()
        virtualDisplay = null
        imageReader = null
        mediaProjection = null
        stopSelf()
    }

    override fun onDestroy() {
        cleanup()
        super.onDestroy()
    }

    private fun createNotifChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel(CHANNEL_ID, "Capture écran",
                NotificationManager.IMPORTANCE_LOW).apply {
                setShowBadge(false)
                description = "Enregistrement/capture en cours"
            }
            (getSystemService(NOTIFICATION_SERVICE) as NotificationManager)
                .createNotificationChannel(ch)
        }
    }

    private fun buildNotif() = NotificationCompat.Builder(this, CHANNEL_ID)
        .setContentTitle("Freeform — Capture active")
        .setContentText("L'écran est en cours de capture")
        .setSmallIcon(android.R.drawable.ic_menu_camera)
        .setOngoing(true)
        .setPriority(NotificationCompat.PRIORITY_LOW)
        .build()
}
