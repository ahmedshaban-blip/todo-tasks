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
}
subprojects {
    project.evaluationDependsOn(":app")
}

// AGP 9.3.1's release lint crashes on some third-party plugin sources: it throws
// NoSuchMethodError inside its own JavaDocParser while analysing
// :file_selector_android, which fails lintVitalAnalyzeRelease and takes the whole
// release build down with it. Our own code keeps its lint (the :app module is not
// touched here); only the plugin modules we do not own skip the release lint.
subprojects {
    if (name != "app") {
        tasks.configureEach {
            if (name.startsWith("lintVital")) {
                enabled = false
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
