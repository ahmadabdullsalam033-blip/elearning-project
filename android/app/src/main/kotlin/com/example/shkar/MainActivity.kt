package com.example.shkar

import android.content.Context
import android.hardware.display.DisplayManager
import android.os.Build
import android.os.Bundle
import android.view.Display
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.EventChannel

class MainActivity : FlutterActivity() {
    private val SECURITY_CHANNEL = "com.sheekar/screen_security"
    private val CAPTURE_EVENT_CHANNEL = "com.sheekar/screen_capture"
    private var displayManager: DisplayManager? = null
    private var eventSink: EventChannel.EventSink? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Method channel for secure flag
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SECURITY_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "enableSecure" -> {
                        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        result.success(true)
                    }
                    "disableSecure" -> {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        result.success(true)
                    }
                    "isCapturing" -> {
                        result.success(isScreenBeingRecorded())
                    }
                    else -> result.notImplemented()
                }
            }

        // Event channel for continuous capture detection
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, CAPTURE_EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                    startMonitoring()
                }
                override fun onCancel(arguments: Any?) {
                    stopMonitoring()
                    eventSink = null
                }
            })
    }

    private fun isScreenBeingRecorded(): Boolean {
        return try {
            val dm = getSystemService(Context.DISPLAY_SERVICE) as DisplayManager
            val displays = dm.displays
            for (display in displays) {
                if (display.displayId != Display.DEFAULT_DISPLAY) {
                    // External display found - could be screen mirroring/casting
                    return true
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    if (display.flags and Display.FLAG_PRESENTATION != 0) return true
                }
            }
            false
        } catch (e: Exception) { false }
    }

    private var monitorThread: Thread? = null
    private var isMonitoring = false

    private fun startMonitoring() {
        isMonitoring = true
        monitorThread = Thread {
            var lastState = false
            while (isMonitoring) {
                val currentState = isScreenBeingRecorded()
                if (currentState != lastState) {
                    lastState = currentState
                    runOnUiThread {
                        eventSink?.success(currentState)
                    }
                }
                Thread.sleep(1000)
            }
        }
        monitorThread?.start()
    }

    private fun stopMonitoring() {
        isMonitoring = false
        monitorThread?.interrupt()
        monitorThread = null
    }
}
