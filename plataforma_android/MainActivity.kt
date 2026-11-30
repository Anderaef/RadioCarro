package com.anderson.mi_radio

import android.content.ComponentName
import android.content.Context
import android.app.Activity
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.Drawable
import android.media.AudioManager
import android.media.MediaMetadata
import android.media.audiofx.AudioEffect
import android.media.session.MediaController
import android.media.session.MediaSessionManager
import android.media.session.PlaybackState
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.OpenableColumns
import android.provider.Settings
import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File

class MainActivity : FlutterActivity() {
    private val canal = "mi_radio/sistema"
    private val principal = Handler(Looper.getMainLooper())
    private var controlador: MediaController? = null
    private var pendiente: MethodChannel.Result? = null
    private val pedirVideos = 4101
    private val pedirFoto = 4102

    override fun onCreate(savedInstanceState: Bundle?) {
        guardarErrores()
        super.onCreate(savedInstanceState)
    }

    /** Si la app se cierra por un error, lo guarda para mostrarlo la próxima vez que se abra. */
    private fun guardarErrores() {
        val anterior = Thread.getDefaultUncaughtExceptionHandler()
        if (anterior is RegistroErrores) return
        Thread.setDefaultUncaughtExceptionHandler(RegistroErrores(File(filesDir, "ultimo_error.txt"), anterior))
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, canal).setMethodCallHandler { call, result ->
            when (call.method) {
                "apps" -> cargarApps(result)
                "abrirApp" -> {
                    val paquete = call.argument<String>("paquete") ?: ""
                    result.success(abrirApp(paquete))
                }
                "tecla" -> {
                    teclaMultimedia(call.argument<String>("tecla") ?: "")
                    result.success(true)
                }
                "elegirVideos" -> elegir("video/*", true, pedirVideos, result)
                "elegirFoto" -> elegir("image/*", false, pedirFoto, result)
                "borrarArchivo" -> {
                    val ruta = call.argument<String>("ruta") ?: ""
                    result.success(ruta.startsWith(filesDir.absolutePath) && File(ruta).delete())
                }
                "ultimoError" -> {
                    val archivo = File(filesDir, "ultimo_error.txt")
                    val texto = try {
                        if (archivo.exists()) archivo.readText().take(4000) else null
                    } catch (e: Exception) {
                        null
                    }
                    archivo.delete()
                    result.success(texto)
                }
                "permisoMusica" -> result.success(tienePermisoMusica())
                "pedirPermisoMusica" -> result.success(iniciar(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)))
                "musicaActual" -> {
                    val conPortada = call.argument<Boolean>("portada") ?: false
                    result.success(musicaActual(conPortada))
                }
                "control" -> result.success(controlMusica(call.argument<String>("accion") ?: ""))
                "buscar" -> {
                    val ms = call.argument<Number>("ms")?.toLong() ?: 0L
                    val c = sesionActual() ?: controlador
                    c?.transportControls?.seekTo(ms)
                    result.success(c != null)
                }
                "ecualizador" -> {
                    val intent = Intent(AudioEffect.ACTION_DISPLAY_AUDIO_EFFECT_CONTROL_PANEL)
                    intent.putExtra(AudioEffect.EXTRA_PACKAGE_NAME, packageName)
                    intent.putExtra(AudioEffect.EXTRA_CONTENT_TYPE, AudioEffect.CONTENT_TYPE_MUSIC)
                    result.success(iniciar(intent))
                }
                "volumen" -> {
                    val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                    result.success(
                        listOf(
                            audio.getStreamVolume(AudioManager.STREAM_MUSIC),
                            audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                        )
                    )
                }
                "ponerVolumen" -> {
                    val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                    val valor = call.argument<Int>("valor") ?: 0
                    try {
                        audio.setStreamVolume(AudioManager.STREAM_MUSIC, valor, 0)
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                "brillo" -> {
                    // -1 = brillo del sistema; 0..1 = brillo de esta pantalla (0 = casi apagada)
                    val valor = call.argument<Number>("valor")?.toFloat() ?: -1f
                    runOnUiThread {
                        val atributos = window.attributes
                        atributos.screenBrightness = if (valor < 0f) -1f else valor.coerceIn(0f, 1f)
                        window.attributes = atributos
                    }
                    result.success(true)
                }
                "silencio" -> {
                    val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                    try {
                        audio.adjustStreamVolume(AudioManager.STREAM_MUSIC, AudioManager.ADJUST_TOGGLE_MUTE, 0)
                    } catch (e: Exception) {
                        // sin cambio
                    }
                    result.success(estaSilenciado(audio))
                }
                "estaSilenciado" -> {
                    val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                    result.success(estaSilenciado(audio))
                }
                "wifi" -> {
                    val ok = (android.os.Build.VERSION.SDK_INT >= 29 && iniciar(Intent(Settings.Panel.ACTION_INTERNET_CONNECTIVITY)))
                        || iniciar(Intent(Settings.ACTION_WIFI_SETTINGS))
                    result.success(ok)
                }
                "bluetooth" -> result.success(iniciar(Intent(Settings.ACTION_BLUETOOTH_SETTINGS)))
                "ajustes" -> result.success(iniciar(Intent(Settings.ACTION_SETTINGS)))
                "ajustesInicio" -> {
                    val ok = iniciar(Intent(Settings.ACTION_HOME_SETTINGS)) || iniciar(Intent(Settings.ACTION_SETTINGS))
                    result.success(ok)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun iniciar(intent: Intent): Boolean {
        return try {
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            true
        } catch (e: Exception) {
            false
        }
    }

    private fun abrirApp(paquete: String): Boolean {
        if (paquete.isEmpty()) return false
        val intent = packageManager.getLaunchIntentForPackage(paquete) ?: return false
        return iniciar(intent)
    }

    // ---------------------------------------------------------------- Música

    private fun tienePermisoMusica(): Boolean {
        val activos = Settings.Secure.getString(contentResolver, "enabled_notification_listeners") ?: return false
        return activos.contains(packageName)
    }

    private fun sesionActual(): MediaController? {
        if (!tienePermisoMusica()) return null
        return try {
            val gestor = getSystemService(Context.MEDIA_SESSION_SERVICE) as MediaSessionManager
            val sesiones = gestor.getActiveSessions(ComponentName(this, OyenteNotificaciones::class.java))
            sesiones.firstOrNull { it.playbackState?.state == PlaybackState.STATE_PLAYING } ?: sesiones.firstOrNull()
        } catch (e: Exception) {
            null
        }
    }

    private fun nombreApp(paquete: String): String {
        return try {
            packageManager.getApplicationLabel(packageManager.getApplicationInfo(paquete, 0)).toString()
        } catch (e: Exception) {
            paquete
        }
    }

    private fun musicaActual(conPortada: Boolean): HashMap<String, Any>? {
        val c = sesionActual() ?: return null
        controlador = c
        val meta = c.metadata
        val estado = c.playbackState
        val sonando = estado?.state == PlaybackState.STATE_PLAYING
        val mapa = HashMap<String, Any>()
        mapa["titulo"] = meta?.getString(MediaMetadata.METADATA_KEY_TITLE) ?: ""
        mapa["artista"] = meta?.getString(MediaMetadata.METADATA_KEY_ARTIST)
            ?: meta?.getString(MediaMetadata.METADATA_KEY_ALBUM_ARTIST) ?: ""
        mapa["album"] = meta?.getString(MediaMetadata.METADATA_KEY_ALBUM) ?: ""
        mapa["app"] = nombreApp(c.packageName)
        mapa["sonando"] = sonando
        mapa["duracion"] = meta?.getLong(MediaMetadata.METADATA_KEY_DURATION) ?: 0L
        var posicion = estado?.position ?: 0L
        if (estado != null && sonando && estado.lastPositionUpdateTime > 0) {
            posicion += ((SystemClock.elapsedRealtime() - estado.lastPositionUpdateTime) * estado.playbackSpeed).toLong()
        }
        mapa["posicion"] = posicion
        if (conPortada) {
            val imagen = meta?.getBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART)
                ?: meta?.getBitmap(MediaMetadata.METADATA_KEY_ART)
            if (imagen != null) {
                try {
                    mapa["portada"] = comprimir(imagen, 320)
                } catch (e: Exception) {
                    // sin portada
                }
            }
        }
        return mapa
    }

    private fun controlMusica(accion: String): Boolean {
        val c = sesionActual() ?: controlador
        if (c == null) {
            teclaMultimedia(accion)
            return false
        }
        val controles = c.transportControls
        when (accion) {
            "play_pausa" -> {
                if (c.playbackState?.state == PlaybackState.STATE_PLAYING) controles.pause() else controles.play()
            }
            "siguiente" -> controles.skipToNext()
            "anterior" -> controles.skipToPrevious()
            "pausar" -> controles.pause()
        }
        return true
    }

    private fun estaSilenciado(audio: AudioManager): Boolean {
        return if (android.os.Build.VERSION.SDK_INT >= 23) {
            audio.isStreamMute(AudioManager.STREAM_MUSIC)
        } else {
            audio.getStreamVolume(AudioManager.STREAM_MUSIC) == 0
        }
    }

    /** Teclas multimedia: plan B cuando no hay permiso para ver la canción. */
    private fun teclaMultimedia(tecla: String) {
        val codigo = when (tecla) {
            "play_pausa" -> KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE
            "siguiente" -> KeyEvent.KEYCODE_MEDIA_NEXT
            "anterior" -> KeyEvent.KEYCODE_MEDIA_PREVIOUS
            "pausar" -> KeyEvent.KEYCODE_MEDIA_PAUSE
            else -> return
        }
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        audio.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_DOWN, codigo))
        audio.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_UP, codigo))
    }

    // ---------------------------------------------------------------- Apps

    /** Lista de apps que aparecen en el menú, con su ícono en PNG. */
    private fun cargarApps(result: MethodChannel.Result) {
        Thread {
            val lista = ArrayList<HashMap<String, Any>>()
            try {
                val pm = packageManager
                val intent = Intent(Intent.ACTION_MAIN, null).addCategory(Intent.CATEGORY_LAUNCHER)
                val vistos = HashSet<String>()
                for (ri in pm.queryIntentActivities(intent, 0)) {
                    val paquete = ri.activityInfo.packageName
                    if (paquete == packageName || !vistos.add(paquete)) continue
                    val mapa = HashMap<String, Any>()
                    mapa["nombre"] = ri.loadLabel(pm).toString()
                    mapa["paquete"] = paquete
                    try {
                        mapa["icono"] = aPng(ri.loadIcon(pm))
                    } catch (e: Exception) {
                        // sin ícono
                    }
                    lista.add(mapa)
                }
            } catch (e: Exception) {
                // lista vacía
            }
            principal.post { result.success(lista) }
        }.start()
    }

    private fun aPng(d: Drawable): ByteArray {
        val tam = 112
        val bmp = Bitmap.createBitmap(tam, tam, Bitmap.Config.ARGB_8888)
        val lienzo = Canvas(bmp)
        d.setBounds(0, 0, tam, tam)
        d.draw(lienzo)
        val salida = ByteArrayOutputStream()
        bmp.compress(Bitmap.CompressFormat.PNG, 100, salida)
        return salida.toByteArray()
    }

    private fun comprimir(imagen: Bitmap, maximo: Int): ByteArray {
        val lado = maxOf(imagen.width, imagen.height)
        val escalada = if (lado > maximo) {
            val f = maximo.toFloat() / lado
            Bitmap.createScaledBitmap(imagen, (imagen.width * f).toInt().coerceAtLeast(1), (imagen.height * f).toInt().coerceAtLeast(1), true)
        } else {
            imagen
        }
        val salida = ByteArrayOutputStream()
        escalada.compress(Bitmap.CompressFormat.JPEG, 88, salida)
        return salida.toByteArray()
    }

    // ---------------------------------------------------------------- Elegir videos y foto

    /** Abre el selector de archivos de Android (memoria, USB o tarjeta). */
    private fun elegir(tipo: String, varios: Boolean, codigo: Int, result: MethodChannel.Result) {
        pendiente?.success(null)
        pendiente = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = tipo
            putExtra(Intent.EXTRA_ALLOW_MULTIPLE, varios)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
        }
        try {
            startActivityForResult(intent, codigo)
        } catch (e: Exception) {
            // Radios sin selector de documentos: se intenta con el selector clásico.
            try {
                val clasico = Intent(Intent.ACTION_GET_CONTENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = tipo
                    putExtra(Intent.EXTRA_ALLOW_MULTIPLE, varios)
                }
                startActivityForResult(clasico, codigo)
            } catch (e2: Exception) {
                pendiente = null
                result.success(null)
            }
        }
    }

    @Deprecated("Se usa con startActivityForResult")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != pedirVideos && requestCode != pedirFoto) return
        val r = pendiente ?: return
        pendiente = null
        if (resultCode != Activity.RESULT_OK || data == null) {
            r.success(null)
            return
        }
        val uris = ArrayList<Uri>()
        val varios = data.clipData
        if (varios != null) {
            for (i in 0 until varios.itemCount) uris.add(varios.getItemAt(i).uri)
        }
        if (uris.isEmpty()) data.data?.let { uris.add(it) }
        if (uris.isEmpty()) {
            r.success(null)
            return
        }
        if (requestCode == pedirVideos) {
            // Se guarda el permiso para que los videos sigan disponibles después de apagar la radio.
            val lista = ArrayList<HashMap<String, String>>()
            for (u in uris) {
                try {
                    contentResolver.takePersistableUriPermission(u, Intent.FLAG_GRANT_READ_URI_PERMISSION)
                } catch (e: Exception) {
                    // algunos selectores no lo permiten; el video igual se puede ver ahora
                }
                lista.add(hashMapOf("uri" to u.toString(), "nombre" to nombreDe(u)))
            }
            r.success(lista)
        } else {
            // La foto se copia a la memoria de la app para que no se pierda.
            val origen = uris[0]
            Thread {
                val ruta = try {
                    val destino = File(filesDir, "camioneta_${System.currentTimeMillis()}.jpg")
                    contentResolver.openInputStream(origen)?.use { entrada ->
                        destino.outputStream().use { salida -> entrada.copyTo(salida) }
                    }
                    if (destino.exists() && destino.length() > 0) destino.absolutePath else null
                } catch (e: Exception) {
                    null
                }
                principal.post { r.success(ruta) }
            }.start()
        }
    }

    private fun nombreDe(uri: Uri): String {
        try {
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
                if (c.moveToFirst()) {
                    val nombre = c.getString(0)
                    if (!nombre.isNullOrBlank()) return nombre
                }
            }
        } catch (e: Exception) {
            // sin nombre
        }
        return uri.lastPathSegment?.substringAfterLast('/') ?: "Video"
    }
}

class RegistroErrores(
    private val archivo: File,
    private val anterior: Thread.UncaughtExceptionHandler?,
) : Thread.UncaughtExceptionHandler {
    override fun uncaughtException(hilo: Thread, error: Throwable) {
        try {
            archivo.writeText("${java.util.Date()}\n${android.util.Log.getStackTraceString(error)}")
        } catch (e: Exception) {
            // no se pudo guardar
        }
        anterior?.uncaughtException(hilo, error)
    }
}
