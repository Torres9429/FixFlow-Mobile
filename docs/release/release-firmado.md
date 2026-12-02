# Release firmado de FixFlow: versión, keystore, APK, AAB e instalación

30 de noviembre de 2026

**Integrantes:**

- Amador Casillas Diego Ricardo
- Chávez Martinez Adrian Uxue
- Delgado Heredia Estefany Alexa
- García Gonzalez Antonio
- Rodríguez Torres Rocio

## Resumen de pasos

Esta guía cubre todo lo que hace falta para entregar FixFlow como una app firmada y lista para distribuir. Sigue los pasos en orden. Al final hay una lista de verificación y las evidencias que debe llevar el reporte del integrador.

| Paso | Qué se hace | Quién | Tiempo aprox. |
| --- | --- | --- | --- |
| — | Revisar requisitos | Quien compila | 5 min |
| 1 | Establecer la versión | Cualquiera, por PR | 5 min |
| 2 | Generar la keystore | **Solo la persona custodia** | 10 min |
| 3 | Crear `key.properties` | Persona custodia | 5 min |
| 4 | Conectar la firma en Gradle | Cualquiera, por PR | 15 min |
| 5 | Google Maps: restricción de la API key (opcional) | Dueño del proyecto de Google Cloud | 5 min |
| 6 | Compilar el APK firmado | Persona custodia | 10 a 15 min |
| 7 | Compilar el AAB firmado | Persona custodia | 5 a 10 min |
| 8 | Verificar la firma | Persona custodia | 5 min |
| 9 | Guardar las credenciales | Persona custodia | 15 min |
| 10 | Instalar el release | Todo el equipo | 10 min |
| 11 | Actualizar la documentación | Cualquiera, por PR | 5 min |

## Conceptos antes de comenzar

### Versión

En Android, cada app tiene dos números de versión:

- **versionName**: el texto que ve el usuario, por ejemplo `1.1.0`. Usa versionado semántico, `MAYOR.MENOR.PARCHE`:
  - MAYOR cambia cuando hay cambios incompatibles.
  - MENOR cambia cuando se agregan funciones.
  - PARCHE cambia cuando se corrigen errores.
- **versionCode**: un entero que Android usa para comparar versiones. Cada release debe tener uno **mayor** que el anterior, o Android no deja actualizar.

En Flutter los dos se escriben en una sola línea de `pubspec.yaml`: `version: <versionName>+<versionCode>`.

### Keystore

Es un archivo (`.jks`) protegido con contraseña. Guarda una llave privada y su certificado (nombre, organización, fechas de validez). Dentro del archivo la llave se identifica con un nombre llamado **alias**. La keystore tiene dos contraseñas: una abre el archivo y la otra protege la llave.

### Firma

Al compilar en release, Gradle usa la llave privada para firmar el APK o el AAB. Android revisa esa firma al instalar:

- **Autenticidad**: la firma demuestra que la app viene de quien tiene la llave.
- **Integridad**: si alguien modifica el APK después de firmarlo, la firma deja de valer y Android no lo instala.
- **Continuidad**: una actualización solo se instala encima de la versión anterior si está firmada con la misma llave.

Hoy FixFlow firma el release con la llave de debug. Cada computadora genera la suya automáticamente, así que no identifica al equipo y Google Play la rechaza. Esta guía la reemplaza por una llave propia.

> Si se pierde la keystore o su contraseña, no hay forma de recuperarlas. Ninguna versión nueva podrá instalarse encima de las que ya están en los teléfonos: habría que desinstalar y empezar con otra llave. Por eso existe el paso 9.

### APK y AAB

|  | APK (Android Package) | AAB (Android App Bundle) |
| --- | --- | --- |
| Qué es | El paquete que se instala en el teléfono | Un archivo de publicación. Lleva todo el código y los recursos, y Google Play lo usa para generar APKs a la medida de cada teléfono |
| ¿Se instala directo? | Sí: con adb, con un cable o abriendo el archivo en el teléfono | No. Lo instala Google Play, o se convierte con bundletool |
| Contenido | Código para todos los procesadores (arm, arm64, x86_64) y recursos para todas las pantallas | Lo mismo, pero el teléfono solo descarga lo que necesita, así que la app es más chica |
| Para qué sirve | Demos, pruebas y distribución fuera de la tienda | Google Play: desde agosto de 2021 es obligatorio para apps nuevas |
| Cómo se firma | APK Signature Scheme v2 y v3 (y v1 para Android antiguo) | Firma JAR (v1) con la llave de subida |
| Herramienta manual | `apksigner` (Android SDK) | `jarsigner` (JDK) |
| Comando en Flutter | `flutter build apk --release` | `flutter build appbundle --release` |

