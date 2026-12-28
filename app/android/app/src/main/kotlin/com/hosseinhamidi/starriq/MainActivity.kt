package com.hosseinhamidi.starriq

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var nativePlugin: StarrNativePlugin? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            StarrNativePlugin.CHANNEL_NAME
        )
        val plugin = StarrNativePlugin(this, channel)
        channel.setMethodCallHandler(plugin)
        nativePlugin = plugin
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        val handled = nativePlugin?.onActivityResult(requestCode, resultCode, data) ?: false
        if (!handled) {
            super.onActivityResult(requestCode, resultCode, data)
        }
    }

    override fun onDestroy() {
        nativePlugin?.dispose()
        nativePlugin = null
        super.onDestroy()
    }
}
