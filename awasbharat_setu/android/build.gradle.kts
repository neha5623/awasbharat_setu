// Top-level build file where you can add configuration options common to all sub-projects/modules.

// The `android` and `flutter` configuration must live in the `app` module; the
// root project only declares plugin versions and repositories.  Keeping those
// blocks here was causing Gradle to reference `flutter.*` before the
// Flutter Gradle plugin was applied, which in turn triggered the "Flutter SDK
// not found" error under the root project.

// The Flutter Gradle plugin itself places the Android Gradle plugin and
// Kotlin plugin on the classpath with the appropriate versions.  Declaring a
// `plugins {}` block here caused version conflicts when those plugins were
// already present.  Removing it avoids "plugin already on the classpath"
// errors.  Subprojects (like `:app`) still apply the plugins without version
// numbers.

buildscript {
    repositories {
        google()
        mavenCentral()
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// keep the custom build directory layout that was already present in the
// generated `assets/android/build.gradle.kts` (moved to this file above)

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

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
