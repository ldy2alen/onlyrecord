plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

import java.io.FileInputStream
import java.util.Properties

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.example.onlyrecord"
    // file_picker 插件要求 compileSdk >= 36（Flutter 默认值 34 不够）
    compileSdk = 36
    // ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.onlyrecord"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            // 说明：
            // - android/app/release-key.jks 实为 PKCS12 格式（JDK 21 keytool 默认），私钥由
            //   storePassword 保护，keyPassword 与 storePassword 相同。若 keystore 曾以真正
            //   JKS 格式重新生成且私钥密码不同，需同步更新 key.properties 中的 keyPassword。
            // - storeFile 相对 android/app/ 解析（当前脚本所在目录），而 key.properties 位于
            //   android/ 下；因此 key.properties 中的 storeFile 写作 release-key.jks（相对
            //   android/app/ 解析）。若写作 app/release-key.jks 会解析到 android/app/app/ 而失败。
            create("release") {
                keyAlias = requireNotNull(keystoreProperties.getProperty("keyAlias")) { "key.properties 缺少 keyAlias" }
                keyPassword = requireNotNull(keystoreProperties.getProperty("keyPassword")) { "key.properties 缺少 keyPassword" }
                storeFile = file(requireNotNull(keystoreProperties.getProperty("storeFile")) { "key.properties 缺少 storeFile" })
                storePassword = requireNotNull(keystoreProperties.getProperty("storePassword")) { "key.properties 缺少 storePassword" }
            }
        }
    }

    buildTypes {
        release {
            // 有正式 keystore 则用正式签名，否则回退 debug 签名（便于无密钥时开发构建）
            if (keystorePropertiesFile.exists()) {
                signingConfig = signingConfigs.getByName("release")
            } else {
                logger.warn("⚠️ 未找到 android/key.properties：release 构建将使用 debug 签名。" +
                    "debug 签名 APK 安装后无法被正式签名版本覆盖升级。请在 android/key.properties 配置正式 keystore。")
                signingConfig = signingConfigs.getByName("debug")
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
