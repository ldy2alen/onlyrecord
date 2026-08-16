allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)

    // 统一插件子项目的 compileSdk 为 36：file_picker 8.x 写死 34，
    // 而 flutter_plugin_android_lifecycle 2.0.35 要求编译目标 >= 36，
    // 否则 assembleRelease 在 checkAarMetadata 阶段失败。
    afterEvaluate {
        (extensions.findByName("android") as? com.android.build.api.dsl.CommonExtension)
            ?.compileSdk = 36
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
