package com.lumenos.screen

import android.content.Intent
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * L'app è il launcher del tablet: dalle sue tendine si devono poter aprire
 * anche le schermate di Android. Un canale solo, un metodo solo, quattro nomi.
 *
 * Il secondo canale legge il sensore di luce ambiente: la luminosità
 * automatica la decide lui, senza nessuna libreria in più.
 */
class MainActivity : FlutterActivity() {

    private var sensoreLuce: Sensor? = null
    private var ascolto: EventChannel.EventSink? = null
    private val sensore = object : SensorEventListener {
        override fun onSensorChanged(evento: SensorEvent) {
            ascolto?.success(evento.values.firstOrNull()?.toDouble() ?: 0.0)
        }

        override fun onAccuracyChanged(sensor: Sensor?, precisione: Int) {
            // Non serve: la precisione del sensore di luce è sempre alta.
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.lumenos.screen/sistema")
            .setMethodCallHandler { chiamata, risposta ->
                if (chiamata.method != "apri") {
                    risposta.notImplemented()
                    return@setMethodCallHandler
                }

                val intent = when (chiamata.argument<String>("nome")) {
                    "impostazioni" -> Intent(Settings.ACTION_SETTINGS)
                    "wifi" -> Intent(Settings.ACTION_WIFI_SETTINGS)
                    "display" -> Intent(Settings.ACTION_DISPLAY_SETTINGS)
                    "info" -> Intent(
                        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.parse("package:$packageName")
                    )
                    else -> null
                }

                if (intent == null) {
                    risposta.success(false)
                    return@setMethodCallHandler
                }

                try {
                    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    startActivity(intent)
                    risposta.success(true)
                } catch (errore: Exception) {
                    risposta.success(false)
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.lumenos.screen/luce")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(argomenti: Any?, sink: EventChannel.EventSink?) {
                    ascolto = sink
                    val gestore = getSystemService(SENSOR_SERVICE) as SensorManager
                    sensoreLuce = gestore.getDefaultSensor(Sensor.TYPE_LIGHT)
                    val sensore = sensoreLuce
                    if (sensore == null) {
                        // Nessun sensore: si manda il primo valore e si chiude.
                        sink?.error("nessun_sensore", "Il tablet non ha il sensore di luce", null)
                        return
                    }
                    gestore.registerListener(
                        this@MainActivity.sensore,
                        sensore,
                        SensorManager.SENSOR_DELAY_NORMAL,
                        Handler(Looper.getMainLooper())
                    )
                }

                override fun onCancel(argomenti: Any?) {
                    val gestore = getSystemService(SENSOR_SERVICE) as SensorManager
                    gestore.unregisterListener(this@MainActivity.sensore)
                    sensoreLuce = null
                    ascolto = null
                }
            })
    }

    override fun onDestroy() {
        val gestore = getSystemService(SENSOR_SERVICE) as SensorManager
        gestore.unregisterListener(sensore)
        super.onDestroy()
    }
}
