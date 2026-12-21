package dev.nylo.support

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding

/** The Nylo Support plugin for Android. */
class NyloSupportPlugin : FlutterPlugin, ActivityAware {
    private var screenPolicy: ScreenPolicyHandler? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        screenPolicy = ScreenPolicyHandler(binding.applicationContext, binding.binaryMessenger)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        screenPolicy?.dispose()
        screenPolicy = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        screenPolicy?.attach(binding.activity)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        screenPolicy?.detach()
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        screenPolicy?.attach(binding.activity)
    }

    override fun onDetachedFromActivity() {
        screenPolicy?.detach()
    }
}
