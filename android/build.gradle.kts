allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

subprojects {
    tasks.withType<JavaCompile>().configureEach {
        sourceCompatibility = if (project.name.contains("on_audio_query")) "1.8" else "17"
        targetCompatibility = if (project.name.contains("on_audio_query")) "1.8" else "17"
    }
    tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
        kotlinOptions {
            // Webview uses Java 11 internally, so sync Kotlin to 11 for that subproject
            jvmTarget = when {
                project.name.contains("on_audio_query") -> "1.8"
                project.name.contains("webview") || project.name.contains("shared_preferences") -> "11"
                else -> "17"
            }
        }
    }

    if (project.name == "on_audio_query_android") {
        fixOnAudioQueryNamespace()
    }
}

fun Project.fixOnAudioQueryNamespace() {
    project.plugins.withId("com.android.library") {
        val android = project.extensions.findByName("android")
        if (android != null) {
            try {
                val setNamespaceMethod = android.javaClass.getMethod("setNamespace", String::class.java)
                setNamespaceMethod.invoke(android, "com.lucasjosino.on_audio_query")
            } catch (e: Exception) {
                // ignore
            }
        }
    }
}
