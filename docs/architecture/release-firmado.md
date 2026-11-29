# Release firmado de FixFlow: versión, keystore, APK, AAB e instalación

Esta guía cubre todo lo que hace falta para entregar FixFlow como una app firmada y lista para distribuir. Sigue los pasos en orden. Al final hay una lista de verificación y las evidencias que debe llevar el reporte del integrador.

| Paso | Qué se hace | Quién | Tiempo aprox. |
| --- | --- | --- | --- |
| 0 | Revisar requisitos | Quien compila | 5 min |
| 1 | Subir la versión | Cualquiera, por PR | 5 min |
| 2 | Generar la keystore | **Solo la persona custodia** | 10 min |
| 3 | Crear `key.properties` | Persona custodia | 5 min |
| 4 | Conectar la firma en Gradle | Cualquiera, por PR | 15 min |
| 5 | Compilar el APK firmado | Persona custodia | 10 a 15 min |
| 6 | Compilar el AAB firmado | Persona custodia | 5 a 10 min |
| 7 | Verificar la firma | Persona custodia | 5 min |
| 8 | Guardar las credenciales | Persona custodia | 15 min |
| 9 | Instalar el release | Todo el equipo | 10 min |
| 10 | Actualizar la documentación | Cualquiera, por PR | 5 min |

---

## Conceptos antes de empezar

### Versión

En Android, cada app tiene dos números de versión:

- **versionName**: el texto que ve el usuario, por ejemplo `1.1.0`. Usa versionado semántico, `MAYOR.MENOR.PARCHE`:
  - MAYOR cambia cuando hay cambios incompatibles.
  - MENOR cambia cuando se agregan funciones.
  - PARCHE cambia cuando se corrigen errores.
- **versionCode**: un entero que Android usa para comparar versiones. Cada release debe tener uno **mayor** que el anterior, o Android no deja actualizar.

En Flutter los dos se escriben en una sola línea de `pubspec.yaml`: `version: <versionName>+<versionCode>`.

### Keystore

Es un archivo (`.jks`) protegido con contraseña. Guarda una **llave privada** y su **certificado** (nombre, organización, fechas de validez). Dentro del archivo la llave se identifica con un nombre llamado **alias**. La keystore tiene dos contraseñas: una abre el archivo y la otra protege la llave.

### Firma

Al compilar en release, Gradle usa la llave privada para firmar el APK o el AAB. Android revisa esa firma al instalar:

- **Autenticidad**: la firma demuestra que la app viene de quien tiene la llave.
- **Integridad**: si alguien modifica el APK después de firmarlo, la firma deja de valer y Android no lo instala.
- **Continuidad**: una actualización solo se instala encima de la versión anterior si está firmada con la **misma** llave.

Hoy FixFlow firma el release con la llave de **debug**. Cada computadora genera la suya automáticamente, así que no identifica al equipo y Google Play la rechaza. Esta guía la reemplaza por una llave propia.

> Si se pierde la keystore o su contraseña, no hay forma de recuperarlas. Ninguna versión nueva podrá instalarse encima de las que ya están en los teléfonos: habría que desinstalar y empezar con otra llave. Por eso existe el paso 8.

### APK y AAB

| | APK (Android Package) | AAB (Android App Bundle) |
| --- | --- | --- |
| Qué es | El paquete que se instala en el teléfono | Un archivo de publicación. Lleva todo el código y los recursos, y Google Play lo usa para generar APKs a la medida de cada teléfono |
| ¿Se instala directo? | Sí: con `adb`, con un cable o abriendo el archivo en el teléfono | No. Lo instala Google Play, o se convierte con `bundletool` |
| Contenido | Código para todos los procesadores (arm, arm64, x86_64) y recursos para todas las pantallas | Lo mismo, pero el teléfono solo descarga lo que necesita, así que la app es más chica |
| Para qué sirve | Demos, pruebas y distribución fuera de la tienda | Google Play: desde agosto de 2021 es obligatorio para apps nuevas |
| Cómo se firma | APK Signature Scheme v2 y v3 (y v1 para Android antiguo) | Firma JAR (v1) con la llave de subida |
| Herramienta manual | `apksigner` (Android SDK) | `jarsigner` (JDK) |
| Comando en Flutter | `flutter build apk --release` | `flutter build appbundle --release` |

En Google Play existe además **Play App Signing**:

