package dev.fnc314.gradle.plugins.versioncatalogsbuilder.settings

import kotlin.test.Test
import kotlin.test.assertEquals

class VersionCatalogsBuilderGradleSettingsPluginTest {
  @Test
  fun testPluginId() {
    val id = "dev.fnc314.gradle.plugins.version-catalogs-builder.settings"
    assertEquals("dev.fnc314.gradle.plugins.version-catalogs-builder.settings", id)
  }
}
