package dev.nylo.support

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.view.Window
import android.view.WindowManager
import androidx.annotation.RequiresApi
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.function.Consumer

/**
 * Screen policies on Android: sets FLAG_SECURE on the app's window, and
 * reports screenshots (Android 14+) and recordings (Android 15+).
 *
 * Every call is safe to repeat. The flag is applied again when Android
 * recreates the activity, e.g. on rotation.
 */
class ScreenPolicyHandler(
    private val context: Context,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    private val channel = MethodChannel(messenger, "nylo_support/screen_policy")
    private val events = EventChannel(messenger, "nylo_support/screen_policy/events")
    private var sink: EventChannel.EventSink? = null
    private var activity: Activity? = null

    private var active = false
    private var secure = false
    private var securedWindow: Window? = null
    private var detecting = false
    private var recording = false

    // Typed as Any so these classes are only loaded on versions that have them.
    private var screenshotCallback: Any? = null
    private var recordingCallback: Any? = null

    init {
        channel.setMethodCallHandler(this)
        events.setStreamHandler(this)
    }

    fun attach(activity: Activity) {
        this.activity = activity
        applyFlag()
        syncCallbacks()
    }

    fun detach() {
        unregisterCallbacks()
        releaseSecureFlag()
        activity = null
    }

    fun dispose() {
        detach()
        channel.setMethodCallHandler(null)
        events.setStreamHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "capabilities" -> result.success(capabilities())
                "apply" -> {
                    active = call.argument<Boolean>("active") == true
                    secure = call.argument<Boolean>("secure") == true
                    val applied = applyFlag()
                    syncCallbacks()
                    result.success(applied && secure)
                }
                // FLAG_SECURE already blanks captures and the app switcher.
                "setPrivacyView" -> result.success(null)
                "setDetecting" -> {
                    detecting = call.argument<Boolean>("on") == true
                    syncCallbacks()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.error("screen_policy", e.message, null)
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        sink = events
    }

    override fun onCancel(arguments: Any?) {
        sink = null
    }

    private fun capabilities(): Map<String, Any> = mapOf(
        "osVersion" to Build.VERSION.SDK_INT.toString(),
        "canBlockScreenshots" to (activity != null),
        "canDetectScreenshots" to canDetectScreenshots(),
        "canDetectRecording" to canDetectRecording(),
        "isRecording" to recording,
    )

    /** Preserves FLAG_SECURE when the host app already protects the window. */
    private fun applyFlag(): Boolean {
        val window = activity?.window ?: return false
        if (!secure) {
            releaseSecureFlag()
            return true
        }

        if (securedWindow !== window) releaseSecureFlag()
        val flag = WindowManager.LayoutParams.FLAG_SECURE
        if ((window.attributes.flags and flag) == 0) {
            window.addFlags(flag)
            securedWindow = window
        }
        return true
    }

    private fun releaseSecureFlag() {
        securedWindow?.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        securedWindow = null
    }

    private fun granted(permission: String): Boolean =
        context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED

    private fun canDetectScreenshots(): Boolean =
        Build.VERSION.SDK_INT >= 34 && granted(Manifest.permission.DETECT_SCREEN_CAPTURE)

    private fun canDetectRecording(): Boolean =
        Build.VERSION.SDK_INT >= 35 && granted(Manifest.permission.DETECT_SCREEN_RECORDING)

    /** Listens while the app wants reports, or while a policy needs to know about recordings. */
    private fun syncCallbacks() {
        val activity = activity ?: return
        val wantScreenshots = detecting && canDetectScreenshots()
        val wantRecordings = (detecting || active) && canDetectRecording()

        if (Build.VERSION.SDK_INT >= 34) {
            if (wantScreenshots && screenshotCallback == null) {
                screenshotCallback = Api34.register(activity) { send("screenshot") }
            } else if (!wantScreenshots && screenshotCallback != null) {
                Api34.unregister(activity, screenshotCallback)
                screenshotCallback = null
            }
        }
        if (Build.VERSION.SDK_INT >= 35) {
            if (wantRecordings && recordingCallback == null) {
                recordingCallback = Api35.register(activity) { visible -> onRecording(visible) }
            } else if (!wantRecordings && recordingCallback != null) {
                Api35.unregister(activity, recordingCallback)
                recordingCallback = null
                onRecording(false)
            }
        }
    }

    private fun unregisterCallbacks() {
        val activity = activity ?: return
        if (Build.VERSION.SDK_INT >= 34 && screenshotCallback != null) {
            Api34.unregister(activity, screenshotCallback)
        }
        if (Build.VERSION.SDK_INT >= 35 && recordingCallback != null) {
            Api35.unregister(activity, recordingCallback)
        }
        screenshotCallback = null
        recordingCallback = null
    }

    private fun onRecording(visible: Boolean) {
        if (visible == recording) return
        recording = visible
        send(if (visible) "recordingStarted" else "recordingStopped")
    }

    private fun send(type: String) {
        val event = mapOf("type" to type, "at" to System.currentTimeMillis())
        activity?.runOnUiThread { sink?.success(event) } ?: sink?.success(event)
    }

    @RequiresApi(34)
    private object Api34 {
        fun register(activity: Activity, onShot: () -> Unit): Any {
            val callback = Activity.ScreenCaptureCallback { onShot() }
            activity.registerScreenCaptureCallback(activity.mainExecutor, callback)
            return callback
        }

        fun unregister(activity: Activity, callback: Any?) {
            (callback as? Activity.ScreenCaptureCallback)?.let {
                activity.unregisterScreenCaptureCallback(it)
            }
        }
    }

    @RequiresApi(35)
    private object Api35 {
        fun register(activity: Activity, onChange: (Boolean) -> Unit): Any {
            val callback = Consumer<Int> { state ->
                onChange(state == WindowManager.SCREEN_RECORDING_STATE_VISIBLE)
            }
            val initial = activity.windowManager.addScreenRecordingCallback(
                activity.mainExecutor,
                callback,
            )
            onChange(initial == WindowManager.SCREEN_RECORDING_STATE_VISIBLE)
            return callback
        }

        fun unregister(activity: Activity, callback: Any?) {
            @Suppress("UNCHECKED_CAST")
            (callback as? Consumer<Int>)?.let {
                activity.windowManager.removeScreenRecordingCallback(it)
            }
        }
    }
}
