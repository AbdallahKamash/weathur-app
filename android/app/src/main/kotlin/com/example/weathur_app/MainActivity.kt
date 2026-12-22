package com.example.weathur_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val app = applicationContext
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "weathur/widgets")
            .setMethodCallHandler { call, result ->
                if (call.method != "save") return@setMethodCallHandler result.notImplemented()
                try {
                    Widgets.save(app, WidgetData(JSONObject(call.arguments as String)))
                    Widgets.updateAll(app)
                    result.success(null)
                } catch (e: Exception) {
                    result.error("widgets", e.javaClass.simpleName, null)
                }
            }
    }
}
