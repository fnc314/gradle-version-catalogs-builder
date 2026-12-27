@file:Suppress("UnstableApiUsage")
package dev.fnc314.gradle.plugins.versioncatalogsbuilder.buildlogic.projectplugins

import org.gradle.plugin.compatibility.compatibility

plugins {
  // Apply the Java Gradle plugin development plugin to add support for developing Gradle plugins
  id("com.gradle.plugin-publish")
  `java-gradle-plugin`
  `maven-publish`

  // Apply the `signing` plugin and configure appropriately
  // https://docs.gradle.org/current/userguide/signing_plugin.html
  signing
}

signing {
  val signingKey = providers.environmentVariable("SIGNING_KEY")
    .orElse(providers.gradleProperty("signingKey"))
  val signingPassword = providers.environmentVariable("SIGNING_PASSWORD")
    .orElse(providers.gradleProperty("signingPassword"))

  if (signingKey.isPresent) {
    useInMemoryPgpKeys(signingKey.get(), signingPassword.orNull)
  }

  isRequired = signingKey.isPresent
}

gradlePlugin {
  website = "https://${project.name}.fnc314.dev"
  vcsUrl = "https://github.com/fnc314/${project.name}"
  isAutomatedPublishing = true
  // Define the plugin
  plugins.create("versionCatalogsBuilderGradleSettingsPlugin") {
    id = "dev.fnc314.gradle.plugins.version-catalogs-builder.settings"
    implementationClass = "dev.fnc314.gradle.plugins.versioncatalogsbuilder.settings.VersionCatalogsBuilderGradleSettingsPlugin"
    tags = listOf("gradle.settings", "settings.plugin", "version-catalogs-builder", "catalogs")
    description = "Settings convention plugin orchestrating workspace root discovery, catalog loading, and tool build inclusion"
    displayName = "gradle-version-catalogs-builder"
    compatibility {
      features {
        configurationCache = true
        isolatedProjects = true
      }
    }
  }
}

publishing {
  repositories {
    maven {
      name = "GitHubPackages"
      url = uri("https://maven.pkg.github.com/fnc314/${project.name}")
      credentials {
        val actor = providers.environmentVariable("GITHUB_ACTOR")
          .orElse(providers.environmentVariable("USER"))
          .orElse("fnc314")
        val token = providers.environmentVariable("GITHUB_TOKEN").orElse("")

        username = actor.get()
        password = token.get()
      }
    }
  }
}
