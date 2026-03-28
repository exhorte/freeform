package com.freeform.app

import android.app.*
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.Log
import android.view.*
import android.widget.*
import androidx.core.app.NotificationCompat

class OverlayService : Service() {

    companion object {
        const val TAG = "FreeformOverlay"
        const val CHANNEL_ID = "freeform_overlay"
        const val NOTIF_ID = 1001

        // Actions broadcast → MainActivity → Flutter
        const val ACTION_CAPTURE    = "com.freeform.app.ACTION_CAPTURE"
        const val ACTION_RECORD     = "com.freeform.app.ACTION_RECORD"
        const val ACTION_SCAN       = "com.freeform.app.ACTION_SCAN"
        const val ACTION_SELECTION  = "com.freeform.app.ACTION_SELECTION"
        const val ACTION_STOP       = "com.freeform.app.ACTION_STOP"
        const val EXTRA_MODE        = "mode"

        @Volatile var isRunning = false
    }

    private lateinit var windowManager: WindowManager
    private var overlayView: LinearLayout? = null
    private var subMenuView: LinearLayout? = null
    private var overlayParams: WindowManager.LayoutParams? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    private var currentTool = "scan"
    private var isSubMenuOpen = false

    // Drag state
    private var dragStartY = 0f
    private var paramStartY = 0
    private var wasDragging = false

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        createNotifChannel()
        startForeground(NOTIF_ID, buildNotif())
        isRunning = true
        Log.d(TAG, "OverlayService created")
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val action = intent?.action
        Log.d(TAG, "onStartCommand action=$action")

        if (action == "STOP") {
            stopSelf()
            return START_NOT_STICKY
        }

        // IMPORTANT : ne pas recréer la vue si elle existe déjà
        if (overlayView != null) {
            Log.d(TAG, "Overlay already visible, skipping creation")
            return START_STICKY
        }

