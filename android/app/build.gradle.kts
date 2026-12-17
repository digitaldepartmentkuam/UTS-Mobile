import com.android.build.api.variant.AndroidComponentsExtension
import org.gradle.api.DefaultTask
import org.gradle.api.attributes.Attribute
import org.gradle.api.file.ConfigurableFileCollection
import org.gradle.api.file.DirectoryProperty
import org.gradle.api.tasks.InputFiles
import org.gradle.api.tasks.OutputDirectory
import org.gradle.api.tasks.PathSensitive
import org.gradle.api.tasks.PathSensitivity
import org.gradle.api.tasks.TaskAction
import java.util.Properties
import java.util.zip.ZipFile

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing configuration.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()

if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use {
        keystoreProperties.load(it)
    }
}

// Firebase configuration.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

android {
    namespace = "kz.kuam.uts.mobile"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "kz.kuam.uts.mobile"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties.getProperty("keyAlias")
            keyPassword = keystoreProperties.getProperty("keyPassword")
            storePassword = keystoreProperties.getProperty("storePassword")
            storeFile = keystoreProperties.getProperty("storeFile")?.let { rootProject.file(it) }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
        }
    }

    packaging {
        jniLibs {
            // The engine jar and this extract task can both provide libflutter.so.
            pickFirsts += "**/libflutter.so"
        }
    }
}

// AGP 9 does not unpack lib/<abi>/libflutter.so from the Flutter engine jars.
// Without this, an x86_64 emulator installs an APK whose lib/x86_64 folder has
// plugin libraries but not libflutter.so, and the process dies in FlutterLoader.
abstract class ExtractFlutterEngineJniTask : DefaultTask() {
    @get:InputFiles
    @get:PathSensitive(PathSensitivity.NONE)
    abstract val engineJars: ConfigurableFileCollection

    @get:OutputDirectory
    abstract val destinationDir: DirectoryProperty

    @TaskAction
    fun extract() {
        val dest = destinationDir.get().asFile
        dest.deleteRecursively()
        dest.mkdirs()
        engineJars.files.filter { it.isFile && it.extension == "jar" }.forEach { jar ->
                ZipFile(jar).use { zip ->
                    zip.entries().asSequence().filter { entry ->
                        !entry.isDirectory && entry.name.startsWith("lib/") && entry.name.endsWith("/libflutter.so")
                    }.forEach { entry ->
                        val target = dest.resolve(entry.name.removePrefix("lib/"))
                        target.parentFile.mkdirs()

                        zip.getInputStream(entry).use { input ->
                            target.outputStream().use { output ->
                                input.copyTo(output)
                            }
                        }
                    }
                }
            }
    }
}

extensions.getByType(AndroidComponentsExtension::class.java).onVariants { variant ->
    val capitalized = variant.name.replaceFirstChar { it.uppercase() }
    val artifactType = Attribute.of("artifactType", String::class.java)
    val extract = tasks.register(
        "extractFlutterEngineJni$capitalized",
        ExtractFlutterEngineJniTask::class.java,
    ) {
        engineJars.from(
            configurations.named("${variant.name}RuntimeClasspath").map { configuration ->
                configuration.incoming.artifactView {
                    attributes.attribute(artifactType, "jar")
                }.files
            },
        )
    }
    variant.sources.jniLibs?.addGeneratedSourceDirectory(
        extract,
        ExtractFlutterEngineJniTask::destinationDir,
    )
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