En Google Play existe además **Play App Signing**:

- Ustedes firman el AAB con su llave, que se llama **llave de subida** (upload key).
- Google guarda otra llave, la **llave de firma de la app** (app signing key), y con ella firma los APKs que llegan a los usuarios.
- Si pierden la llave de subida, Google puede registrar una nueva. Fuera de Play, es decir en el caso de FixFlow que se instala a mano, perder la llave no tiene remedio.

## Pre requisitos

1. **Comprobar entorno de Flutter y dependencias**: se utilizan `flutter doctor` y `flutter pub get` para verificar que el SDK y las herramientas de Android estén listos y descargar o actualizar las librerías declaradas en `pubspec.yaml`.

```powershell
cd FixFlow-Mobile
flutter doctor
flutter pub get
```

2. **Comprobar keytool**: se utiliza `keytool -help` para confirmar que la herramienta de Java encargada de crear y consultar keystores responde en la terminal (o ubicar su ruta completa dentro del JDK o Android Studio).

```powershell
keytool -help
```

Si dice que no reconoce el comando, úsalo con la ruta completa: `"C:\Program Files\Java\jdk-21.0.12.1\bin\keytool.exe"`. También sirve el que trae Android Studio: `"C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"`.

3. **Comprobar adb**: se utiliza `adb version` para verificar que Android Debug Bridge está disponible y permite instalar o inspeccionar compilaciones en dispositivos o emuladores.

```powershell
adb version
```

Si no lo reconoce, está en `%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe`.

4. **Decidir quién es la persona custodia de la llave.** Esa persona genera la keystore, compila los releases y guarda las credenciales. Los demás no necesitan la llave para desarrollar.

## Paso 1. Establecer la versión

### 1.1 Cambiar pubspec.yaml

Abre `pubspec.yaml` y cambia la línea `version:`

```yaml
# Antes
version: 1.1.0+2
# Después
version: 1.2.0+3
```

- `1.2.0` es el versionName, el que se ve en Ajustes de Android, en el Login y en el Perfil de la app.
- `3` es el versionCode. Cada entrega nueva lo sube en uno: `+4`, `+5`, etc. Nunca se repite ni baja.

No hay que tocar Gradle para esto: `android/app/build.gradle.kts` ya lee esos valores con `versionCode = flutter.versionCode` y `versionName = flutter.versionName`. Tampoco hay que tocar `config/prod.json`: las pantallas de Login y Perfil leen la versión del APK instalado con `package_info_plus`.

### 1.2 Comprobar

Para comprobar la versión se utiliza el siguiente comando, que sirve para compilar una versión de prueba con la configuración de producción e instalarla en el dispositivo o emulador conectado:

```powershell
flutter run --dart-define-from-file=config/prod.json
```

Este comando toma las variables definidas en `config/prod.json`, genera un APK interno de prueba e instala la app en el emulador o el teléfono para verificar que la aplicación arranca bien. Solo que no es el archivo final de la entrega.

Ese APK interno ya trae la versión del pubspec, así que al instalarse puede revisarse en Ajustes → Apps → FixFlow, o en Perfil → «FixFlow · versión 1.2.0».

> **En FixFlow:** captura de Ajustes → Apps → FixFlow con la versión 1.2.0.

## Paso 2. Generar la keystore

### 2.1 Crear una carpeta fuera del proyecto

Para resguardar el archivo de firma fuera del repositorio se utiliza el siguiente comando de PowerShell, que sirve para crear la carpeta de llaves en el perfil del usuario actual:

```powershell
New-Item -ItemType Directory -Force "$env:USERPROFILE\keys"
```

Este comando crea el directorio `keys` dentro de la carpeta personal del usuario y evita errores si el directorio ya existe, manteniendo la keystore separada del código fuente para no subirla por accidente al control de versiones.

> **En FixFlow:** captura de la carpeta creada.

### 2.2 Generar la llave

Para generar la llave privada y el certificado de firma de FixFlow se utiliza el siguiente comando, que sirve para crear el archivo keystore en formato JKS con los parámetros de seguridad y vigencia definidos:

```powershell
keytool -genkey -v `
  -keystore "$env:USERPROFILE\keys\fixflow-upload.jks" `
  -storetype JKS `
  -keyalg RSA -keysize 2048 `
  -validity 10000 `
  -alias fixflow
