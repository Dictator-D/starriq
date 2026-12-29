package com.hosseinhamidi.starriq

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageDecoder
import android.net.Uri
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.MediaStore
import android.provider.Settings
import android.content.ComponentName
import android.util.Base64
import android.view.HapticFeedbackConstants
import android.view.WindowManager
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * Native Android bridge providing:
 * 1. Precision haptics (`triggerHaptic`)
 * 2. High refresh-rate display preference lock (`enableHighRefreshRate`)
 * 3. Fast screenshot picker + max-1280px WebP/JPEG compression (`pickAndOptimizeScreenshot`)
 * 4. Device telemetry for diagnostics (`getDeviceInfo`)
 * 5. Direct Android & Xiaomi/HyperOS settings launchers for push/battery reliability
 *
 * Strictly scoped inside the main application — no overlay or System Alert Window permissions.
 */
class StarrNativePlugin(
    private val activity: Activity,
    private val channel: MethodChannel
) : MethodChannel.MethodCallHandler, PluginRegistry.ActivityResultListener {

    private var pendingImageResult: MethodChannel.Result? = null
    private val workerExecutor = Executors.newSingleThreadExecutor()

    companion object {
        const val CHANNEL_NAME = "com.hosseinhamidi.starriq/native"
        private const val REQUEST_PICK_IMAGE = 9042
        private const val MAX_EDGE_PX = 1280
        private const val COMPRESS_QUALITY = 82
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "triggerHaptic" -> {
                val style = call.argument<String>("style") ?: "light"
                triggerHaptic(style)
                result.success(true)
            }
            "enableHighRefreshRate" -> {
                val appliedHz = enableHighRefreshRate()
                result.success(appliedHz)
            }
            "pickAndOptimizeScreenshot" -> {
                launchPhotoPicker(result)
            }
            "getDeviceInfo" -> {
                result.success(collectDeviceInfo())
            }
            "openNotificationSettings" -> {
                result.success(openNotificationSettings())
            }
            "openBatteryOptimizationSettings" -> {
                result.success(openBatteryOptimizationSettings())
            }
            "openAppDetailsSettings" -> {
                result.success(openAppDetailsSettings())
            }
            "openXiaomiAutostartSettings" -> {
                result.success(openXiaomiAutostartSettings())
            }
            "showLocalAlert" -> {
                val title = call.argument<String>("title") ?: "StarrIQ"
                val body = call.argument<String>("body") ?: ""
                val route = call.argument<String>("route") ?: "dashboard"
                val notificationId = call.argument<Int>("id") ?: (System.currentTimeMillis() and 0x7FFF).toInt()
                result.success(showLocalAlert(title, body, route, notificationId))
            }
            else -> result.notImplemented()
        }
    }

    private fun resolveVibrator(): Vibrator? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = activity.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            manager?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            activity.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
    }

    private fun triggerHaptic(style: String) {
        val decor = activity.window?.decorView
        val vibrator = resolveVibrator()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && vibrator?.hasVibrator() == true) {
            val effectId = when (style) {
                "medium" -> VibrationEffect.EFFECT_CLICK
                "heavy" -> VibrationEffect.EFFECT_HEAVY_CLICK
                "success" -> VibrationEffect.EFFECT_DOUBLE_CLICK
                "error" -> VibrationEffect.EFFECT_HEAVY_CLICK
                else -> VibrationEffect.EFFECT_TICK
            }
            try {
                vibrator.vibrate(VibrationEffect.createPredefined(effectId))
                return
            } catch (_: Throwable) {
                // Fall back to view-based haptic constant below
            }
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && vibrator?.hasVibrator() == true) {
            val (durationMs, amplitude) = when (style) {
                "medium" -> 18L to 120
                "heavy" -> 32L to 200
                "success" -> 24L to 160
                "error" -> 45L to 220
                else -> 10L to 65
            }
            vibrator.vibrate(VibrationEffect.createOneShot(durationMs, amplitude))
            return
        }

        val constant = when (style) {
            "medium", "heavy", "error" -> HapticFeedbackConstants.LONG_PRESS
            else -> HapticFeedbackConstants.KEYBOARD_TAP
        }
        decor?.performHapticFeedback(constant, HapticFeedbackConstants.FLAG_IGNORE_GLOBAL_SETTING)
    }

    private fun enableHighRefreshRate(): Double {
        return try {
            val display = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                activity.display
            } else {
                @Suppress("DEPRECATION")
                activity.windowManager.defaultDisplay
            } ?: return 60.0

            val bestMode = display.supportedModes.maxByOrNull { it.refreshRate } ?: return display.refreshRate.toDouble()
            activity.runOnUiThread {
                val attrs: WindowManager.LayoutParams = activity.window.attributes
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    attrs.preferredDisplayModeId = bestMode.modeId
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    attrs.preferredRefreshRate = bestMode.refreshRate
                }
                activity.window.attributes = attrs
            }
            bestMode.refreshRate.toDouble()
        } catch (_: Throwable) {
            60.0
        }
    }

    private fun launchPhotoPicker(result: MethodChannel.Result) {
        if (pendingImageResult != null) {
            result.error("PICKER_BUSY", "A screenshot picker session is already active.", null)
            return
        }
        pendingImageResult = result

        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            Intent(MediaStore.ACTION_PICK_IMAGES).apply {
                type = "image/*"
                putExtra(MediaStore.EXTRA_PICK_IMAGES_MAX, 1)
            }
        } else {
            Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "image/*"
            }
        }

        try {
            activity.startActivityForResult(intent, REQUEST_PICK_IMAGE)
        } catch (err: Exception) {
            pendingImageResult = null
            result.error("PICKER_LAUNCH_FAILED", err.localizedMessage, null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_PICK_IMAGE) return false

        val callback = pendingImageResult
        pendingImageResult = null
        if (callback == null) return true

        if (resultCode != Activity.RESULT_OK || data?.data == null) {
            callback.success(null)
            return true
        }

        val uri: Uri = data.data!!
        workerExecutor.execute {
            try {
                val optimized = optimizeImageFromUri(uri)
                activity.runOnUiThread { callback.success(optimized) }
            } catch (err: Exception) {
                activity.runOnUiThread {
                    callback.error("IMAGE_OPTIMIZE_FAILED", err.localizedMessage, null)
                }
            }
        }
        return true
    }

    private fun optimizeImageFromUri(uri: Uri): Map<String, Any> {
        val decoded: Bitmap = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val source = ImageDecoder.createSource(activity.contentResolver, uri)
            ImageDecoder.decodeBitmap(source) { decoder, info, _ ->
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                val longest = max(info.size.width, info.size.height)
                if (longest > MAX_EDGE_PX) {
                    val scale = MAX_EDGE_PX.toFloat() / longest.toFloat()
                    decoder.setTargetSize(
                        (info.size.width * scale).roundToInt().coerceAtLeast(1),
                        (info.size.height * scale).roundToInt().coerceAtLeast(1)
                    )
                }
            }
        } else {
            activity.contentResolver.openInputStream(uri).use { stream ->
                BitmapFactory.decodeStream(stream)
                    ?: throw IllegalStateException("Could not decode image stream.")
            }
        }

        val longest = max(decoded.width, decoded.height)
        val scaled = if (longest > MAX_EDGE_PX) {
            val scale = MAX_EDGE_PX.toFloat() / longest.toFloat()
            val targetW = (decoded.width * scale).roundToInt().coerceAtLeast(1)
            val targetH = (decoded.height * scale).roundToInt().coerceAtLeast(1)
            Bitmap.createScaledBitmap(decoded, targetW, targetH, true)
        } else {
            decoded
        }

        val out = ByteArrayOutputStream()
        val (compressFormat, mimeType) = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            Bitmap.CompressFormat.WEBP_LOSSY to "image/webp"
        } else {
            Bitmap.CompressFormat.JPEG to "image/jpeg"
        }
        scaled.compress(compressFormat, COMPRESS_QUALITY, out)
        val bytes = out.toByteArray()

        if (scaled !== decoded) {
            scaled.recycle()
        }
        decoded.recycle()

        val encoded = Base64.encodeToString(bytes, Base64.NO_WRAP)
        return mapOf(
            "base64" to encoded,
            "mimeType" to mimeType,
            "byteSize" to bytes.size,
            "maxEdge" to MAX_EDGE_PX
        )
    }

    private fun collectDeviceInfo(): Map<String, Any> {
        val display = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            activity.display
        } else {
            @Suppress("DEPRECATION")
            activity.windowManager.defaultDisplay
        }
        val refreshRate = display?.refreshRate?.toDouble() ?: 60.0
        val maxSupportedRate = display?.supportedModes?.maxOfOrNull { it.refreshRate.toDouble() } ?: refreshRate

        val mfr = Build.MANUFACTURER ?: "Android"
        val isXiaomi = listOf("xiaomi", "redmi", "poco").any { mfr.lowercase().contains(it) }

        return mapOf(
            "sdkInt" to Build.VERSION.SDK_INT,
            "androidRelease" to Build.VERSION.RELEASE,
            "manufacturer" to mfr,
            "model" to Build.MODEL,
            "currentRefreshRate" to refreshRate,
            "maxRefreshRate" to maxSupportedRate,
            "isXiaomiFamily" to isXiaomi
        )
    }

    private fun openNotificationSettings(): Boolean {
        return try {
            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                    putExtra(Settings.EXTRA_APP_PACKAGE, activity.packageName)
                }
            } else {
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.fromParts("package", activity.packageName, null)
                }
            }
            activity.startActivity(intent)
            true
        } catch (_: Throwable) {
            openAppDetailsSettings()
        }
    }

    private fun openBatteryOptimizationSettings(): Boolean {
        return try {
            val intent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
            activity.startActivity(intent)
            true
        } catch (_: Throwable) {
            openAppDetailsSettings()
        }
    }

    private fun openAppDetailsSettings(): Boolean {
        return try {
            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.fromParts("package", activity.packageName, null)
            }
            activity.startActivity(intent)
            true
        } catch (_: Throwable) {
            false
        }
    }

    private fun openXiaomiAutostartSettings(): Boolean {
        val candidates = listOf(
            Intent().setComponent(
                ComponentName(
                    "com.miui.securitycenter",
                    "com.miui.permcenter.autostart.AutoStartManagementActivity"
                )
            ),
            Intent("miui.intent.action.APP_PERM_EDITOR").apply {
                setClassName(
                    "com.miui.securitycenter",
                    "com.miui.permcenter.permissions.PermissionsEditorActivity"
                )
                putExtra("extra_pkgname", activity.packageName)
            },
            Intent("miui.intent.action.OP_AUTO_START").apply {
                addCategory(Intent.CATEGORY_DEFAULT)
            }
        )
        for (intent in candidates) {
            try {
                activity.startActivity(intent)
                return true
            } catch (_: Throwable) {
                // Try next HyperOS/MIUI candidate before falling back cleanly.
            }
        }
        return openAppDetailsSettings()
    }

    private fun showLocalAlert(title: String, body: String, route: String, id: Int): Boolean {
        return try {
            val channelId = "starriq_progress_alerts"
            val manager = activity.getSystemService(Context.NOTIFICATION_SERVICE) as? android.app.NotificationManager
                ?: return false
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channel = android.app.NotificationChannel(
                    channelId,
                    "StarrIQ Progress Alerts",
                    android.app.NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Instant Prestige, Ranked, and account milestone alerts."
                }
                manager.createNotificationChannel(channel)
            }
            val launchIntent = activity.packageManager.getLaunchIntentForPackage(activity.packageName)?.apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra("starriq_route", route)
            }
            val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                android.app.PendingIntent.FLAG_UPDATE_CURRENT or android.app.PendingIntent.FLAG_IMMUTABLE
            } else {
                android.app.PendingIntent.FLAG_UPDATE_CURRENT
            }
            val contentIntent = if (launchIntent != null) {
                android.app.PendingIntent.getActivity(activity, id, launchIntent, pendingFlags)
            } else {
                null
            }
            val iconRes = activity.applicationInfo.icon
            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                android.app.Notification.Builder(activity, channelId)
            } else {
                @Suppress("DEPRECATION")
                android.app.Notification.Builder(activity)
            }
            builder.setSmallIcon(if (iconRes != 0) iconRes else android.R.drawable.ic_dialog_info)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(android.app.Notification.BigTextStyle().bigText(body))
                .setAutoCancel(true)
            if (contentIntent != null) {
                builder.setContentIntent(contentIntent)
            }
            manager.notify(id, builder.build())
            true
        } catch (_: Throwable) {
            false
        }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        workerExecutor.shutdown()
    }
}
