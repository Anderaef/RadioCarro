package com.anderson.mi_radio

import android.Manifest
import android.content.ComponentName
import android.content.ContentUris
import android.content.pm.PackageManager
import android.content.Context
import android.app.Activity
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.Drawable
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaMetadataRetriever
import android.media.MediaPlayer
import android.media.MediaMetadata
import android.media.audiofx.AudioEffect
import android.media.session.MediaController
import android.media.session.MediaSessionManager
import android.media.session.PlaybackState
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.DocumentsContract
import android.provider.MediaStore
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
    private val pedirCarpeta = 4103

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
                // ---- Música y videos del pendrive y la memoria (se leen solos)
                "permisoArchivos" -> result.success(tienePermisoArchivos())
                "pedirPermisoArchivos" -> {
                    pedirPermisoArchivos()
                    result.success(true)
                }
                "bibliotecaMusica", "bibliotecaVideos" -> {
                    val esMusica = call.method == "bibliotecaMusica"
                    Thread {
                        val lista = try {
                            biblioteca(esMusica)
                        } catch (e: Exception) {
                            ArrayList<HashMap<String, Any>>()
                        }
                        principal.post { result.success(lista) }
                    }.start()
                }
                // ---- Reproductor de música propio
                "elegirCarpetaMusica" -> elegirCarpeta(result)
                "escanearCarpeta" -> {
                    val carpeta = call.argument<String>("carpeta") ?: ""
                    Thread {
                        val lista = try {
                            escanear(Uri.parse(carpeta))
                        } catch (e: Exception) {
                            null
                        }
                        principal.post { result.success(lista) }
                    }.start()
                }
                "reproducir" -> {
                    Reproductor.reproducir(this, call.argument<String>("uri") ?: "")
                    result.success(true)
                }
                "pausarMusica" -> result.success(Reproductor.pausar())
                "seguirMusica" -> result.success(Reproductor.seguir(this))
                "buscarMusica" -> result.success(Reproductor.buscar(call.argument<Int>("ms") ?: 0))
                "detenerMusica" -> {
                    Reproductor.detener()
                    result.success(true)
                }
                "estadoMusica" -> result.success(Reproductor.estado())
                "metadatos" -> {
                    val uri = call.argument<String>("uri") ?: ""
                    Thread {
                        val datos = metadatos(uri)
                        principal.post { result.success(datos) }
                    }.start()
                }
                // ---- Radio FM del equipo (se controla sin abrir su app)
                "radioEstado" -> result.success(radioEstado(call.argument<String>("paquete") ?: ""))
                "radioControl" -> result.success(
                    radioControl(call.argument<String>("paquete") ?: "", call.argument<String>("accion") ?: ""),
                )
                "abrirYVolver" -> result.success(abrirYVolver(call.argument<String>("paquete") ?: ""))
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
        if (requestCode != pedirVideos && requestCode != pedirFoto && requestCode != pedirCarpeta) return
        val r = pendiente ?: return
        pendiente = null
        if (resultCode != Activity.RESULT_OK || data == null) {
            r.success(null)
            return
        }
        if (requestCode == pedirCarpeta) {
            val arbol = data.data
            if (arbol == null) {
                r.success(null)
                return
            }
            try {
                contentResolver.takePersistableUriPermission(arbol, Intent.FLAG_GRANT_READ_URI_PERMISSION)
            } catch (e: Exception) {
                // se puede leer igual mientras la app siga abierta
            }
            Thread {
                val lista = try {
                    escanear(arbol)
                } catch (e: Exception) {
                    ArrayList<HashMap<String, String>>()
                }
                principal.post { r.success(hashMapOf("carpeta" to arbol.toString(), "canciones" to lista)) }
            }.start()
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


    // ---------------------------------------------------------------- Pendrive y memoria

    private fun permisosArchivos(): Array<String> =
        if (Build.VERSION.SDK_INT >= 33) {
            arrayOf(Manifest.permission.READ_MEDIA_AUDIO, Manifest.permission.READ_MEDIA_VIDEO)
        } else {
            arrayOf(Manifest.permission.READ_EXTERNAL_STORAGE)
        }

    private fun tienePermisoArchivos(): Boolean {
        if (Build.VERSION.SDK_INT < 23) return true
        return permisosArchivos().all { checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED }
    }

    private fun pedirPermisoArchivos() {
        if (Build.VERSION.SDK_INT >= 23 && !tienePermisoArchivos()) {
            requestPermissions(permisosArchivos(), 4104)
        }
    }

    /** Todas las canciones (o videos) del pendrive, la tarjeta SD y la memoria, como las ve Android. */
    @Suppress("DEPRECATION")
    private fun biblioteca(musica: Boolean): ArrayList<HashMap<String, Any>> {
        val lista = ArrayList<HashMap<String, Any>>()
        if (!tienePermisoArchivos()) return lista
        val bases: List<Pair<Uri, String>> = if (Build.VERSION.SDK_INT >= 29) {
            MediaStore.getExternalVolumeNames(this).map { v ->
                Pair(if (musica) MediaStore.Audio.Media.getContentUri(v) else MediaStore.Video.Media.getContentUri(v), v)
            }
        } else {
            listOf(
                Pair(if (musica) MediaStore.Audio.Media.EXTERNAL_CONTENT_URI else MediaStore.Video.Media.EXTERNAL_CONTENT_URI, "external"),
            )
        }
        val columnas = arrayOf(
            MediaStore.MediaColumns._ID,
            MediaStore.MediaColumns.TITLE,
            MediaStore.MediaColumns.DISPLAY_NAME,
            MediaStore.Audio.AudioColumns.ARTIST,
            MediaStore.Audio.AudioColumns.ALBUM,
            MediaStore.Audio.AudioColumns.DURATION,
            MediaStore.MediaColumns.DATA,
        )
        val columnasVideo = arrayOf(
            MediaStore.MediaColumns._ID,
            MediaStore.MediaColumns.TITLE,
            MediaStore.MediaColumns.DISPLAY_NAME,
            MediaStore.Video.VideoColumns.DURATION,
            MediaStore.MediaColumns.DATA,
        )
        for ((base, volumen) in bases) {
            val filtro = if (musica) "${MediaStore.Audio.AudioColumns.IS_MUSIC} != 0" else null
            try {
                contentResolver.query(base, if (musica) columnas else columnasVideo, filtro, null, null)?.use { c ->
                    val iId = c.getColumnIndex(MediaStore.MediaColumns._ID)
                    val iTitulo = c.getColumnIndex(MediaStore.MediaColumns.TITLE)
                    val iNombre = c.getColumnIndex(MediaStore.MediaColumns.DISPLAY_NAME)
                    val iArtista = c.getColumnIndex(MediaStore.Audio.AudioColumns.ARTIST)
                    val iAlbum = c.getColumnIndex(MediaStore.Audio.AudioColumns.ALBUM)
                    val iDuracion = c.getColumnIndex("duration")
                    val iRuta = c.getColumnIndex(MediaStore.MediaColumns.DATA)
                    while (c.moveToNext() && lista.size < 5000) {
                        val id = c.getLong(iId)
                        val ruta = if (iRuta >= 0) c.getString(iRuta) ?: "" else ""
                        val usb = if (Build.VERSION.SDK_INT >= 29) {
                            volumen != MediaStore.VOLUME_EXTERNAL_PRIMARY
                        } else {
                            ruta.isNotEmpty() && !ruta.startsWith("/storage/emulated") && !ruta.startsWith("/sdcard")
                        }
                        val artista = if (iArtista >= 0) c.getString(iArtista) ?: "" else ""
                        val mapa = HashMap<String, Any>()
                        mapa["uri"] = ContentUris.withAppendedId(base, id).toString()
                        mapa["titulo"] = (if (iTitulo >= 0) c.getString(iTitulo) else null)
                            ?: (if (iNombre >= 0) c.getString(iNombre) else null) ?: ""
                        mapa["nombre"] = (if (iNombre >= 0) c.getString(iNombre) else null) ?: ""
                        mapa["artista"] = if (artista == "<unknown>") "" else artista
                        mapa["album"] = if (iAlbum >= 0) c.getString(iAlbum) ?: "" else ""
                        mapa["duracion"] = if (iDuracion >= 0) c.getLong(iDuracion) else 0L
                        mapa["usb"] = usb
                        lista.add(mapa)
                    }
                }
            } catch (e: Exception) {
                // un volumen que no se pudo leer (por ejemplo, el pendrive se sacó)
            }
        }
        lista.sortBy { ((it["titulo"] as? String) ?: "").lowercase() }
        return lista
    }

    // ---------------------------------------------------------------- Música propia

    private fun elegirCarpeta(result: MethodChannel.Result) {
        pendiente?.success(null)
        pendiente = result
        try {
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
            }
            startActivityForResult(intent, pedirCarpeta)
        } catch (e: Exception) {
            pendiente = null
            result.success(null)
        }
    }

    private val extensionesAudio = setOf("mp3", "m4a", "aac", "flac", "ogg", "oga", "opus", "wav", "wma", "amr")

    /** Busca todas las canciones dentro de la carpeta elegida (y sus subcarpetas). */
    private fun escanear(arbol: Uri): ArrayList<HashMap<String, String>> {
        val lista = ArrayList<HashMap<String, String>>()
        val columnas = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
        )
        fun recorrer(documento: String, nivel: Int) {
            if (nivel > 6 || lista.size >= 3000) return
            val hijos = DocumentsContract.buildChildDocumentsUriUsingTree(arbol, documento)
            contentResolver.query(hijos, columnas, null, null, null)?.use { c ->
                while (c.moveToNext()) {
                    val id = c.getString(0) ?: continue
                    val nombre = c.getString(1) ?: ""
                    val tipo = c.getString(2) ?: ""
                    if (tipo == DocumentsContract.Document.MIME_TYPE_DIR) {
                        recorrer(id, nivel + 1)
                    } else if (tipo.startsWith("audio/") || nombre.substringAfterLast('.', "").lowercase() in extensionesAudio) {
                        val uri = DocumentsContract.buildDocumentUriUsingTree(arbol, id)
                        lista.add(hashMapOf("uri" to uri.toString(), "nombre" to nombre))
                    }
                }
            }
        }
        recorrer(DocumentsContract.getTreeDocumentId(arbol), 0)
        lista.sortBy { (it["nombre"] ?: "").lowercase() }
        return lista
    }

    /** Título, artista, álbum y portada guardados dentro del archivo de música. */
    private fun metadatos(uri: String): HashMap<String, Any>? {
        val lector = MediaMetadataRetriever()
        return try {
            lector.setDataSource(this, Uri.parse(uri))
            val mapa = HashMap<String, Any>()
            mapa["titulo"] = lector.extractMetadata(MediaMetadataRetriever.METADATA_KEY_TITLE) ?: ""
            mapa["artista"] = lector.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ARTIST)
                ?: lector.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ALBUMARTIST) ?: ""
            mapa["album"] = lector.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ALBUM) ?: ""
            val imagen = lector.embeddedPicture
            if (imagen != null) {
                val opciones = android.graphics.BitmapFactory.Options().apply { inSampleSize = 2 }
                val bmp = android.graphics.BitmapFactory.decodeByteArray(imagen, 0, imagen.size, opciones)
                if (bmp != null) mapa["portada"] = comprimir(bmp, 320)
            }
            mapa
        } catch (e: Exception) {
            null
        } finally {
            try {
                lector.release()
            } catch (e: Exception) {
                // nada
            }
        }
    }

    // ---------------------------------------------------------------- Radio FM del equipo

    private fun sesionDe(paquete: String): MediaController? {
        if (paquete.isEmpty() || !tienePermisoMusica()) return null
        return try {
            val gestor = getSystemService(Context.MEDIA_SESSION_SERVICE) as MediaSessionManager
            gestor.getActiveSessions(ComponentName(this, OyenteNotificaciones::class.java))
                .firstOrNull { it.packageName == paquete }
        } catch (e: Exception) {
            null
        }
    }

    /** Emisora que muestra la app de radio del equipo (necesita el permiso de notificaciones). */
    private fun radioEstado(paquete: String): HashMap<String, Any>? {
        val c = sesionDe(paquete) ?: return null
        val meta = c.metadata
        val mapa = HashMap<String, Any>()
        mapa["titulo"] = meta?.getString(MediaMetadata.METADATA_KEY_TITLE)
            ?: meta?.getString(MediaMetadata.METADATA_KEY_DISPLAY_TITLE) ?: ""
        mapa["subtitulo"] = meta?.getString(MediaMetadata.METADATA_KEY_ARTIST)
            ?: meta?.getString(MediaMetadata.METADATA_KEY_DISPLAY_SUBTITLE) ?: ""
        mapa["sonando"] = c.playbackState?.state == PlaybackState.STATE_PLAYING
        return mapa
    }

    /** Cambia de emisora, pausa o enciende la radio sin abrir su app. */
    private fun radioControl(paquete: String, accion: String): Boolean {
        val c = sesionDe(paquete)
        if (c != null) {
            val t = c.transportControls
            when (accion) {
                "anterior" -> t.skipToPrevious()
                "siguiente" -> t.skipToNext()
                "pausar" -> t.pause()
                "reproducir" -> t.play()
                else -> if (c.playbackState?.state == PlaybackState.STATE_PLAYING) t.pause() else t.play()
            }
            return true
        }
        if (paquete.isEmpty()) return false
        val codigo = when (accion) {
            "anterior" -> KeyEvent.KEYCODE_MEDIA_PREVIOUS
            "siguiente" -> KeyEvent.KEYCODE_MEDIA_NEXT
            "pausar" -> KeyEvent.KEYCODE_MEDIA_PAUSE
            "reproducir" -> KeyEvent.KEYCODE_MEDIA_PLAY
            else -> KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE
        }
        return try {
            for (tipo in intArrayOf(KeyEvent.ACTION_DOWN, KeyEvent.ACTION_UP)) {
                val intent = Intent(Intent.ACTION_MEDIA_BUTTON)
                    .setPackage(paquete)
                    .putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(tipo, codigo))
                sendBroadcast(intent)
            }
            true
        } catch (e: Exception) {
            false
        }
    }

    /** Enciende la app de radio un momento (para que empiece a sonar) y vuelve a Mi Radio. */
    private fun abrirYVolver(paquete: String): Boolean {
        val intent = packageManager.getLaunchIntentForPackage(paquete) ?: return false
        return try {
            startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            principal.postDelayed({
                try {
                    startActivity(
                        Intent(this, MainActivity::class.java)
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT),
                    )
                } catch (e: Exception) {
                    // si Android no deja volver solo, el botón Inicio trae de vuelta a Mi Radio
                }
            }, 1800)
            true
        } catch (e: Exception) {
            false
        }
    }
}