- Ustedes firman el AAB con su llave, que se llama **llave de subida** (*upload key*).
- Google guarda otra llave, la **llave de firma de la app** (*app signing key*), y con ella firma los APKs que llegan a los usuarios.
- Si pierden la llave de subida, Google puede registrar una nueva. Fuera de Play, es decir en el caso de FixFlow que se instala a mano, perder la llave no tiene remedio.

---

## Paso 0. Requisitos

1. Que Flutter compile sin problemas:

   ```powershell
   cd FixFlow-Mobile
   flutter doctor
   flutter pub get
   ```

2. Que `keytool` funcione. Viene con el JDK:

   ```powershell
   keytool -help
   ```

   Si dice que no reconoce el comando, úsalo con la ruta completa: `"C:\Program Files\Java\jdk-21.0.12.1\bin\keytool.exe"`. También sirve el que trae Android Studio: `"C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"`.

3. Que `adb` funcione, para instalar:

   ```powershell
   adb version
   ```

   Si no lo reconoce, está en `%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe`.

4. Decidir quién es la **persona custodia** de la llave. Esa persona genera la keystore, compila los releases y guarda las credenciales. Los demás no necesitan la llave para desarrollar.

---

## Paso 1. Subir la versión

### 1.1 Cambiar `pubspec.yaml`

Abre `pubspec.yaml` y cambia la línea `version` (la 19):

```yaml
# Antes
version: 1.0.0+1

# Después
version: 1.1.0+2
```

- `1.1.0` es el versionName, el que se ve en Ajustes de Android. Si el profe pide que el número mayor no sea 1, usen `2.0.0+2`.
- `2` es el versionCode. Cada entrega nueva lo sube en uno: `+3`, `+4`, etc. Nunca se repite ni baja.

No hay que tocar Gradle para esto: `android/app/build.gradle.kts` ya lee esos valores con `versionCode = flutter.versionCode` y `versionName = flutter.versionName`.

### 1.2 Mostrar la misma versión en el perfil

La pantalla de perfil **no** lee el pubspec. Toma el texto de `APP_VERSION` en `lib/core/config/app_config.dart`, y como `prod.json` no trae esa llave, usa el valor por defecto `1.0.0`. Agrégala a `config/prod.json` con el mismo versionName:

```json
{
  "ENV": "prod",
  "API_BASE_URL": "http://192.168.0.23:8080/api",
  "LOG_HTTP": "false",
  "FIREBASE": "true",
  "APP_VERSION": "1.1.0"
}
```

Agrega también `"APP_VERSION": "x.y.z"` a `config/example.json`, para que la plantilla tenga todas las llaves.

> Regla: cada vez que cambie el versionName del pubspec, cambia también `APP_VERSION` en `prod.json`.
>
> Alternativa sin duplicar el número: agregar el paquete `package_info_plus` y leer la versión del APK con `PackageInfo.fromPlatform()`. Es más limpio, pero agrega una dependencia y un cambio en `perfil_screen.dart`.

### 1.3 Comprobar

```powershell
flutter build apk --release --dart-define-from-file=config/prod.json
```

Con el APK ya instalado (paso 9), Ajustes → Apps → FixFlow debe mostrar **1.1.0**, y la pantalla de perfil debe decir «FixFlow · versión 1.1.0».

---

## Paso 2. Generar la keystore (solo la persona custodia)

### 2.1 Crear una carpeta fuera del proyecto

La keystore **nunca** va dentro del repositorio:

```powershell
New-Item -ItemType Directory -Force "$env:USERPROFILE\keys"
```

### 2.2 Generar la llave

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

### 2.3 Responder las preguntas

`keytool` pide los siguientes datos. Usen los del equipo, no los de una persona:

| Pregunta | Ejemplo |
| --- | --- |
| Introduzca la contraseña del almacén de claves | Una contraseña fuerte de 12 o más caracteres. **Anótala** en el gestor del paso 8 |
| ¿Cuáles son su nombre y su apellido? | `FixFlow` |
| ¿Cuál es el nombre de su unidad de organización? | `Desarrollo Movil` |
| ¿Cuál es el nombre de su organización? | `UTEZ` |
| ¿Cuál es el nombre de su ciudad o localidad? | `Emiliano Zapata` |
| ¿Cuál es el nombre de su estado o provincia? | `Morelos` |
| ¿Cuál es el código de país de dos letras? | `MX` |
| ¿Es correcto? | `si` |
| Contraseña de la clave para `<fixflow>` | Enter para usar la misma del almacén, o una distinta (anótala también) |

