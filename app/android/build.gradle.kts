import com.android.build.api.dsl.CommonExtension
import com.android.build.api.variant.AndroidComponentsExtension

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

subprojects {
    // SDK 37 is published as 37.0. Apply the minor version to Flutter plugins
    // too (flutter_secure_storage declares compileSdk = 37 independently).
    // Finalize after each module's DSL, before AGP resolves its SDK target.
    listOf("com.android.application", "com.android.library").forEach { pluginId ->
        plugins.withId(pluginId) {
            val components = extensions.getByType(AndroidComponentsExtension::class.java)
            components.finalizeDsl { dsl ->
                val android = dsl as CommonExtension<*, *, *, *, *, *>
                if (android.compileSdk == 37 && android.compileSdkMinor == null) {
                    android.compileSdkMinor = 0
                }
            }
        }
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
}
subprojects {
    project.evaluationDependsOn(":app")
}
