package com.lumenos.screen

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.ImageFormat
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraDevice
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CaptureRequest
import android.media.ImageReader
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.HandlerThread
import android.provider.Settings
import android.view.Surface
import android.view.WindowManager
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
 *
 * Due cose in più, per il tablet fisso nella stanza:
 * - chiede il permesso della memoria e legge `/sdcard/lumenos.json`, con
 *   indirizzo e token del backend;
 * - si mostra anche sopra la schermata di blocco (`FLAG_SHOW_WHEN_LOCKED`),
 *   così la Home non sparisce quando lo schermo si riaccende.
 */
class MainActivity : FlutterActivity() {

    private val fileConfigurazione: File
        get() = File(filesDir, "config_locale.json")

    private var rispostaPermesso: MethodChannel.Result? = null

    private var rispostaFotocamera: MethodChannel.Result? = null
    private var rispostaPermessoFotocamera: MethodChannel.Result? = null

    private val codicePermesso = 41
    private val codicePermessoFotocamera = 42

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        togliBloccoSchermo()
    }

    override fun onResume() {
        super.onResume()
        togliBloccoSchermo()
    }

    /**
     * La Home sta sopra la schermata di blocco. Con un blocco a scorrimento
     * (nessun PIN) Android la toglie subito: il tablet si riaccende su LumenOS.
     */
    private fun togliBloccoSchermo() {
        window.addFlags(
            WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD or
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED
        )
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.lumenos.screen/sistema")
            .setMethodCallHandler { chiamata, risposta ->
                when (chiamata.method) {
                    "apri" -> apriAppSistema(chiamata, risposta)
                    "permessoLettura" -> chiediPermessoLettura(risposta)
                    "leggiFile" -> {
                        val percorso = chiamata.arguments as? String
                        risposta.success(if (percorso == null) null else leggiFileEsterno(percorso))
                    }
                    else -> risposta.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.lumenos.screen/videosorveglianza")
            .setMethodCallHandler { chiamata, risposta ->
                when (chiamata.method) {
                    "permesso" -> risposta.success(
                        checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED
                    )
                    "chiediPermesso" -> chiediPermessoFotocamera(risposta)
                    "fotoFrontale" -> fotoFrontale(risposta)
                    else -> risposta.notImplemented()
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

    private fun apriAppSistema(
        chiamata: io.flutter.plugin.common.MethodCall,
        risposta: MethodChannel.Result
    ) {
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
            return
        }

        try {
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            risposta.success(true)
        } catch (errore: Exception) {
            risposta.success(false)
        }
    }

    private fun chiediPermessoLettura(risposta: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            risposta.success(true)
            return
        }
        val lettura = checkSelfPermission(Manifest.permission.READ_EXTERNAL_STORAGE)
        val scrittura = checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE)
        if (lettura == PackageManager.PERMISSION_GRANTED &&
            scrittura == PackageManager.PERMISSION_GRANTED
        ) {
            risposta.success(true)
            return
        }
        if (rispostaPermesso != null) {
            risposta.success(false)
            return
        }
        rispostaPermesso = risposta
        requestPermissions(
            arrayOf(
                Manifest.permission.READ_EXTERNAL_STORAGE,
                Manifest.permission.WRITE_EXTERNAL_STORAGE
            ),
            codicePermesso
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == codicePermessoFotocamera) {
            val concesso = grantResults.isNotEmpty() &&
                grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED
            rispostaPermessoFotocamera?.success(concesso)
            rispostaPermessoFotocamera = null
            return
        }
        if (requestCode != codicePermesso) return
        val concesso = grantResults.isNotEmpty() &&
            grantResults.all { it == PackageManager.PERMISSION_GRANTED }
        rispostaPermesso?.success(concesso)
        rispostaPermesso = null
    }

    /**
     * Videosorveglianza: una foto sola dalla fotocamera frontale, via
     * Camera2 (API 24 la ha già). Niente anteprima, niente video: si apre,
     * si scatta, si chiude. Il JPEG torna in Dart come lista di byte.
     */
    private fun chiediPermessoFotocamera(risposta: MethodChannel.Result) {
        if (checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) {
            risposta.success(true)
            return
        }
        if (rispostaPermessoFotocamera != null) {
            risposta.success(false)
            return
        }
        rispostaPermessoFotocamera = risposta
        requestPermissions(arrayOf(Manifest.permission.CAMERA), codicePermessoFotocamera)
    }

    private fun fotoFrontale(risposta: MethodChannel.Result) {
        if (rispostaFotocamera != null) {
            risposta.success(null)
            return
        }
        if (checkSelfPermission(Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
            risposta.success(null)
            return
        }
        rispostaFotocamera = risposta
        val manager = getSystemService(Context.CAMERA_SERVICE) as? CameraManager
        if (manager == null) {
            rispostaFotocamera = null
            risposta.success(null)
            return
        }
        val idFrontale = manager.cameraIdList.firstOrNull { id ->
            manager.getCameraCharacteristics(id).get(CameraCharacteristics.LENS_FACING) ==
                CameraCharacteristics.LENS_FACING_FRONT
        }
        if (idFrontale == null) {
            rispostaFotocamera = null
            risposta.success(null)
            return
        }
        Thread { scatta(manager, idFrontale) }.start()
    }

    private fun scatta(manager: CameraManager, idFrontale: String) {
        val thread = HandlerThread("lumenos-camera")
        thread.start()
        val handler = Handler(thread.looper)
        var device: CameraDevice? = null
        var sessione: CameraCaptureSession? = null
        var reader: ImageReader? = null
        fun chiudi() {
            try { sessione?.close() } catch (_: Exception) {}
            try { reader?.close() } catch (_: Exception) {}
            try { device?.close() } catch (_: Exception) {}
            thread.quitSafely()
            val attesa = rispostaFotocamera
            rispostaFotocamera = null
            attesa?.success(null)
        }
        try {
            val caratteristiche = manager.getCameraCharacteristics(idFrontale)
            val mappa = caratteristiche.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)
            val dimensioni = mappa?.getOutputSizes(ImageFormat.JPEG)
                ?.filter { it.width <= 1280 && it.height <= 800 }
                ?.minByOrNull { it.width * it.height }
            if (mappa == null || dimensioni == null) {
                chiudi()
                return
            }
            reader = ImageReader.newInstance(dimensioni.width, dimensioni.height, ImageFormat.JPEG, 1)
            val lettore = reader!!
            lettore.setOnImageAvailableListener({ rdr ->
                try {
                    val immagine = rdr.acquireLatestImage()
                    val buffer = immagine.planes[0].buffer
                    val byte = ByteArray(buffer.remaining())
                    buffer.get(byte)
                    immagine.close()
                    try { sessione?.close() } catch (_: Exception) {}
                    try { rdr.close() } catch (_: Exception) {}
                    try { device?.close() } catch (_: Exception) {}
                    thread.quitSafely()
                    val attesa = rispostaFotocamera
                    rispostaFotocamera = null
                    attesa?.success(byte.toList())
                } catch (_: Exception) {
                    chiudi()
                }
            }, handler)
            manager.openCamera(idFrontale, object : CameraDevice.StateCallback() {
                override fun onOpened(camera: CameraDevice) {
                    device = camera
                    try {
                        val superficie = lettore.surface
                        camera.createCaptureSession(
                            listOf(superficie),
                            object : CameraCaptureSession.StateCallback() {
                                override fun onConfigured(cfgSessione: CameraCaptureSession) {
                                    sessione = cfgSessione
                                    try {
                                        val richiesta = camera.createCaptureRequest(CameraDevice.TEMPLATE_STILL_CAPTURE)
                                        richiesta.addTarget(superficie)
                                        cfgSessione.capture(richiesta.build(), object : CameraCaptureSession.CaptureCallback() {}, handler)
                                    } catch (_: Exception) {
                                        chiudi()
                                    }
                                }
                                override fun onConfigureFailed(s: CameraCaptureSession) { chiudi() }
                            },
                            handler
                        )
                    } catch (_: Exception) {
                        chiudi()
                    }
                }
                override fun onDisconnected(camera: CameraDevice) {
                    camera.close()
                    chiudi()
                }
                override fun onError(camera: CameraDevice, errore: Int) {
                    camera.close()
                    chiudi()
                }
            }, handler)
            // Se la fotocamera non risponde, Dart non resta appeso.
            handler.postDelayed({ chiudi() }, 8000)
        } catch (_: Exception) {
            chiudi()
        }
    }

    /**
     * Legge il file lasciato dal telefono su `/sdcard` e poi lo cancella:
     * indirizzo e token non restano in giro.
     */
    private fun leggiFileEsterno(percorso: String): String? {
        return try {
            val file = File(percorso)
            if (!file.exists()) {
                null
            } else {
                val testo = file.readText()
                file.delete()
                testo
            }
        } catch (errore: Exception) {
            null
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
