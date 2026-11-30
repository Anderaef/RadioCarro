# Mi Radio: app de inicio para la radio de tu camioneta

Mi Radio reemplaza la pantalla principal de tu radio Android. Se abre sola cada vez que enciendes la camioneta. Está hecha para que una persona mayor la use sin complicarse: letras y botones grandes, y todo se configura una sola vez en Ajustes.

## Qué trae

- **Bienvenida al encender:** la camioneta entra a la pantalla, prende las luces y la radio saluda en voz alta: buenos días con tu nombre, ponte el cinturón, el clima de hoy y tus recordatorios. Se cierra sola en unos segundos o con un toque.
- **Inicio:** un paisaje de montaña que cambia con la hora (amanecer, día, atardecer y noche con estrellas y la camioneta con las luces prendidas), la hora en grande, la fecha, el clima con los próximos 4 días, tus apps favoritas y los botones de **Panel rápido** y **Apagar pantalla**. Abajo: la canción que suena, la radio FM, llamar rápido (tu primer favorito y el ECU 911) y los recordatorios de hoy.
- **Apagar pantalla:** la pantalla se pone negra y la música sigue sonando. Toca en cualquier parte para encenderla. En Ajustes puedes hacer que se apague sola después de 5, 10 o 30 minutos sin tocarla (no se apaga mientras ves un video).
- **Panel rápido:** brillo, volumen, silencio, apagar pantalla, apagar la música en 15, 30 o 60 minutos, WiFi, Bluetooth y ecualizador.
- **Música:** nombre de la canción, artista y portada de lo que suene (Bluetooth, USB, Spotify, YouTube Music…). El fondo toma el color de la portada. Pausa, siguiente, anterior, barra para adelantar, volumen y ecualizador.
- **Videos:** videoclips de tu USB con reproductor propio, **pantalla completa**, aleatorio y repetir. También abre YouTube y Netflix.
- **Radio FM:** abre la app de radio de tu equipo con un toque.
- **Mapas:** escribe un destino y ábrelo en Google Maps o Waze. Guarda Casa, Trabajo y Familia, y recuerda tus últimas búsquedas.
- **Teléfono:** teclado grande, contactos favoritos que se llaman con un toque, llamadas recientes y acceso a los contactos del celular por Bluetooth.
- **Avisos por voz:** saludo, cinturón, clima, mes de la matrícula y tus propios recordatorios con fecha (cita médica, pagar la luz…). Tiene botón para probar la voz.
- **Apps:** todas las apps de la radio. Mantén presionada una para ponerla en el inicio (sale una estrella).
- **Ajustes:** foto o color de la camioneta, nombre del saludo, color de la app, hora de 24 horas, apagar pantalla sola, paisaje automático o fijo, animaciones, ciudad del clima, permiso de música y las apps de radio, teléfono y música de tu equipo.

Está pensada para una radio de 4 GB de RAM: las páginas que no se ven quedan quietas, el paisaje se dibuja una sola vez y las animaciones se pueden apagar en Ajustes.

---

## Paso 1: Generar el APK (una sola vez)

### Opción A: En tu laptop con Windows

1. Necesitas **Flutter** y **Android Studio**. En una terminal, escribe `flutter doctor` y revisa que "Android toolchain" salga en verde. Si te pide licencias, ejecuta `flutter doctor --android-licenses` y acepta todo.
2. Descomprime la carpeta `mi_radio`.
3. Haz doble clic en **`preparar.bat`**.
4. Espera. La primera vez tarda varios minutos porque descarga lo necesario.
5. Cuando termine, el archivo **`MiRadio.apk`** queda dentro de la misma carpeta.

En Linux o Mac usa `bash preparar.sh`.

### Opción B: Que GitHub lo genere por ti, sin instalar nada

1. Crea un repositorio nuevo en GitHub.
2. Sube **todo** el contenido de la carpeta `mi_radio`, incluida la carpeta oculta `.github`.
3. Entra a la pestaña **Actions**. El proceso "Compilar APK" arranca solo y tarda unos 10 minutos.
4. Abre la ejecución terminada y descarga **MiRadio-apk**. Es un zip con el APK adentro.

---

## Paso 2: Instalar en la radio

1. Revisa que tu radio sea Android (Ajustes → Información). Tiene que ser Android 7 o más nuevo.
2. Copia `MiRadio.apk` a una memoria USB.
3. Conecta la memoria a la radio, abre el explorador de archivos y toca `MiRadio.apk`.
4. Si te pregunta, permite **"Instalar apps de fuentes desconocidas"**.
5. Instálala y ábrela.
6. **Hazla tu pantalla de inicio:** presiona el botón de Inicio (la casita), elige **Mi Radio** y marca **"Siempre"**.
   - Si no te pregunta, entra a Mi Radio → Ajustes → **Cambiar app de inicio**.
   - Algunas radios chinas tienen su propio inicio fijado en "Configuración de fábrica" (la clave suele ser 8888 o 1234). Ahí cambia **solo** la opción del launcher o inicio. No toques nada más.

## Paso 3: Dar el permiso de música (una sola vez)

Para que se vea el nombre de la canción y la portada:

1. Entra a Mi Radio → Ajustes → **Dar permiso** (o toca "Ver la canción que suena" en el inicio).
2. Se abre "Acceso a notificaciones". Activa **Mi Radio** y acepta.
3. Vuelve con el botón atrás. Listo.

Sin este permiso los botones de música igual funcionan, pero no se ve qué canción suena.

## Paso 4: Configurar (Mi Radio → Ajustes)

- **Tu camioneta:** una foto real o el color del dibujo, y el nombre para el saludo.
- **Pantalla:** hora de 24 horas, apagar sola, paisaje y animaciones (apágalas si la radio se pone lenta).
- **Apps de la radio:** si la radio, el teléfono o la música no se abren, elige aquí la app correcta de tu equipo. Queda guardada.
- **Clima:** escribe tu ciudad. Necesita internet (WiFi o los datos compartidos del celular).
- **Teléfono:** agrega los contactos favoritos (Casa, hijos, doctor…).
- **Avisos por voz:** elige qué decir al encender y agrega tus recordatorios.

## Para volver a como estaba

Mi Radio → Ajustes → **Cambiar app de inicio** → elige el inicio original. También puedes desinstalar Mi Radio.

## Lo que depende de tu radio

- La sintonía FM, los contactos y llamadas por Bluetooth y la cámara de retro son apps del fabricante. Mi Radio las abre con un toque, pero no las reemplaza.
- "Apagar pantalla" pone la pantalla en negro con el brillo al mínimo. En algunas radios la luz de fondo queda muy tenue en vez de apagarse del todo.
- La bienvenida sale cuando la radio arranca. Si tu radio no se apaga del todo al quitar la llave (se queda "dormida"), la bienvenida no se repite cada vez.
- Al elegir videos, Android los copia a la memoria de la radio. Con videos muy pesados tarda un poco la primera vez.
- WiFi y Bluetooth abren los ajustes de Android, porque Android no deja que una app los prenda sola.

## Si algo falla al compilar

1. Ejecuta `flutter upgrade` y vuelve a correr `preparar.bat`. La mayoría de los errores de Gradle, compileSdk o NDK se arreglan así.
2. Si sigue fallando, copia el mensaje de error completo y mándamelo para corregirlo.

## Para probar sin la radio

Conecta un celular o tablet Android con la depuración USB activada y ejecuta `flutter run`.