        currentTool = intent?.getStringExtra("toolMode") ?: "scan"
        mainHandler.post { createAndAttachOverlay() }
        return START_STICKY
    }

    private fun createAndAttachOverlay() {
        if (overlayView != null) return

        // ── Paramètres WindowManager ──────────────────────────────────────
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            else
                @Suppress("DEPRECATION") WindowManager.LayoutParams.TYPE_PHONE,
            // FLAG_NOT_FOCUSABLE seul suffit.
            // NE PAS ajouter FLAG_NOT_TOUCH_MODAL sinon les touches
            // passent directement à travers vers l'app en dessous.
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = 0
            y = 0
        }
        overlayParams = params

        // ── Conteneur racine ──────────────────────────────────────────────
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            // Fond transparent sur le conteneur racine
            setBackgroundColor(Color.TRANSPARENT)
        }

        // ── Barre principale ──────────────────────────────────────────────
        val bar = buildMainBar()
        root.addView(bar)

        // ── Sous-menu (caché) ─────────────────────────────────────────────
        val sub = buildSubMenu()
        sub.visibility = View.GONE
        root.addView(sub)
        subMenuView = sub

        // ── Drag vertical sur la BARRE UNIQUEMENT ─────────────────────────
        bar.setOnTouchListener { _, event ->
            handleBarTouch(event, root, params)
        }

        overlayView = root
        try {
            windowManager.addView(root, params)
            Log.d(TAG, "Overlay added to WindowManager ✓")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to add overlay: ${e.message}")
            overlayView = null
        }
    }

    // ── Gestion du drag et des taps sur la barre ──────────────────────────
    private fun handleBarTouch(
        event: MotionEvent,
        root: LinearLayout,
        params: WindowManager.LayoutParams
    ): Boolean {
        when (event.action) {
            MotionEvent.ACTION_DOWN -> {
                dragStartY = event.rawY
                paramStartY = params.y
                wasDragging = false
                return false  // laisser passer aux enfants
            }
            MotionEvent.ACTION_MOVE -> {
                val deltaY = (event.rawY - dragStartY).toInt()
                if (!wasDragging && Math.abs(deltaY) > 8) {
                    wasDragging = true
                }
                if (wasDragging) {
                    val screenH = resources.displayMetrics.heightPixels
                    params.y = (paramStartY + deltaY).coerceIn(0, screenH - 160)
                    try {
                        windowManager.updateViewLayout(root, params)
                    } catch (e: Exception) { /* ignore */ }
                    return true
                }
                return false
            }
            MotionEvent.ACTION_UP -> {
                return wasDragging  // consommer si drag, sinon laisser le clic aux enfants
            }
        }
        return false
    }

    // ── Construction de la barre principale ──────────────────────────────
    private fun buildMainBar(): LinearLayout {
        val bar = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setBackgroundColor(Color.parseColor("#F0111111"))
            // Taille fixe : toujours 52dp de haut
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dpToPx(52)
            )
            // CRITIQUE : clickable=true pour que les enfants reçoivent les touches
            isClickable = false
            isFocusable = false
        }

        // Handle drag visuel
        val handle = View(this).apply {
            setBackgroundColor(Color.parseColor("#40FFFFFF"))
            layoutParams = LinearLayout.LayoutParams(dpToPx(3), dpToPx(20)).apply {
                setMargins(dpToPx(10), dpToPx(16), dpToPx(6), dpToPx(16))
            }
        }
        bar.addView(handle)

        // Bouton CAPTURE
        val btnCapture = makeToolButton("📷", "capture")
        btnCapture.setOnClickListener {
            if (!wasDragging) {
                Log.d(TAG, "CAPTURE clicked")
                currentTool = "capture"
                toggleSubMenu()
            }
        }
        bar.addView(btnCapture)

        // Bouton RECORD
        val btnRecord = makeToolButton("⏺", "record")
        btnRecord.setOnClickListener {
            if (!wasDragging) {
                Log.d(TAG, "RECORD clicked")
                currentTool = "record"
                toggleSubMenu()
            }
        }
        bar.addView(btnRecord)

        // Divider
        bar.addView(makeDivider())

        // Bouton SCAN / OCR
        val btnScan = makeToolButton("🔍", "scan")
        btnScan.setOnClickListener {
            if (!wasDragging) {
                Log.d(TAG, "SCAN clicked → sending ACTION_SCAN")
                currentTool = "scan"
                closeSubMenu()
                // Ferme l'overlay visuellement et lance le mode scan dans Flutter
                sendActionToFlutter(ACTION_SCAN, "rectangle")
            }
        }
        bar.addView(btnScan)

        // Spacer
        bar.addView(Space(this).apply {
            layoutParams = LinearLayout.LayoutParams(0, 1, 1f)
        })

        // Divider
        bar.addView(makeDivider())

        // Bouton CLOSE
        val btnClose = makeToolButton("✕", "close")
        btnClose.setOnClickListener {
            if (!wasDragging) {
                Log.d(TAG, "CLOSE clicked")
                sendActionToFlutter(ACTION_STOP, "")
                stopSelf()
            }
        }
        bar.addView(btnClose)

        return bar
    }

    // ── Construction du sous-menu ─────────────────────────────────────────
    private fun buildSubMenu(): LinearLayout {
        val menu = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(Color.parseColor("#F0191919"))
            layoutParams = LinearLayout.LayoutParams(
                dpToPx(200),
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply {
                setMargins(dpToPx(16), 0, 0, 0)
            }
        }
        return menu
    }

    private fun populateSubMenu() {
        val menu = subMenuView ?: return
        menu.removeAllViews()

        val options = when (currentTool) {
            "record" -> listOf(
                Triple("□  Rectangle",  "rectangle",  ACTION_RECORD),
                Triple("⊡  Plein écran","fullscreen", ACTION_RECORD)
            )
            else -> listOf(  // capture
                Triple("□  Rectangle",  "rectangle",  ACTION_CAPTURE),
                Triple("⊞  Plein écran","fullscreen", ACTION_CAPTURE),
                Triple("✏  Libre",       "freeform",   ACTION_CAPTURE),
                Triple("⧉  Fenêtre",    "window",     ACTION_CAPTURE)
            )
        }

        options.forEach { (label, mode, action) ->
            val item = TextView(this).apply {
                text = label
                setTextColor(Color.WHITE)
                textSize = 14f
                setPadding(dpToPx(18), dpToPx(13), dpToPx(28), dpToPx(13))
                isClickable = true
                isFocusable = true
                setOnClickListener {
                    Log.d(TAG, "SubMenu selected: mode=$mode action=$action")
                    closeSubMenu()
                    sendActionToFlutter(action, mode)
                }
            }
            menu.addView(item)
        }
    }

    private fun toggleSubMenu() {
        if (isSubMenuOpen) {
            closeSubMenu()
        } else {
            populateSubMenu()
            subMenuView?.visibility = View.VISIBLE
            isSubMenuOpen = true
            refreshOverlayLayout()
        }
    }

    private fun closeSubMenu() {
        subMenuView?.visibility = View.GONE
        isSubMenuOpen = false
        refreshOverlayLayout()
    }

    private fun refreshOverlayLayout() {
        val root = overlayView ?: return
        val params = overlayParams ?: return
        try {
            // Force le WindowManager à recalculer la taille wrap_content
            windowManager.updateViewLayout(root, params)
        } catch (e: Exception) {
            Log.e(TAG, "refreshOverlayLayout error: ${e.message}")
        }
    }

    // ── Envoi d'action vers Flutter via MainActivity ──────────────────────
    // On ne peut pas appeler le MethodChannel directement depuis le Service.
    // On envoie un broadcast local que MainActivity reçoit et
    // relaie à Flutter via FreeformMethodChannel.
    private fun sendActionToFlutter(action: String, mode: String) {
        Log.d(TAG, "sendActionToFlutter action=$action mode=$mode")
        val intent = Intent(action).apply {
            putExtra(EXTRA_MODE, mode)
            setPackage(packageName)
        }
        sendBroadcast(intent)
    }

    // ── Utilitaires UI ────────────────────────────────────────────────────
    private fun makeToolButton(emoji: String, tag: String): TextView {
        return TextView(this).apply {
            text = emoji
            textSize = 19f
            gravity = Gravity.CENTER
            setTag(tag)
            isClickable = true
            isFocusable = true
            layoutParams = LinearLayout.LayoutParams(dpToPx(50), dpToPx(52))
        }
    }

    private fun makeDivider(): View = View(this).apply {
        setBackgroundColor(Color.parseColor("#25FFFFFF"))
        layoutParams = LinearLayout.LayoutParams(dpToPx(1), dpToPx(26)).apply {
            setMargins(0, dpToPx(13), 0, dpToPx(13))
        }
    }

    private fun dpToPx(dp: Int): Int =
        (dp * resources.displayMetrics.density).toInt()

    // ── Cycle de vie ──────────────────────────────────────────────────────
    override fun onDestroy() {
        isRunning = false
        mainHandler.removeCallbacksAndMessages(null)
        overlayView?.let {
            try { windowManager.removeView(it) } catch (e: Exception) { }
        }
        overlayView = null
        subMenuView = null
        overlayParams = null
        Log.d(TAG, "OverlayService destroyed")
        super.onDestroy()
    }

    private fun createNotifChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel(
                CHANNEL_ID, "Freeform Overlay",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                setShowBadge(false)
                description = "Barre d'outils Freeform"
            }
            (getSystemService(NOTIFICATION_SERVICE) as NotificationManager)
                .createNotificationChannel(ch)
        }
    }

    private fun buildNotif(): Notification {
        val stopIntent = PendingIntent.getService(
            this, 0,
            Intent(this, OverlayService::class.java).apply { action = "STOP" },
            PendingIntent.FLAG_IMMUTABLE
        )
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Freeform actif")
            .setContentText("Barre flottante active")
            .setSmallIcon(android.R.drawable.ic_menu_camera)
            .addAction(android.R.drawable.ic_delete, "Arrêter", stopIntent)
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
    }
}
