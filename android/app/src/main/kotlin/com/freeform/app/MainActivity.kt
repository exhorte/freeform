package com.freeform.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        const val TAG = "FreeformMain"
        const val CHANNEL = "com.freeform.app/overlay"
        const val MEDIA_PROJECTION_REQUEST_CODE = 1001
    }

    private var flutterChannel: MethodChannel? = null
    private var pendingProjectionResult: MethodChannel.Result? = null

    // Reçoit les actions depuis OverlayService et les relaie à Flutter
    private val overlayReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            val mode = intent.getStringExtra(OverlayService.EXTRA_MODE) ?: ""
            Log.d(TAG, "overlayReceiver: action=${intent.action} mode=$mode")

            val eventData = mapOf(
                "action" to (intent.action ?: ""),
                "mode" to mode
            )
            // Envoie l'événement à Flutter sur le thread principal
            runOnUiThread {
                flutterChannel?.invokeMethod("onOverlayAction", eventData)
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        registerOverlayReceiver()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        flutterChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger, CHANNEL
        )

        flutterChannel?.setMethodCallHandler { call, result ->
            Log.d(TAG, "MethodCall: ${call.method}")
            when (call.method) {

                "checkOverlayPermission" -> {
                    result.success(canDrawOverlays())
                }

                "requestOverlayPermission" -> {
                    requestOverlayPermission()
                    result.success(null)
                }

                "startOverlayService" -> {
                    if (!canDrawOverlays()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    // IMPORTANT : ne démarrer que si pas déjà en cours
                    if (!OverlayService.isRunning) {
                        val toolMode = call.argument<String>("toolMode") ?: "scan"
                        val i = Intent(this, OverlayService::class.java)
                            .putExtra("toolMode", toolMode)
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                            startForegroundService(i)
                        else
                            startService(i)
                        Log.d(TAG, "OverlayService started")
                    } else {
                        Log.d(TAG, "OverlayService already running, skip")
                    }
                    result.success(true)
                }

                "stopOverlayService" -> {
                    stopService(Intent(this, OverlayService::class.java))
                    stopService(Intent(this, MediaProjectionService::class.java))
                    result.success(true)
                }

                "requestMediaProjection" -> {
                    pendingProjectionResult = result
                    val manager = getSystemService(MEDIA_PROJECTION_SERVICE)
                        as android.media.projection.MediaProjectionManager
                    startActivityForResult(
                        manager.createScreenCaptureIntent(),
                        MEDIA_PROJECTION_REQUEST_CODE
                    )
                }

                "getScreenDimensions" -> {
                    val m = resources.displayMetrics
                    result.success(mapOf(
                        "width" to m.widthPixels,
                        "height" to m.heightPixels,
                        "density" to m.density
                    ))
                }

                else -> result.notImplemented()
            }
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == MEDIA_PROJECTION_REQUEST_CODE) {
            if (resultCode == RESULT_OK && data != null) {
                val i = Intent(this, MediaProjectionService::class.java).apply {
                    putExtra("resultCode", resultCode)
                    putExtra("data", data)
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                    startForegroundService(i)
                else
                    startService(i)
                pendingProjectionResult?.success(true)
            } else {
                pendingProjectionResult?.success(false)
            }
            pendingProjectionResult = null
        }
    }

    private fun registerOverlayReceiver() {
        val filter = IntentFilter().apply {
            addAction(OverlayService.ACTION_CAPTURE)
            addAction(OverlayService.ACTION_RECORD)
            addAction(OverlayService.ACTION_SCAN)
            addAction(OverlayService.ACTION_SELECTION)
            addAction(OverlayService.ACTION_STOP)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(overlayReceiver, filter, RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(overlayReceiver, filter)
        }
    }

    override fun onDestroy() {
        try { unregisterReceiver(overlayReceiver) } catch (e: Exception) { }
        super.onDestroy()
    }

    private fun canDrawOverlays(): Boolean =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M)
            Settings.canDrawOverlays(this)
        else true

    private fun requestOverlayPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            startActivity(Intent(
                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                Uri.parse("package:$packageName")
            ))
        }
    }
}
