# Changelog

All notable changes across tagged `version/X.Y.Z` releases are listed below from newest to oldest. Each release lists up to 20 commit messages, with omitted historical commits summarized on the 21st bullet.

## version/4.1.0 (2026-12-28)

- docs: add tasks and changelog markers to README
- chore: target Java 26, fix functional test isolation, and standardize changelog/site

## version/4.0.2 (2026-12-27)

- chore(gradle): upgrade Gradle wrapper to 9.9.4

## version/4.0.1 (2026-12-27)

- chore(deps): update kotlin, dokka, and dependency-analysis plugin
- docs: update Pages CNAME to gradle-version-catalogs-builder.fnc314.dev

## version/4.0.0 (2026-12-26)

- refactor!: unify namespace to dev.fnc314.gradle.plugins and gradle-version-catalogs-builder

## version/3.2.0 (2026-12-18)

- chore(release): bump version to 3.2.0

## version/3.1.3 (2026-12-01)

- fix(build): target JVM 17 for Gradle Plugin Portal compatibility

## version/3.1.2 (2026-11-27)

- docs: align Dokka and project styling for 3.1.2

## version/3.1.1 (2026-11-27)

- Prepare 3.1.1 and add multi-project sample

## version/3.1.0 (2026-11-26)

- docs: synchronize README, dokka, and sample docs with catalog(from) and properties support
- refactor(plugin): defer intention file resolution and format report with projectRoot and resolved
- feat(plugin): encapsulate catalog intentions with name derivation and properties support
- feat(plugin): back catalogs by MapProperty and report overwrites with Problems API
- fix(plugin): fail fast on misaligned libs catalog conflict

## version/3.0.0 (2026-11-26)

- chore(mise): support two-phase release push path after --no-push
- feat!: refocus plugin to version catalogs only and modernize dsl
- docs: reference and link adoption in ai-job-tracker

## version/2.1.0 (2026-11-25)

- 2.1.0

## version/2.0.3 (2026-11-25)

- 2.0.3
- fix(resolveRoot): support VERSION_CATALOGS_BUILDER_ROOT and preserve traversed current directory

## version/2.0.2 (2026-11-25)

- 2.0.2
- docs: enrich Dokka module index with complete usage examples from README

## version/2.0.1 (2026-11-25)

- 2.0.1
- docs: add full KDoc and enforce explicitApi with updated Dokka documentation

## version/2.0.0 (2026-11-25)

- 2.0.0
- feat: rename to version-catalogs-builder-gradle-settings-plugin
- docs: document long-form catalog syntax and regenerate Dokka docs

## version/1.0.0 (2026-11-25)

- 1.0.0
- feat: align naming to version-catalog-builder-gradle-settings-plugin
- docs: add material design homepage and CNAME for custom domain
- feat: initial commit for settings-subsystem-gradle-settings-plugin
