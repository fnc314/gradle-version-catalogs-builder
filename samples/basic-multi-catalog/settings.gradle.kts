plugins {
  id("dev.fnc314.gradle.plugins.version-catalogs-builder.settings") version "4.0.0"
}

versionCatalogsBuilder {
  // Standard catalog mapping to gradle/libs.versions.toml
  catalog("libs")
  // Custom catalog mapping to an explicit file path
  catalog("tools", "gradle/tools.versions.toml")
}

rootProject.name = "sample-basic-multi-catalog"

include(":app")
include(":core")
