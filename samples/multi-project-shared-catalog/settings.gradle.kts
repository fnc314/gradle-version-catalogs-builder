plugins {
  id("dev.fnc314.gradle.plugins.version-catalogs-builder.settings") version "4.0.2"
}

versionCatalogsBuilder {
  catalog("libs")
}

dependencyResolutionManagement {
  repositories {
    mavenCentral()
  }
}

rootProject.name = "sample-multi-project-shared-catalog"

include(":app", ":core")
