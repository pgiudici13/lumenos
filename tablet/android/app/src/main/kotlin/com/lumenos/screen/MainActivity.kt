package com.lumenos.screen

import android.content.Intent
import android.net.Uri
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * L'app è il launcher del tablet: dalle sue tendine si devono poter aprire
 * anche le schermate di Android. Un canale solo, un metodo solo, quattro nomi.
 *
 * Il secondo canale tiene la configurazione in un file della memoria privata
 * dell'app: Android lo conserva quando l'app si aggiorna, quindi sfondo,
 * carattere, griglia e orologio restano al loro posto. Si perde solo
 * disinstallando l'app.
 */
class MainActivity : FlutterActivity() {

    private val fileConfigurazione: File
        get() = File(filesDir, "config_locale.json")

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

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.lumenos.screen/dati")
            .setMethodCallHandler { chiamata, risposta ->
                when (chiamata.method) {
                    "leggi" -> risposta.success(leggiConfigurazione())
                    "scrivi" -> {
                        val testo = chiamata.arguments as? String
                        risposta.success(scriviConfigurazione(testo))
                    }
                    else -> risposta.notImplemented()
                }
            }
    }

    private fun leggiConfigurazione(): String? {
        return try {
            val file = fileConfigurazione
            if (file.exists()) file.readText() else null
        } catch (errore: Exception) {
            null
        }
    }

    /**
     * Scrive prima un file temporaneo e poi lo rinomina: se il tablet si
     * spegne a metà, la configurazione vecchia resta intera.
     */
    private fun scriviConfigurazione(testo: String?): Boolean {
        if (testo == null) return false
        return try {
            val temporaneo = File(filesDir, "config_locale.json.tmp")
            temporaneo.writeText(testo)
            if (!temporaneo.renameTo(fileConfigurazione)) {
                fileConfigurazione.writeText(testo)
                temporaneo.delete()
            }
            true
        } catch (errore: Exception) {
            false
        }
    }
}