```

| Opción | Qué significa |
| --- | --- |
| `-genkey` | Genera un par de llaves (privada y pública) y un certificado |
| `-v` | Muestra el detalle de lo que hace |
| `-keystore` | Dónde se guarda el archivo |
| `-storetype JKS` | Formato del archivo. Es el que usa la guía oficial de Flutter |
| `-keyalg RSA -keysize 2048` | Algoritmo y tamaño de la llave |
| `-validity 10000` | Días de validez, unos 27 años. Google Play pide que dure al menos hasta 2033 |
| `-alias fixflow` | Nombre de la llave dentro del archivo |

> **En FixFlow:** captura del comando `keytool -genkey`.

### 2.3 Responder las preguntas

keytool pide los siguientes datos. Se recomienda utilizar datos del equipo, no los de una persona:

| Pregunta | Ejemplo |
| --- | --- |
| Introduzca la contraseña del almacén de claves | Una contraseña fuerte de 12 o más caracteres. Anótala en el gestor del paso 9 |
| ¿Cuáles son su nombre y su apellido? | FixFlow |
| ¿Cuál es el nombre de su unidad de organización? | Desarrollo Movil |
| ¿Cuál es el nombre de su organización? | UTEZ |
| ¿Cuál es el nombre de su ciudad o localidad? | Emiliano Zapata |
| ¿Cuál es el nombre de su estado o provincia? | Morelos |
| ¿Cuál es el código de país de dos letras? | MX |
| ¿Es correcto? | si |
| Contraseña de la clave para `<fixflow>` | Enter para usar la misma del almacén, o una distinta (anótala también) |

Es normal que al final salga una advertencia de que JKS es un formato propietario y que se recomienda migrar a PKCS12. Se puede ignorar.

> **En FixFlow:** captura de las respuestas (sin mostrar contraseñas).

### 2.4 Comprobar que se creó

Para verificar que el almacén y la llave quedaron bien creados se utiliza el siguiente comando, que sirve para consultar el contenido del archivo keystore y mostrar los datos del certificado y sus huellas digitales:

```powershell
keytool -list -v -keystore "$env:USERPROFILE\keys\fixflow-upload.jks" -alias fixflow
```

Pide la contraseña y muestra:

- el propietario (`CN=FixFlow, OU=Desarrollo Movil, O=UTEZ...`),
- las fechas de validez,
- las huellas SHA-1 y SHA-256.

Copia las huellas al reporte. El SHA-1 se usa en el paso 5 si se restringe la API key de Google Maps.

> **En FixFlow:** captura de `keytool -list -v` con propietario, validez y huellas.

## Paso 3. Crear key.properties

Este archivo le dice a Gradle dónde está la keystore y cuáles son sus contraseñas. Va en `FixFlow-Mobile/android/key.properties`:

```properties
storePassword=<contraseña del almacén>
keyPassword=<contraseña de la clave>
keyAlias=fixflow
storeFile=C:/Users/<tu-usuario>/keys/fixflow-upload.jks
```

- En `storeFile` usa diagonales normales (`/`), no `\`: Java interpreta `\` como carácter especial.
- No pongas comillas ni espacios alrededor del `=`.
- Si la contraseña de la clave es la misma que la del almacén, repítela en las dos líneas.

### 3.1 Confirmar que Git lo ignora

`android/.gitignore` ya tiene estas líneas:

```
key.properties
**/*.keystore
**/*.jks
```

Para confirmarlo:

```powershell
git check-ignore -v android/key.properties
git status --short
```

El primer comando debe imprimir la regla de `android/.gitignore` que lo ignora. En `git status`, `key.properties` no debe aparecer. Si aparece, detente y no hagas commit.

## Paso 4. Conectar la firma en Gradle

Archivo: `android/app/build.gradle.kts`. Este cambio sí se sube al repo, porque no lleva ningún secreto.

### 4.1 Imports al inicio del archivo, antes de plugins { }

Para cargar el archivo `.properties` desde el sistema de archivos de Java se agregan estas importaciones al inicio de `android/app/build.gradle.kts`, antes del bloque `plugins { }`:

```kotlin
import java.io.FileInputStream
import java.util.Properties
```

Estas importaciones sirven para abrir el archivo de propiedades (`FileInputStream`) y leer sus pares clave=valor en memoria (`Properties`).

### 4.2 Leer key.properties, entre plugins { } y android { }

Para comprobar si existe el archivo `android/key.properties` y cargar sus valores solo cuando está presente se agrega este bloque entre `plugins { }` y `android { }`:

```kotlin
// Firma del release: lee android/key.properties (no está en Git).
// Si el archivo no existe, el release se firma con la llave de debug,
// para que `flutter run --release` siga funcionando en todas las máquinas.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val tieneLlaveRelease = keystorePropertiesFile.exists()
if (tieneLlaveRelease) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
```

`rootProject` es la carpeta `android/`, por eso el archivo va en `android/key.properties`.

Este bloque busca `key.properties` relativo a `rootProject`, guarda el resultado booleano en `tieneLlaveRelease` y, si el archivo existe, carga `storePassword`, `keyPassword`, `keyAlias` y `storeFile`. Si no existe en otra máquina de desarrollo, permite que el build siga funcionando con la configuración por defecto sin romper el flujo del equipo.

### 4.3 Agregar signingConfigs dentro de android { }, antes de buildTypes

Para definir la configuración de firma release a partir de los valores leídos en `keystoreProperties` se agrega este bloque dentro de `android { }`, antes de `buildTypes`:

```kotlin
    signingConfigs {
        if (tieneLlaveRelease) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }
