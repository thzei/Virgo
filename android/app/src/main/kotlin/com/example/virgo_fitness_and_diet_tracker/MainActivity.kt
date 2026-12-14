package com.example.virgo_fitness_and_diet_tracker

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val HAPTICS_CHANNEL = "virgo/haptics"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            HAPTICS_CHANNEL
        ).setMethodCallHandler { call, result ->
            if (call.method == "trigger") {
                val type = call.argument<String>("type") ?: "selection"
                result.success(triggerNativeHaptic(type))
            } else {
                result.notImplemented()
            }
        }
    }

    private fun triggerNativeHaptic(type: String): Boolean {
        return try {
            val vibrator = obtainVibrator() ?: return false
            if (!vibrator.hasVibrator()) return false

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                if (vibrator.hasAmplitudeControl()) {
                    val effectId = when (type) {
                        "light" -> VibrationEffect.EFFECT_CLICK
                        "medium", "heavy" -> VibrationEffect.EFFECT_HEAVY_CLICK
                        else -> VibrationEffect.EFFECT_TICK
                    }
                    vibrator.vibrate(VibrationEffect.createPredefined(effectId))
                    return true
                }
            }

            val (durationMs, amplitude) = when (type) {
                "light" -> 16L to 140
                "medium" -> 26L to 200
                "heavy" -> 36L to 255
                else -> 10L to 90
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val safeAmplitude = if (vibrator.hasAmplitudeControl()) {
                    amplitude
                } else {
                    VibrationEffect.DEFAULT_AMPLITUDE
                }
                vibrator.vibrate(VibrationEffect.createOneShot(durationMs, safeAmplitude))
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(durationMs)
            }
            true
        } catch (_: Throwable) {
            false
        }
    }

    private fun obtainVibrator(): Vibrator? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            manager?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
    }
}