Es normal que al final salga una advertencia de que JKS es un formato propietario y que se recomienda migrar a PKCS12. Se puede ignorar.

### 2.4 Comprobar que se creó

```powershell
keytool -list -v -keystore "$env:USERPROFILE\keys\fixflow-upload.jks" -alias fixflow
```

Pide la contraseña y muestra:

- el propietario (`CN=FixFlow, OU=Desarrollo Movil, O=UTEZ...`),
- las fechas de validez,
- las huellas **SHA-1** y **SHA-256**.

Copia las huellas al reporte. FCM no las necesita, pero Firebase las pide si algún día agregan Google Sign-In.

---

## Paso 3. Crear `key.properties` (solo la persona custodia)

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

### Confirmar que Git lo ignora

`android/.gitignore` ya tiene estas líneas:

```gitignore
key.properties
**/*.keystore
**/*.jks
```

Para confirmarlo:

```powershell
git check-ignore -v android/key.properties
git status --short
```

El primer comando debe imprimir la regla de `android/.gitignore` que lo ignora. En `git status`, `key.properties` **no** debe aparecer. Si aparece, detente y no hagas commit.

---

## Paso 4. Conectar la firma en Gradle

Archivo: `android/app/build.gradle.kts`. Este cambio sí se sube al repo, porque no lleva ningún secreto.

### 4.1 Imports al inicio del archivo, antes de `plugins { }`

```kotlin
import java.io.FileInputStream
import java.util.Properties
```

### 4.2 Leer `key.properties`, entre `plugins { }` y `android { }`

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

### 4.3 Agregar `signingConfigs` dentro de `android { }`, antes de `buildTypes`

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

### 4.4 Reemplazar el bloque `buildTypes`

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

### 4.5 Así queda el archivo completo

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

### 4.6 Limpiar antes del primer build firmado

```powershell
flutter clean
flutter pub get
```

---

## Paso 5. Compilar el APK firmado

### 5.1 Preparar la IP del back

Hazlo ya conectado a la red de la demo. Los detalles están en `ambientes-y-compilacion.md`, sección 7:

1. En la laptop que corre el back, ejecuta `ipconfig` y copia la **Dirección IPv4** del adaptador **Wi-Fi**.
2. Pon esa IP en `config/prod.json` (`API_BASE_URL`).
3. Pon la misma IP en `android/app/src/main/res/xml/network_security_config.xml`.
4. Desde la laptop, abre `http://<IP>:8080/api/tipos-incidencia` en el navegador. Debe responder 401 con «Sesión no válida».

### 5.2 Compilar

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

### 5.3 Ponerle nombre de entrega

```powershell
Copy-Item build\app\outputs\flutter-apk\app-release.apk "$env:USERPROFILE\Desktop\FixFlow-1.1.0+2.apk"
```

---

## Paso 6. Compilar el AAB firmado

```powershell
flutter build appbundle --release --dart-define-from-file=config/prod.json
```

- Resultado: `build/app/outputs/bundle/release/app-release.aab`.
- Gradle usa la misma `signingConfig`, así que el AAB queda firmado con la misma llave.
- El AAB **no se instala directo**. En la entrega sirve como evidencia de que la app está lista para la tienda. Para probarlo en un teléfono, ve al paso 9.4.

### Firma manual (solo como referencia para el reporte)

Si no tuvieran la firma en Gradle, también se podría firmar a mano después de compilar:

**APK, con `apksigner`.** Está en `%LOCALAPPDATA%\Android\Sdk\build-tools\<versión>\`:

```powershell
apksigner sign --ks "$env:USERPROFILE\keys\fixflow-upload.jks" --ks-key-alias fixflow --out FixFlow-firmado.apk app-release-unsigned.apk
```

**AAB, con `jarsigner`.** Viene con el JDK:

```powershell
jarsigner -keystore "$env:USERPROFILE\keys\fixflow-upload.jks" app-release.aab fixflow
```

Con la configuración del paso 4 nada de esto hace falta: Flutter ya entrega los dos archivos firmados.

---

## Paso 7. Verificar la firma

### 7.1 APK

```powershell
keytool -printcert -jarfile build\app\outputs\flutter-apk\app-release.apk
```

El propietario debe ser `CN=FixFlow, OU=Desarrollo Movil, O=UTEZ...` y la huella SHA-256 debe coincidir con la del paso 2.4. Si dice `CN=Android Debug`, Gradle no encontró `key.properties`: revisa el paso 3.

Verificación completa con `apksigner`, que muestra los esquemas v1, v2 y v3:

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\build-tools\<versión>\apksigner.bat" verify --verbose --print-certs build\app\outputs\flutter-apk\app-release.apk
```

