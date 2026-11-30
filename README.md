# Mi Radio

![Compilar APK](https://github.com/Anderaef/RadioCarro/actions/workflows/compilar-apk.yml/badge.svg)

App de inicio (launcher) para radios Android de carro, esas pantallas tipo tablet que se instalan en el tablero. Reemplaza la pantalla principal del equipo y se abre sola cada vez que se enciende el carro.

Sirve para cualquier marca y modelo de vehículo, siempre que la radio tenga Android 7 o más nuevo. Es fácil de usar para cualquier persona, incluso personas mayores: letras y botones grandes, avisos por voz y todo se configura una sola vez en Ajustes.

Su estilo es el de un **tablero de carro**: fondo negro mate, detalles en ámbar, números grandes tipo velocímetro y nada de brillos que distraigan al manejar.

## Funciones

- **Bienvenida al encender:** tu vehículo entra a la pantalla, prende las luces y la radio saluda en voz alta con tu nombre, te recuerda el cinturón y dice el clima y tus recordatorios. Al terminar la animación pasa sola al inicio, sin tocar nada.
- **Inicio:** un paisaje de montaña que cambia solo con la hora (amanecer, día, atardecer y noche con estrellas y las luces del vehículo prendidas), el reloj en grande y la fecha. Abajo: la canción que suena, la radio FM y **Mis apps**, con 4 apps grandes a un toque.
- **Apagar pantalla:** la pantalla queda en negro y la música sigue sonando. Se enciende con un toque. También puede apagarse sola después de 5, 10 o 30 minutos sin usarla (no se apaga mientras ves un video).
- **Panel rápido:** brillo, volumen, silencio, apagar la música en 15, 30 o 60 minutos, WiFi, Bluetooth y ecualizador.
- **Música:** canción, artista y portada de lo que suene (Bluetooth, USB, Spotify, YouTube Music…), con controles, barra de avance, volumen y ecualizador.
- **Videos:** videoclips del USB en pantalla completa, con aleatorio y repetir. Se leen directo de la memoria, sin copiarlos a la radio. También abre YouTube y Netflix.
- **Radio FM:** abre la app de radio del fabricante con un toque.
- **Mapas:** destinos en Google Maps o Waze, lugares guardados (Casa, Trabajo, Familia) y búsquedas recientes.
- **Teléfono:** teclado grande, contactos favoritos que se llaman con un toque, llamadas recientes y botón de emergencia (ECU 911).
- **Avisos por voz:** saludo, cinturón, clima, mes de la matrícula y recordatorios propios con fecha (cita médica, pagar la luz…).
- **Apps:** todas las apps del equipo. Mantén presionada una para ponerla en **Mis apps** del inicio (sale una ⭐).
- **Ajustes:** foto real de tu vehículo o color del dibujo, nombre del saludo, color de la app (ámbar, rojo, verde o azul), hora de 24 horas, apagado automático, animaciones, ciudad del clima y las apps de radio, teléfono y música del equipo.

### Pensada para cualquier pantalla

- **Se adapta sola:** funciona en radios de 7" y 10", en tablets y en celulares. En pantallas pequeñas todo se reduce en la misma proporción, sin quedar pegado ni cortado.
- **Liviana:** va fluida en radios desde 4 GB de RAM. Las páginas que no se ven quedan quietas, el paisaje se dibuja una sola vez y las animaciones gastan muy poco (se pueden apagar en Ajustes).
- **Avisa si se cierra:** si la app se cierra por un error, la próxima vez que se abra muestra el detalle para poder corregirlo.

---

## 1. Obtener el APK

### Opción A: GitHub Actions (sin instalar nada)

Cada vez que se sube un cambio a este repositorio, GitHub compila la app sola (tarda entre 5 y 15 minutos).

1. Entra a la pestaña **Actions**.
2. Abre la última ejecución de **Compilar APK** que tenga visto verde ✓.
3. Baja hasta **Artifacts** (si no aparece, recarga la página con F5) y descarga **MiRadio-apk**. Es un zip; adentro está `MiRadio.apk`.

También puedes compilar a mano: **Actions → Compilar APK → Run workflow**.

### Opción B: En una PC con Windows

1. Instala [Flutter](https://flutter.dev) y Android Studio. En una terminal, escribe `flutter doctor` y revisa que "Android toolchain" salga en verde. Si te pide licencias, ejecuta `flutter doctor --android-licenses` y acepta todo.
2. Descarga este repositorio (**Code → Download ZIP**) y descomprímelo.
3. Haz doble clic en **`preparar.bat`**. La primera vez tarda varios minutos.
4. Al terminar, `MiRadio.apk` queda en la misma carpeta.

En Linux o Mac usa `bash preparar.sh`.

---

## 2. Instalar en la radio

1. Revisa que la radio sea Android 7 o más nuevo (Ajustes → Información).
2. Copia `MiRadio.apk` a una memoria USB.
3. Conecta la memoria a la radio, abre el explorador de archivos y toca `MiRadio.apk`.
4. Si te lo pide, permite **"Instalar apps de fuentes desconocidas"**.
5. Instálala y ábrela.
6. **Hazla la pantalla de inicio:** presiona el botón de Inicio (la casita), elige **Mi Radio** y marca **Siempre**.
   - Si no pregunta, entra a Mi Radio → Ajustes → **Cambiar app de inicio**.
   - Algunas radios chinas tienen el inicio fijado en "Configuración de fábrica" (la clave suele ser 8888 o 1234). Ahí cambia **solo** la opción del launcher. No toques nada más.

> **Para actualizar:** cada compilación de GitHub sale con una firma distinta. Si al instalar una versión nueva dice "App no instalada", desinstala la anterior primero.

## 3. Dar el permiso de música (una sola vez)

Para ver el nombre de la canción y la portada:

1. Mi Radio → Ajustes → **Dar permiso**.
2. En "Acceso a notificaciones", activa **Mi Radio** y acepta.
3. Vuelve con el botón atrás.

Sin este permiso los botones de música igual funcionan, pero no se ve qué canción suena.

## 4. Configurar (Mi Radio → Ajustes)

- **Tu vehículo:** foto real o color del dibujo, y el nombre para el saludo.
- **Pantalla:** hora de 24 horas, apagado automático y animaciones (apágalas si la radio va lenta).
- **Apps de la radio:** si la radio, el teléfono o la música no abren, elige aquí la app correcta del equipo. Cada fabricante usa apps distintas, así que esto se ajusta una sola vez.
- **Clima:** escribe la ciudad. Necesita internet (WiFi o datos compartidos del celular).
- **Mis apps:** en la página Apps, mantén presionadas las 4 que más uses.
- **Teléfono:** agrega los contactos favoritos.
- **Avisos por voz:** elige qué decir al encender y agrega recordatorios.

## Volver a como estaba

Mi Radio → Ajustes → **Cambiar app de inicio** → elige el inicio original. También puedes desinstalar Mi Radio.

Si Mi Radio se cuelga: baja la barra de arriba de la pantalla, toca el engranaje ⚙️ y entra a **Aplicaciones → Mi Radio → Forzar detención → Desinstalar**. La radio vuelve sola a su inicio original.

---

## Limitaciones

- La sintonía FM, las llamadas por Bluetooth y la cámara de retro son apps del fabricante: Mi Radio las abre, pero no las reemplaza.
- WiFi y Bluetooth abren los ajustes de Android, porque Android no deja que una app los active sola.
- En algunas radios, "Apagar pantalla" deja la luz de fondo muy tenue en vez de apagarla del todo.
- La bienvenida sale cuando la radio arranca. Si la radio se queda "dormida" al quitar la llave en vez de apagarse, no se repite cada vez.
- Los videos se leen directo de la memoria USB: si la sacas, no se pueden ver hasta que la vuelvas a conectar.
- Solo funciona en radios con **Android**. Las radios con sistema cerrado (Linux o WinCE) no permiten instalar apps.

## Si falla la compilación

- **En GitHub:** abre la ejecución con ❌, toca el paso que falló y revisa las últimas líneas en rojo.
- **En la PC:** ejecuta `flutter upgrade` y vuelve a correr `preparar.bat`. La mayoría de errores de Gradle, compileSdk o NDK se arreglan así.

## Probar sin la radio

Instala el APK en un celular o tablet Android y ábrela como una app normal (sin ponerla como pantalla de inicio). También puedes conectar el equipo con la depuración USB activada y ejecutar `flutter run`.

---

## Estructura del proyecto

```
lib/
  main.dart            Arranque, páginas, pantalla apagada y adaptación a la pantalla
  estado.dart          Ajustes guardados y estado de la app
  sistema.dart         Conexión con Android (música, brillo, volumen, apps, selector de archivos)
  tema.dart            Colores y piezas del estilo tablero
  paisaje.dart         Paisaje del inicio según la hora
  camioneta.dart       Dibujo del vehículo
  clima.dart           Clima con Open-Meteo (sin clave)
  voz.dart             Avisos en voz alta
  pantallas/           Una página por archivo
plataforma_android/    MainActivity, servicio de notificaciones, manifest e íconos
preparar.bat / .sh     Scripts para generar el APK
.github/workflows/     Compilación automática en GitHub
```

**Hecho con:** Flutter · Kotlin · Open-Meteo · flutter_tts · video_player

---

Versión 2.2 · Hecho por **Anderson Espinosa** ([@Anderaef](https://github.com/Anderaef)).
