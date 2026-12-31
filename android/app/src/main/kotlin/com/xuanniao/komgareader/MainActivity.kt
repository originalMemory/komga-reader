package com.xuanniao.komgareader

import android.graphics.fonts.FontStyle
import android.graphics.fonts.SystemFonts
import android.provider.Settings
import android.view.ViewGroup
import android.view.WindowManager.LayoutParams
import android.webkit.WebView
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var originalBrightness: Float? = null
    private var addedKeepScreenOn = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "komga/reader").setMethodCallHandler { call, result ->
            if (call.method == "screenBrightness") {
                val value = window.attributes.screenBrightness
                result.success(if (value >= 0) value.toDouble() else Settings.System.getInt(contentResolver, Settings.System.SCREEN_BRIGHTNESS) / 255.0)
                return@setMethodCallHandler
            }
            if (call.method == "readingScreen") {
                val awake = call.argument<Boolean>("awake")!!
                val brightness = call.argument<Double>("brightness")
                val attributes = window.attributes
                if (awake && attributes.flags and LayoutParams.FLAG_KEEP_SCREEN_ON == 0) {
                    addedKeepScreenOn = true
                    attributes.flags = attributes.flags or LayoutParams.FLAG_KEEP_SCREEN_ON
                } else if (!awake && addedKeepScreenOn) {
                    attributes.flags = attributes.flags and LayoutParams.FLAG_KEEP_SCREEN_ON.inv()
                    addedKeepScreenOn = false
                }
                if (brightness != null) {
                    if (originalBrightness == null) originalBrightness = attributes.screenBrightness
                    attributes.screenBrightness = brightness.toFloat()
                } else {
                    originalBrightness?.let { attributes.screenBrightness = it }
                    originalBrightness = null
                }
                window.attributes = attributes
                result.success(null)
                return@setMethodCallHandler
            }
            if (call.method == "systemFonts") {
                result.success(systemFonts())
                return@setMethodCallHandler
            }
            if (call.method != "awaitWebFrame") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val view = flutterEngine.platformViewsController.getPlatformViewById(call.arguments as Int)
            val web = when (view) {
                is WebView -> view
                is ViewGroup -> (0 until view.childCount).firstNotNullOfOrNull { view.getChildAt(it) as? WebView }
                else -> null
            }
            if (web == null) {
                result.error("missing_view", "WebView 已关闭", null)
                return@setMethodCallHandler
            }
            // DOM 已更新时纹理仍可能是旧页。等 Chromium 确认可绘制，再让本次绘制提交到 Flutter。
            web.postVisualStateCallback(0, object : WebView.VisualStateCallback() {
                override fun onComplete(requestId: Long) {
                    web.postOnAnimation { result.success(null) }
                }
            })
        }
    }

    private fun systemFonts(): Map<String, List<Any>> {
        val families = mutableMapOf<String, List<Any>>()
        for (font in SystemFonts.getAvailableFonts()) {
            val file = font.file ?: continue
            if (font.style.slant != FontStyle.FONT_SLANT_UPRIGHT || font.style.weight != FontStyle.FONT_WEIGHT_NORMAL) continue
            val family = file.nameWithoutExtension.removeSuffix("-Regular")
            val locale = font.localeList.get(0)?.toLanguageTag()
            val name = when {
                locale != null -> "$family · $locale"
                file.extension.equals("ttc", ignoreCase = true) -> "$family · #${font.ttcIndex + 1}"
                else -> family
            }
            families[name] = listOf(file.path, font.ttcIndex)
        }
        return families
    }
}