Debe decir `Verified using v2 scheme (APK Signature Scheme v2): true`.

### 7.2 AAB

```powershell
jarsigner -verify -verbose -certs build\app\outputs\bundle\release\app-release.aab
```

Debe terminar con `jar verified.` y mostrar el mismo propietario.

---

## Paso 8. Guardar las credenciales

### 8.1 Qué se guarda y dónde

| Credencial | ¿Va en Git? | Dónde vive | Respaldo |
| --- | --- | --- | --- |
| `fixflow-upload.jks` (keystore) | **No** | `C:\Users\<custodia>\keys\` | ZIP cifrado en Drive privado y en una USB |
| Contraseña del almacén y de la clave | **No** | Gestor de contraseñas (Bitwarden o similar) | Bóveda compartida con un segundo integrante |
| `android/key.properties` | **No** (ya está en el `.gitignore`) | Solo en la máquina de la persona custodia | No hace falta: se rehace con los datos del gestor |
| `FixFlow-Backend/.env` (BD, JWT, Cloudinary) | **No** (ya está en el `.gitignore`) | Máquina que corre el back | Gestor de contraseñas |
| JSON de la cuenta de servicio de Firebase (`...-firebase-adminsdk-...json`) | **No** | Fuera de los repos. El back lo lee por `FIREBASE_CREDENTIALS` | Gestor de contraseñas o ZIP cifrado |
| `android/app/google-services.json` | Sí | Repo | No es secreto: es configuración pública del cliente de Firebase |
| `config/*.json` | Sí | Repo | No deben llevar secretos: quedan grabados dentro del APK |
| `.env.example` | Sí | Repo del back | Es una plantilla sin valores reales |

### 8.2 Hacer el respaldo cifrado de la keystore

Con 7-Zip:

1. Clic derecho en `fixflow-upload.jks` → 7-Zip → Añadir al archivo.
2. Formato `7z`, método de cifrado **AES-256**, una contraseña y la casilla **Cifrar nombres de archivo**.
3. Sube el `.7z` a una carpeta privada de Drive y guarda una copia en una USB.
4. Guarda la contraseña del `.7z` en el gestor, en la misma entrada de la keystore.

### 8.3 Entrada en el gestor de contraseñas

Una entrada llamada «FixFlow — keystore Android» con estos campos:

- Contraseña del almacén
- Contraseña de la clave
- Alias: `fixflow`
- Huellas SHA-1 y SHA-256 (paso 2.4)
- Fecha de creación y quién es la persona custodia
- Dónde están los respaldos y la contraseña del `.7z`

### 8.4 Reglas

- No mandar la keystore ni las contraseñas por WhatsApp, correo o Discord.
- No subirlas a Git, ni siquiera a una rama temporal: aunque se borre después, queda en el historial.
- Si una contraseña se filtra, generar otra llave (paso 2) y avisar al equipo que hay que reinstalar la app.

---

## Paso 9. Instalar el release

### 9.1 Antes de instalar: desinstalar la versión anterior

Los teléfonos que tienen FixFlow firmado con la llave de debug **no aceptan** la versión nueva encima, porque la firma es distinta. Android responde «La app no está instalada» o, con `adb`, `INSTALL_FAILED_UPDATE_INCOMPATIBLE`. Esto solo pasa una vez, con este cambio de llave.

- **En el teléfono:** Ajustes → Apps → FixFlow → Desinstalar.
- **Con `adb`:**

  ```powershell
  adb uninstall utez.edu.mx.fix_flow
  ```

### 9.2 Opción A: con cable (`adb`)

1. En el teléfono, activa las Opciones de desarrollador (Ajustes → Acerca del teléfono → toca 7 veces Número de compilación) y la **Depuración USB**.
2. Conéctalo y acepta el aviso «¿Permitir depuración USB?».
3. Comprueba que aparece:

   ```powershell
   adb devices
   ```

4. Instala:

   ```powershell
   adb install -r build\app\outputs\flutter-apk\app-release.apk
   ```

   Si hay varios dispositivos conectados: `adb -s <id> install -r ...`. `-r` reemplaza la app si ya estaba instalada con la misma firma.

También sirve `flutter install`, que instala el último APK release que se compiló.

### 9.3 Opción B: sin cable (compartir el archivo)

1. Sube `FixFlow-1.1.0+2.apk` a una carpeta de Drive compartida con el equipo.
2. En el teléfono, descárgalo y ábrelo.
3. Android pide permiso para **instalar apps desconocidas** desde Drive o el navegador. Actívalo para esa app.
4. Si aparece Google Play Protect, elige «Instalar de todas formas». La app no viene de la tienda, por eso avisa.

### 9.4 Opción C: instalar desde el AAB con `bundletool` (para demostrar el AAB)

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

### 9.5 Comprobar la instalación

1. Ajustes → Apps → FixFlow muestra la versión **1.1.0**.
2. Abre la app. No debe aparecer la cinta naranja `MOCK` ni `DEV`: si aparece, se compiló sin `prod.json`.
3. Inicia sesión con un usuario de prueba. Si conecta, la IP y `network_security_config.xml` están bien.
4. Perfil → «FixFlow · versión 1.1.0».
5. Crea un reporte con foto y GPS para confirmar los permisos de cámara y ubicación en release.

### 9.6 Problemas comunes

| Pasa esto | Causa | Solución |
| --- | --- | --- |
| «La app no está instalada» / `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | Hay una versión firmada con otra llave | Desinstala (9.1) e instala otra vez |
| `INSTALL_FAILED_VERSION_DOWNGRADE` | El versionCode nuevo es menor que el instalado | Sube el número después del `+` en el pubspec y recompila |
| El APK sale firmado con `CN=Android Debug` | Gradle no encontró `android/key.properties` | Revisa que el archivo esté en `android/`, no en `android/app/` |
| `Keystore file ... not found` | La ruta de `storeFile` está mal o usa `\` | Usa la ruta absoluta con `/` |
| `Keystore was tampered with, or password was incorrect` | Contraseña equivocada | Cópiala del gestor y revisa que no haya espacios al final |
| La app no conecta al back | IP equivocada, falta en el XML o el firewall bloquea el 8080 | `ambientes-y-compilacion.md`, secciones 6 y 7 |
| Play Protect bloquea la instalación | La app no viene de la tienda | «Más detalles» → «Instalar de todas formas» |

---

## Paso 10. Actualizar la documentación

En `docs/architecture/ambientes-y-compilacion.md`, sección 4, reemplaza:

> El release se firma con la clave de debug: sirve para la demo, no para publicar en una tienda.

por:

> El release se firma con la llave del equipo si existe `android/key.properties`; si no, con la de debug. Pasos en [release-firmado.md](release-firmado.md).

### Qué se sube al repo y qué no

| Se sube (por PR a `develop`) | No se sube nunca |
| --- | --- |
| `pubspec.yaml` (versión) | `android/key.properties` |
| `config/prod.json` y `config/example.json` (`APP_VERSION`) | `*.jks`, `*.keystore` |
| `android/app/build.gradle.kts` (firma) | Los APK y AAB (`build/` ya está ignorado) |
| `docs/architecture/release-firmado.md` y `ambientes-y-compilacion.md` | Contraseñas, `.env`, JSON de la cuenta de servicio |

Antes del commit, revisa con `git status` que no aparezca ningún archivo de la columna derecha.

---

## Lista de verificación final

- [ ] `pubspec.yaml` tiene una versión distinta de `1.0.0+1`, con versionCode mayor al anterior
- [ ] `config/prod.json` tiene `APP_VERSION` igual al versionName
- [ ] La keystore existe fuera del repo y `keytool -list` la abre
- [ ] `android/key.properties` existe y Git lo ignora
- [ ] `build.gradle.kts` firma el release con `signingConfigs.release`
- [ ] El APK y el AAB compilan con `prod.json`
- [ ] `keytool -printcert` y `jarsigner -verify` muestran `CN=FixFlow`, no `Android Debug`
- [ ] La keystore está respaldada cifrada en dos lugares y las contraseñas están en el gestor
- [ ] Se desinstaló la versión de debug y se instaló la nueva en al menos un teléfono
- [ ] Ajustes y Perfil muestran la versión nueva, sin cinta `MOCK` ni `DEV`, y el login conecta al back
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
