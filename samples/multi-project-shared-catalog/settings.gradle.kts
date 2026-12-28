plugins {
  id("dev.fnc314.gradle.plugins.version-catalogs-builder.settings") version "4.1.0"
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
