@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo.
echo  ===== Mi Radio: generando el APK =====
echo.

where flutter >nul 2>nul
if errorlevel 1 (
  echo No encontre Flutter. Instala Flutter y Android Studio primero.
  goto error
)

echo [1/5] Creando la parte de Android...
call flutter create . --platforms=android --org com.anderson --project-name mi_radio
if errorlevel 1 goto error

echo [2/5] Copiando la configuracion de la app de inicio...
copy /Y "plataforma_android\AndroidManifest.xml" "android\app\src\main\AndroidManifest.xml" >nul
if not exist "android\app\src\main\kotlin\com\anderson\mi_radio" mkdir "android\app\src\main\kotlin\com\anderson\mi_radio"
copy /Y "plataforma_android\MainActivity.kt" "android\app\src\main\kotlin\com\anderson\mi_radio\MainActivity.kt" >nul
copy /Y "plataforma_android\OyenteNotificaciones.kt" "android\app\src\main\kotlin\com\anderson\mi_radio\OyenteNotificaciones.kt" >nul
xcopy /E /Y /I /Q "plataforma_android\res" "android\app\src\main\res" >nul

echo [3/5] Descargando paquetes...
call flutter pub get
if errorlevel 1 goto error

echo [4/5] Compilando (tarda unos minutos la primera vez)...
call flutter build apk --release
if errorlevel 1 goto error

echo [5/5] Listo.
copy /Y "build\app\outputs\flutter-apk\app-release.apk" "MiRadio.apk" >nul
echo.
echo  ===== El archivo MiRadio.apk esta en esta carpeta =====
echo.
pause
exit /b 0

:error
echo.
echo  Algo fallo. Copia el mensaje de error de arriba y mandamelo.
echo.
pause
exit /b 1
