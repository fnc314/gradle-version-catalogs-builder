plugins {
  id("dev.fnc314.gradle.plugins.version-catalogs-builder.settings") version "4.0.0"
}

versionCatalogsBuilder {
  catalog("libs")
}

rootProject.name = "service-worker"