```

Este bloque crea la configuración `release` únicamente cuando `tieneLlaveRelease` es verdadero y asigna el alias, las contraseñas y la ruta del archivo `.jks` mediante `file(...)`.

### 4.4 Reemplazar el bloque buildTypes

Para que las compilaciones en modo release utilicen la firma configurada en `signingConfigs` cuando exista `android/key.properties` (y mantengan la firma debug como respaldo cuando no exista), se actualiza el bloque `buildTypes` dentro de `android { }`.

```kotlin
    // Antes
    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }

    // Después
    buildTypes {
        release {
            signingConfig = if (tieneLlaveRelease) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
```

Este cambio conecta la configuración de firma release al tipo de compilación correspondiente, evitando que el paquete final salga firmado con la llave debug cuando la llave de FixFlow está presente.

### 4.5 Así queda el archivo completo

El archivo conserva el bloque de `local.properties` que lee la API key de Google Maps (`MAPS_API_KEY`) y su `manifestPlaceholders`. Sin esa línea el manifest no encuentra `${MAPS_API_KEY}` y el build falla.

```kotlin
import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val localProperties = Properties().apply {
    val archivo = rootProject.file("local.properties")
    if (archivo.exists()) {
        archivo.inputStream().use { stream -> load(stream) }
    }
}
val mapsApiKey = (localProperties.getProperty("MAPS_API_KEY") ?: System.getenv("MAPS_API_KEY") ?: "").trim()

// Firma del release: lee android/key.properties (no está en Git).
// Si el archivo no existe, el release se firma con la llave de debug,
// para que `flutter run --release` siga funcionando en todas las máquinas.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val tieneLlaveRelease = keystorePropertiesFile.exists()
if (tieneLlaveRelease) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "utez.edu.mx.fix_flow"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "utez.edu.mx.fix_flow"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // Si falta MAPS_API_KEY en local.properties se usa un marcador para evitar crash al iniciar el mapa
        manifestPlaceholders["MAPS_API_KEY"] = mapsApiKey.ifEmpty { "SIN_API_KEY" }
    }

    signingConfigs {
        if (tieneLlaveRelease) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (tieneLlaveRelease) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
```

### 4.6 Comprobar qué llave usa el release

Desde la carpeta `android` del proyecto:

```powershell
.\gradlew.bat :app:signingReport
```

En la sección `Variant: release` debe aparecer:

```
Config: release
Store: C:\Users\<tu-usuario>\keys\fixflow-upload.jks
Alias: fixflow
SHA1: 95:1F:21:3E:5F:20:06:28:D3:D8:82:28:FC:E4:B5:FD:AD:FC:22:4A
SHA-256: 7A:2B:AE:D8:77:40:F1:10:09:58:D1:38:21:56:B0:92:58:9B:90:C4:24:71:71:21:34:3E:64:ED:D9:D8:F4:A6
```

Si dice `Config: debug` y `AndroidDebugKey`, Gradle no encontró `android/key.properties`.

> **En FixFlow:** captura de `signingReport` en la variante release.

### 4.7 Limpiar antes del primer build firmado

Para asegurar que Gradle no reutilice compilaciones o cachés previas antes de generar el primer paquete firmado, se ejecutan estos comandos antes de compilar:

```powershell
flutter clean
flutter pub get
```

`flutter clean` elimina los directorios de compilación anteriores (`build/` y artefactos intermedios) para forzar una compilación limpia con la nueva firma, y `flutter pub get` descarga o verifica las dependencias del proyecto para dejar el entorno listo.

## Paso 5. Google Maps: restricción de la API key (opcional)

Durante el desarrollo y la demostración, la API key de Google Maps de FixFlow está configurada **sin restricciones de aplicación**. Así el mapa funciona igual en debug y en el release firmado, sin importar qué equipo compile la app ni con qué llave. Por eso **este paso no hace falta para generar ni instalar el release**.

Google Cloud recomienda restringir la clave antes de publicar la app en una tienda o de usarla en producción real. Este paso documenta cómo hacerlo cuando llegue ese momento.

| Configuración de la clave | Debug (`flutter run`) | Release con `fixflow-upload.jks` |
| --- | --- | --- |
| Sin restricciones (actual) | Funciona | Funciona |
| Restringida a Apps para Android | Solo con el SHA-1 de debug registrado | Solo con el SHA-1 de release registrado |

### 5.1 Obtener el SHA-1

```powershell
keytool -list -v -keystore "$env:USERPROFILE\keys\fixflow-upload.jks" -alias fixflow
```

Copia la línea `SHA1`. En FixFlow es:

```
95:1F:21:3E:5F:20:06:28:D3:D8:82:28:FC:E4:B5:FD:AD:FC:22:4A
```

También sale en `.\gradlew.bat :app:signingReport`, en `Variant: release`.

### 5.2 Aplicar la restricción en Google Cloud Console (al publicar)

Lo hace quien es dueño del proyecto de Google Cloud donde se creó la API key. El SHA-1 no es secreto, se puede compartir.

1. Entra a https://console.cloud.google.com con la cuenta del proyecto.
2. Menú → **APIs y servicios** → **Credenciales**.
3. Abre la API key que usa FixFlow.
4. En **Restricciones de aplicaciones**, elige **Apps para Android** y agrega:
   - Paquete `utez.edu.mx.fix_flow` con el SHA-1 de release.
   - Paquete `utez.edu.mx.fix_flow` con el SHA-1 de debug de cada integrante que use `flutter run`.
5. En **Restricciones de API**, deja solo **Maps SDK for Android**.
6. **Guardar**. Los cambios pueden tardar hasta 5 minutos.

Si al restringir la clave falta alguna huella, el mapa sale gris en esa compilación: basta con agregar el SHA-1 que falta.

## Paso 6. Compilar el APK firmado

Este paso genera el paquete instalable de liberación para pruebas, demostraciones o distribución directa con la firma configurada en el paso 4.

### 6.1 config/prod.json

Ya tiene la URL del back desplegado:

```json
{
  "ENV": "prod",
  "API_BASE_URL": "http://3.233.15.255:8083/api",
  "LOG_HTTP": "false",
  "FIREBASE": "true"
}
```

### 6.2 Permitir http hacia esa IP en release

Android bloquea las URLs `http://` en release, salvo las que aparecen en `android/app/src/main/res/xml/network_security_config.xml`. Si ese archivo no incluye la IP del servidor, el release no conecta al back. Agrega la IP del servidor:

```xml
<?xml version="1.0" encoding="utf-8"?>
<!-- Release: el back desplegado no tiene https. Solo se permite http hacia estas IPs;
     todo lo demás (Cloudinary, Firebase, Google Maps) sigue obligado a https.
     Si cambia la URL del back, se actualiza aquí y en config/prod.json. -->
<network-security-config>
    <domain-config cleartextTrafficPermitted="true">
        <domain includeSubdomains="false">3.233.15.255</domain>
        <domain includeSubdomains="false">10.0.2.2</domain>
    </domain-config>
</network-security-config>
```

- En `<domain>` va solo la IP, sin `http://`, sin puerto y sin `/api`.
- Si algún día el back tiene https (por ejemplo `https://api.fixflow.mx`), ese dominio no necesita estar en el XML.

### 6.3 Comprobar que el back responde

Desde el navegador del teléfono o de cualquier computadora con internet:

```
http://3.233.15.255:8083/api/tipos-incidencia
```

Debe responder con un JSON de «Sesión no válida» (401). Eso confirma que el servidor está arriba y que el puerto 8083 está abierto. Si no carga, revisa el security group de AWS antes de compilar.

### 6.4 Compilar

```powershell
flutter build apk --release --dart-define-from-file=config/prod.json
```

- La primera vez tarda unos 10 minutos, por R8.
- Resultado: `build/app/outputs/flutter-apk/app-release.apk`.

Opcional: un APK por procesador, más ligero (un teléfono normal usa el `arm64-v8a`):

```powershell
flutter build apk --release --split-per-abi --dart-define-from-file=config/prod.json
```

Genera `app-armeabi-v7a-release.apk`, `app-arm64-v8a-release.apk` y `app-x86_64-release.apk` en la misma carpeta.

> **En FixFlow:** captura de la salida de `flutter build apk` con la ruta y el tamaño.

### 6.5 Ponerle nombre de entrega

Para identificar claramente la versión y el número de compilación del paquete antes de compartirlo o instalarlo se utiliza el siguiente comando de PowerShell, que sirve para copiar el APK generado al Escritorio con un nombre descriptivo:

```powershell
Copy-Item build\app\outputs\flutter-apk\app-release.apk "$env:USERPROFILE\Desktop\FixFlow-1.2.0+3.apk"
```

Este comando copia `app-release.apk` desde la carpeta de compilación hacia el Escritorio del usuario actual, conservando el archivo original en `build/` y renombrando la copia con el formato `FixFlow-<versionName>+<versionCode>.apk`.

## Paso 7. Compilar el AAB firmado

Para generar el paquete de distribución en formato Android App Bundle firmado con la llave de subida de FixFlow y las variables de producción se utiliza el siguiente comando, que sirve para compilar el `.aab` en modo release:

```powershell
flutter build appbundle --release --dart-define-from-file=config/prod.json
```

- Resultado: `build/app/outputs/bundle/release/app-release.aab`.
- Gradle usa la misma `signingConfig`, así que el AAB queda firmado con la misma llave.
- El AAB no se instala directo. En la entrega sirve como evidencia de que la app está lista para la tienda. Para probarlo en un teléfono, ve al paso 10.4.

> **En FixFlow:** captura de la salida de `flutter build appbundle` con la ruta y el tamaño.

### Firma manual (solo como referencia)

Si no se tuviera la firma en Gradle, también se podría firmar a mano después de compilar:

APK, con `apksigner`. Está en `%LOCALAPPDATA%\Android\Sdk\build-tools\<versión>\`:

```powershell
apksigner sign --ks "$env:USERPROFILE\keys\fixflow-upload.jks" --ks-key-alias fixflow --out FixFlow-firmado.apk app-release-unsigned.apk
```

AAB, con `jarsigner`. Viene con el JDK:

```powershell
jarsigner -keystore "$env:USERPROFILE\keys\fixflow-upload.jks" app-release.aab fixflow
```

Con la configuración del paso 4 nada de esto hace falta: Flutter ya entrega los dos archivos firmados.

## Paso 8. Verificar la firma

Antes de entregar o instalar los paquetes, se comprueba que ambos artefactos estén firmados con la llave propia del proyecto y no con la llave temporal de debug.

### 8.1 APK

Para revisar el certificado embebido en el APK compilado se utiliza el siguiente comando, que sirve para imprimir los datos del certificado y validar la firma del paquete:

```powershell
keytool -printcert -jarfile build\app\outputs\flutter-apk\app-release.apk
```

El propietario debe ser `CN=FixFlow, OU=Desarrollo Movil, O=UTEZ...` y la huella SHA-256 debe coincidir con la del paso 2.4. Si dice `CN=Android Debug`, Gradle no encontró `key.properties`: revisa el paso 3.

Verificación completa con `apksigner`, que muestra los esquemas v1, v2 y v3:

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\build-tools\<versión>\apksigner.bat" verify --verbose --print-certs build\app\outputs\flutter-apk\app-release.apk
```

Debe decir `Verified using v2 scheme (APK Signature Scheme v2): true`.

### 8.2 AAB

Para comprobar que el archivo `.aab` está firmado correctamente con la llave de FixFlow se utiliza el siguiente comando, que sirve para verificar la firma del paquete y mostrar los detalles del certificado utilizado:

```powershell
jarsigner -verify -verbose -certs build\app\outputs\bundle\release\app-release.aab
```

Debe terminar con `jar verified.` y mostrar el mismo propietario. Este comando revisa la firma JAR del archivo `app-release.aab` y detalla el certificado y el alias con los que fue firmado el paquete.

> **En FixFlow:** captura de `keytool -printcert` del APK y `jarsigner -verify` del AAB.

## Paso 9. Guardar las credenciales

### 9.1 Qué se guarda y dónde

| Credencial | ¿Va en Git? | Dónde vive | Respaldo |
| --- | --- | --- | --- |
| `fixflow-upload.jks` (keystore) | No | `C:\Users\<custodia>\keys\` | ZIP cifrado en Drive privado y en una USB |
| Contraseña del almacén y de la clave | No | Gestor de contraseñas (Bitwarden o similar) | Bóveda compartida con un segundo integrante |
| `android/key.properties` | No (ya está en el `.gitignore`) | Solo en la máquina de la persona custodia | No hace falta: se rehace con los datos del gestor |
| API key de Google Maps | No | `android/local.properties` (`MAPS_API_KEY=`) | Gestor de contraseñas |
| `FixFlow-Backend/.env` (BD, JWT, Cloudinary) | No (ya está en el `.gitignore`) | Servidor donde corre el back | Gestor de contraseñas |
| JSON de la cuenta de servicio de Firebase (`...-firebase-adminsdk-...json`) | No | Fuera de los repos. El back lo lee por `FIREBASE_CREDENTIALS` | Gestor de contraseñas o ZIP cifrado |
| `android/app/google-services.json` | Sí | Repo | No es secreto: es configuración pública del cliente de Firebase |
| `config/*.json` | Sí | Repo | No deben llevar secretos: quedan grabados dentro del APK |
| `.env.example` | Sí | Repo del back | Es una plantilla sin valores reales |

### 9.2 Hacer el respaldo cifrado de la keystore

Con 7-Zip:

1. Clic derecho en `fixflow-upload.jks` → 7-Zip → Añadir al archivo.
2. Formato 7z, método de cifrado AES-256, una contraseña y la casilla Cifrar nombres de archivo.
3. Sube el `.7z` a una carpeta privada de Drive y guarda una copia en una USB.
4. Guarda la contraseña del `.7z` en el gestor, en la misma entrada de la keystore.

### 9.3 Entrada en el gestor de contraseñas

Una entrada llamada «FixFlow — keystore Android» con estos campos:

- Contraseña del almacén
- Contraseña de la clave
- Alias: `fixflow`
- Huellas SHA-1 y SHA-256 (paso 2.4)
- Fecha de creación y quién es la persona custodia
- Dónde están los respaldos y la contraseña del `.7z`

### 9.4 Reglas

- No mandar la keystore ni las contraseñas por WhatsApp, correo o Discord.
- No subirlas a Git, ni siquiera a una rama temporal: aunque se borre después, queda en el historial.
- Si una contraseña se filtra, generar otra llave (paso 2) y avisar al equipo que hay que reinstalar la app.

## Paso 10. Instalar el release

### 10.1 Antes de instalar: desinstalar la versión anterior

Los teléfonos que tienen FixFlow firmado con la llave de debug no aceptan la versión nueva encima, porque la firma es distinta. Android responde «La app no está instalada» o, con adb, `INSTALL_FAILED_UPDATE_INCOMPATIBLE`. Esto solo pasa una vez, con este cambio de llave.

- En el teléfono: Ajustes → Apps → FixFlow → Desinstalar.
- Con adb:

```powershell
adb uninstall utez.edu.mx.fix_flow
```

### 10.2 Opción A: con cable (adb)

1. En el teléfono, activa las Opciones de desarrollador (Ajustes → Acerca del teléfono → toca 7 veces Número de compilación) y la Depuración USB.
2. Conéctalo y acepta el aviso «¿Permitir depuración USB?».
3. Comprueba que aparece:

```powershell
adb devices
```

4. Instala:

```powershell
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

Si hay varios dispositivos conectados: `adb -s <id> install -r ...`. `-r` reemplaza la app si ya estaba instalada con la misma firma. También sirve `flutter install`, que instala el último APK release que se compiló.

### 10.3 Opción B: sin cable (compartir el archivo)

1. Sube `FixFlow-1.2.0+3.apk` a una carpeta de Drive compartida con el equipo.
2. En el teléfono, descárgalo y ábrelo.
3. Android pide permiso para instalar apps desconocidas desde Drive o el navegador. Actívalo para esa app.
4. Si aparece Google Play Protect, elige «Instalar de todas formas». La app no viene de la tienda, por eso avisa.

### 10.4 Opción C: instalar desde el AAB con bundletool (para demostrar el AAB)

1. Descarga `bundletool-all-<versión>.jar` desde https://github.com/google/bundletool/releases y guárdalo como `bundletool.jar`.
2. Genera los APKs del teléfono conectado:

```powershell
java -jar bundletool.jar build-apks `
  --bundle=build\app\outputs\bundle\release\app-release.aab `
  --output=FixFlow.apks `
  --connected-device `
  --ks="$env:USERPROFILE\keys\fixflow-upload.jks" `
  --ks-key-alias=fixflow
```

3. Instálalos:

```powershell
java -jar bundletool.jar install-apks --apks=FixFlow.apks
```

Esto simula lo que hace Google Play: solo instala las partes que ese teléfono necesita.

### 10.5 Comprobar la instalación

1. Ajustes → Apps → FixFlow muestra la versión 1.2.0.
2. Abre la app. No debe aparecer la cinta naranja MOCK ni DEV: si aparece, se compiló sin `prod.json`.
3. Inicia sesión con un usuario de prueba. Si conecta, la URL de `prod.json` y `network_security_config.xml` están bien.
4. Perfil → «FixFlow · versión 1.2.0».
5. Crea un reporte con foto y GPS para confirmar los permisos de cámara y ubicación en release.
6. Con un usuario operativo, abre el mapa de asignadas y confirma que el mapa carga.

> **En FixFlow:** captura de `adb install` con `Success` y de la app instalada.

### 10.6 Problemas comunes

| Pasa esto | Causa | Solución |
| --- | --- | --- |
| «La app no está instalada» / `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | Hay una versión firmada con otra llave | Desinstala (10.1) e instala otra vez |
| `INSTALL_FAILED_VERSION_DOWNGRADE` | El versionCode nuevo es menor que el instalado | Sube el número después del `+` en el pubspec y recompila |
| El APK sale firmado con `CN=Android Debug` | Gradle no encontró `android/key.properties` | Revisa que el archivo esté en `android/`, no en `android/app/` |
| `Keystore file ... not found` | La ruta de `storeFile` está mal o usa `\` | Usa la ruta absoluta con `/` |
| `Keystore was tampered with, or password was incorrect` | Contraseña equivocada | Cópiala del gestor y revisa que no haya espacios al final |
| La app no conecta al back | La IP falta en `network_security_config.xml`, la URL de `prod.json` está mal o el security group de AWS no abre el 8083 | Revisa los pasos 6.1 a 6.3 y recompila |
| El mapa sale gris, solo en release | La API key se restringió y no tiene el SHA-1 del release | Agrégalo (paso 5.2) y espera unos minutos. No hace falta recompilar |
| El mapa sale gris en debug y en release | Falta `MAPS_API_KEY` en `local.properties` o la API no está habilitada | Agrega la clave, habilita «Maps SDK for Android» y recompila |
| Play Protect bloquea la instalación | La app no viene de la tienda | «Más detalles» → «Instalar de todas formas» |

## Paso 11. Actualizar la documentación

En `docs/architecture/ambientes-y-compilacion.md`, sección 4, reemplaza:

> El release se firma con la clave de debug: sirve para la demo, no para publicar en una tienda.

por:

> El release se firma con la llave del equipo si existe `android/key.properties`; si no, con la de debug. Pasos en `release-firmado.md`.

### Qué se sube al repo y qué no

| Se sube (por PR a develop) | No se sube nunca |
| --- | --- |
| `pubspec.yaml` (versión) | `android/key.properties` |
| `config/prod.json` (URL del back) | `android/local.properties` (API key de Maps) |
| `android/app/src/main/res/xml/network_security_config.xml` | `*.jks`, `*.keystore` |
| `android/app/build.gradle.kts` (firma) | Los APK y AAB (`build/` ya está ignorado) |
| `docs/architecture/release-firmado.md` y `ambientes-y-compilacion.md` | Contraseñas, `.env`, JSON de la cuenta de servicio |

Antes del commit, revisa con `git status` que no aparezca ningún archivo de la columna derecha.

## Lista de verificación final

- [ ] `pubspec.yaml` tiene una versión distinta de `1.1.0+2`, con versionCode mayor al anterior
- [ ] La keystore existe fuera del repo y `keytool -list` la abre
- [ ] `android/key.properties` existe y Git lo ignora
- [ ] `build.gradle.kts` firma el release con `signingConfigs.release` y conserva `manifestPlaceholders["MAPS_API_KEY"]`
- [ ] `config/prod.json` apunta a `http://3.233.15.255:8083/api`
- [ ] `network_security_config.xml` incluye `3.233.15.255`
- [ ] El APK y el AAB compilan con `prod.json`
- [ ] `keytool -printcert` y `jarsigner -verify` muestran `CN=FixFlow`, no `Android Debug`
- [ ] La keystore está respaldada cifrada en dos lugares y las contraseñas están en el gestor
- [ ] Se desinstaló la versión de debug y se instaló la nueva en al menos un teléfono
- [ ] Ajustes y Perfil muestran la versión nueva, sin cinta MOCK ni DEV, el login conecta al back y el mapa carga
- [ ] `ambientes-y-compilacion.md` está actualizado

## Evidencias para el reporte del integrador

| # | Captura | Sección del reporte |
| --- | --- | --- |
| 1 | Línea `version:` del `pubspec.yaml` antes y después | Versionamiento |
| 2 | Terminal de `keytool -genkey` terminando bien (sin mostrar contraseñas) | Keystore |
| 3 | `keytool -list -v` con propietario, validez y huellas | Keystore |
| 4 | Bloques `signingConfigs` y `buildTypes` de `build.gradle.kts` | Firma |
| 5 | `git check-ignore -v android/key.properties` | Resguardo |
| 6 | Salida de `flutter build apk` y `flutter build appbundle` con las rutas y los tamaños | APK vs AAB |
| 7 | `keytool -printcert -jarfile` del APK y `jarsigner -verify` del AAB | Firma |
| 8 | Entrada del gestor de contraseñas con los campos tapados y carpeta del respaldo cifrado | Resguardo |
| 9 | `adb install` con `Success`, o la pantalla de instalación en el teléfono | Instalación |
| 10 | Ajustes → Apps → FixFlow con la versión, y Perfil con la versión | Instalación |
| 11 | Login conectado al back desplegado y mapa de asignadas cargando en el release | Instalación |
