plugins {
  id("dev.fnc314.gradle.plugins.version-catalogs-builder.settings") version "4.1.0"
}

versionCatalogsBuilder {
  catalog("libs")
}

rootProject.name = "service-worker"