/** Reproductor de música propio: sigue sonando al cambiar de página o con la pantalla apagada. */
object Reproductor {
    private var mp: MediaPlayer? = null
    private var listo = false
    private var termino = false
    private var error = false
    private var pausadoPorFoco = false
    private var audio: AudioManager? = null

    private val foco = AudioManager.OnAudioFocusChangeListener { cambio ->
        val p = mp
        when (cambio) {
            AudioManager.AUDIOFOCUS_LOSS -> if (listo && p?.isPlaying == true) p.pause()
            AudioManager.AUDIOFOCUS_LOSS_TRANSIENT -> if (listo && p?.isPlaying == true) {
                p.pause()
                pausadoPorFoco = true
            }
            AudioManager.AUDIOFOCUS_LOSS_TRANSIENT_CAN_DUCK -> p?.setVolume(0.3f, 0.3f)
            AudioManager.AUDIOFOCUS_GAIN -> {
                p?.setVolume(1f, 1f)
                if (pausadoPorFoco && listo) p?.start()
                pausadoPorFoco = false
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun pedirFoco(ctx: Context) {
        val a = audio ?: (ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager).also { audio = it }
        a.requestAudioFocus(foco, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN)
    }

    fun reproducir(ctx: Context, uri: String) {
        detener()
        termino = false
        error = false
        val app = ctx.applicationContext
        val nuevo = MediaPlayer()
        mp = nuevo
        try {
            nuevo.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build(),
            )
            nuevo.setDataSource(app, Uri.parse(uri))
            nuevo.setOnPreparedListener { p ->
                if (mp === p) {
                    listo = true
                    pedirFoco(app)
                    p.start()
                }
            }
            nuevo.setOnCompletionListener { p -> if (mp === p) termino = true }
            nuevo.setOnErrorListener { p, _, _ ->
                if (mp === p) {
                    error = true
                    termino = true
                }
                true
            }
            nuevo.prepareAsync()
        } catch (e: Exception) {
            error = true
            termino = true
        }
    }

    fun pausar(): Boolean {
        val p = mp ?: return false
        if (listo && p.isPlaying) p.pause()
        return true
    }

    fun seguir(ctx: Context): Boolean {
        val p = mp ?: return false
        if (!listo) return false
        pedirFoco(ctx.applicationContext)
        p.start()
        return true
    }

    fun buscar(ms: Int): Boolean {
        val p = mp ?: return false
        if (!listo) return false
        p.seekTo(ms)
        return true
    }

    @Suppress("DEPRECATION")
    fun detener() {
        try {
            mp?.release()
        } catch (e: Exception) {
            // nada
        }
        mp = null
        listo = false
        audio?.abandonAudioFocus(foco)
    }

    fun estado(): HashMap<String, Any> {
        val p = mp
        val mapa = HashMap<String, Any>()
        mapa["hay"] = p != null
        mapa["sonando"] = listo && p?.isPlaying == true
        mapa["posicion"] = if (listo && p != null) p.currentPosition else 0
        mapa["duracion"] = if (listo && p != null) p.duration else 0
        mapa["termino"] = termino
        mapa["error"] = error
        termino = false
        error = false
        return mapa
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
