package ir.agrinest.agrinesro_nutrition

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val preferences = getSharedPreferences("agrinesro_ui", MODE_PRIVATE)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "agrinesro/ui_language")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "get" -> result.success(preferences.getString("language", "fa"))
                    "set" -> {
                        val language = call.arguments as? String
                        if (language == "fa" || language == "en") {
                            preferences.edit().putString("language", language).apply()
                            result.success(null)
                        } else {
                            result.error("INVALID_LANGUAGE", "Unsupported interface language", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
