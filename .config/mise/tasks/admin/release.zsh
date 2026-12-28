#!/usr/bin/env zsh
#MISE description="Bump version across project metadata, sample builds, and documentation, create git tag (version/X.Y.Z), and push by default"
#MISE alias="release"
#USAGE arg "[version]" help="Semantic version (e.g. 4.0.0) or bump level (patch, minor, major)"
#USAGE flag "--patch" help="Bump patch version (X.Y.(Z+1))"
#USAGE flag "--minor" help="Bump minor version (X.(Y+1).0)"
#USAGE flag "--major" help="Bump major version ((X+1).0.0)"
#USAGE flag "-n --no-push" help="Skip push, creating commit and tag locally only"
#USAGE flag "--suppress-auto-push" help="Alias to skip push, creating commit and tag locally only"
#USAGE flag "--commit-only" help="Alias to skip push, creating commit and tag locally only"

set -euo pipefail

BRANCH="$(git rev-parse --abbrev-ref HEAD)"
if [[ "$BRANCH" != "main" ]]; then
  echo "❌ Error: releases must be cut from 'main' (current: $BRANCH)" >&2
  exit 1
fi

TOML_FILE="gradle/libs.versions.toml"
PROPERTIES_FILE="gradle.properties"
BUILD_LOGIC_PROPERTIES="build-logic/gradle.properties"
MISE_FILE="mise.toml"
README_FILE="README.md"
DOKKA_FILE="dokka.md"
DOCS_INDEX="docs/index.html"
DOCUMENTATION_FILES=("$README_FILE" "$DOKKA_FILE")
SAMPLE_SETTINGS_FILES=(
  "samples/basic-multi-catalog/settings.gradle.kts"
  "samples/custom-root-monorepo/packages/service-api/settings.gradle.kts"
  "samples/custom-root-monorepo/packages/service-worker/settings.gradle.kts"
  "samples/multi-project-shared-catalog/settings.gradle.kts"
)

VERSION=""
BUMP_KIND=""
NO_PUSH=false

set_bump_kind() {
  local kind="$1"
  if [[ -n "$VERSION" || ( -n "$BUMP_KIND" && "$BUMP_KIND" != "$kind" ) ]]; then
    print -r -- "❌ Error: Conflicting version/bump arguments provided." >&2
    exit 1
  fi
  BUMP_KIND="$kind"
}

for arg in "$@"; do
  case "$arg" in
    -n|--no-push|--suppress-auto-push|--commit-only)
      NO_PUSH=true
      ;;
    -p|--push)
      # Retained for backwards compatibility; push is now the default
      ;;
    --patch)
      set_bump_kind "patch"
      ;;
    --minor)
      set_bump_kind "minor"
      ;;
    --major)
      set_bump_kind "major"
      ;;
    -*)
      ;;
    *)
      case "${arg:l}" in
        patch|minor|major)
          set_bump_kind "${arg:l}"
          ;;
        *)
          if [[ -n "$BUMP_KIND" || ( -n "$VERSION" && "$VERSION" != "$arg" ) ]]; then
            print -r -- "❌ Error: Conflicting version/bump arguments provided." >&2
            exit 1
          fi
          VERSION="$arg"
          ;;
      esac
      ;;
  esac
done

CURRENT_TOML_VERSION=$(sed -n -E 's/^[[:space:]]*project[[:space:]]*=[[:space:]]*"([^"]+)"/\1/p' "$TOML_FILE" | head -n1)
LATEST_GIT_TAG=$(git tag -l "version/*" | tr -s '[:space:]' '\n' | sort -V | tail -n1 | sed 's|^version/||')

BASE_VERSION="${CURRENT_TOML_VERSION:-$LATEST_GIT_TAG}"
NEXT_PATCH=""
NEXT_MINOR=""
NEXT_MAJOR=""
if [[ "$BASE_VERSION" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)$ ]]; then
  BASE_MAJOR="${match[1]}"
  BASE_MINOR="${match[2]}"
  BASE_PATCH="${match[3]}"
  NEXT_PATCH="${BASE_MAJOR}.${BASE_MINOR}.$((BASE_PATCH + 1))"
  NEXT_MINOR="${BASE_MAJOR}.$((BASE_MINOR + 1)).0"
  NEXT_MAJOR="$((BASE_MAJOR + 1)).0.0"
fi

if [[ -n "$BUMP_KIND" ]]; then
  if [[ -z "$NEXT_PATCH" ]]; then
    print -r -- "❌ Error: Cannot compute '$BUMP_KIND' bump because base version '${BASE_VERSION:-None}' is not a valid X.Y.Z version." >&2
    exit 1
  fi
  case "$BUMP_KIND" in
    patch) VERSION="$NEXT_PATCH" ;;
    minor) VERSION="$NEXT_MINOR" ;;
    major) VERSION="$NEXT_MAJOR" ;;
  esac
elif [[ -z "$VERSION" ]]; then
  print -r -- "Current libs.versions.toml version: ${CURRENT_TOML_VERSION:-None}"
  print -r -- "Current highest git tag: ${LATEST_GIT_TAG:-None}"
  if [[ -n "$NEXT_PATCH" ]]; then
    print -r -- "Select release version:"
    print -r -- "  1) patch  ($NEXT_PATCH)"
    print -r -- "  2) minor  ($NEXT_MINOR)"
    print -r -- "  3) major  ($NEXT_MAJOR)"
    print -r -- "  4) custom (enter X.Y.Z)"
    read -r "CHOICE?Choice [1-4, patch/minor/major, or X.Y.Z]: "
    case "${CHOICE:l}" in
      1|patch) VERSION="$NEXT_PATCH" ;;
      2|minor) VERSION="$NEXT_MINOR" ;;
      3|major) VERSION="$NEXT_MAJOR" ;;
      4|custom) read -r "VERSION?Enter new version to release (e.g. $NEXT_PATCH): " ;;
      *) VERSION="$CHOICE" ;;
    esac
  else
    read -r "VERSION?Enter new version to release (e.g. 4.0.0): "
  fi
fi

VERSION="${VERSION#version/}"
VERSION="${VERSION#v}"

if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "❌ Error: Version '$VERSION' does not follow semantic versioning (X.Y.Z, e.g. 3.0.0)." >&2
  exit 1
fi

TAG_NAME="version/$VERSION"

TAG_EXISTS=false
if git rev-parse "$TAG_NAME" >/dev/null 2>&1; then
  TAG_EXISTS=true
  # Check if remote already has this tag
  REMOTE_TAG=$(git ls-remote --tags origin "refs/tags/$TAG_NAME" 2>/dev/null || true)
  if [[ -n "$REMOTE_TAG" ]]; then
    echo "❌ Error: Git tag '$TAG_NAME' already exists on remote origin." >&2
    exit 1
  fi
fi

# Ensure working tree is clean outside of version descriptor files
UNCOMMITTED=$(git status --porcelain | grep -v "$TOML_FILE" | grep -v "$PROPERTIES_FILE" | grep -v "$BUILD_LOGIC_PROPERTIES" | grep -v "$MISE_FILE" | grep -v "$README_FILE" | grep -v "$DOKKA_FILE" | grep -v "$DOCS_INDEX" | grep -v "samples/basic-multi-catalog/settings.gradle.kts" | grep -v "samples/custom-root-monorepo/packages/service-api/settings.gradle.kts" | grep -v "samples/custom-root-monorepo/packages/service-worker/settings.gradle.kts" | grep -v "samples/multi-project-shared-catalog/settings.gradle.kts" || true)
if [[ -n "$UNCOMMITTED" ]]; then
  echo "⚠️ Warning: Working tree has uncommitted changes outside of version metadata files:" >&2
  git status -s >&2
  echo "Please commit or stash your changes before tagging a release." >&2
  exit 1
fi

echo "📝 Updating version to $VERSION across project metadata files..."

# Update gradle/libs.versions.toml
if [[ -f "$TOML_FILE" ]]; then
  sed -i '' -E "s/^[[:space:]]*project[[:space:]]*=[[:space:]]*\"[^\"]+\"/  project = \"$VERSION\"/" "$TOML_FILE"
fi

# Update gradle.properties
if [[ -f "$PROPERTIES_FILE" ]]; then
  sed -i '' -E "s/^[[:space:]]*version[[:space:]]*=[[:space:]]*.*/version = $VERSION/" "$PROPERTIES_FILE"
fi

# Update build-logic/gradle.properties
if [[ -f "$BUILD_LOGIC_PROPERTIES" ]]; then
  sed -i '' -E "s/^[[:space:]]*version[[:space:]]*=[[:space:]]*.*/version = $VERSION/" "$BUILD_LOGIC_PROPERTIES"
fi

# Update mise.toml
if [[ -f "$MISE_FILE" ]]; then
  sed -i '' -E "s/^[[:space:]]*PROJECT_VERSION[[:space:]]*=[[:space:]]*\"[^\"]+\"/  PROJECT_VERSION = \"$VERSION\"/" "$MISE_FILE"
fi

# Update sample plugin versions
for SAMPLE_SETTINGS_FILE in "${SAMPLE_SETTINGS_FILES[@]}"; do
  sed -i '' -E "s/(version \"[0-9]+\.[0-9]+\.[0-9]+\")$/version \"$VERSION\"/" "$SAMPLE_SETTINGS_FILE"
done

# Update documentation version badge and plugin examples
sed -i '' -E "s/(badge\/version-)[0-9]+\.[0-9]+\.[0-9]+(-blue\.svg)/\1$VERSION\2/" "$README_FILE"
for DOCUMENTATION_FILE in "${DOCUMENTATION_FILES[@]}"; do
  sed -i '' -E 's/(version ")[0-9]+\.[0-9]+\.[0-9]+("$)/\1'"$VERSION"'\2/' "$DOCUMENTATION_FILE"
  sed -i '' -E 's/(version = ")[0-9]+\.[0-9]+\.[0-9]+(")/\1'"$VERSION"'\2/' "$DOCUMENTATION_FILE"
done

# Generate the GitHub Pages landing page from the README
mise run generate:docs
python3 scripts/generate_changelog.py --next-version "$VERSION" --html-target "$DOCS_INDEX"

git add "$TOML_FILE" "$PROPERTIES_FILE" "$BUILD_LOGIC_PROPERTIES" "$MISE_FILE" "$README_FILE" "$DOKKA_FILE" "$DOCS_INDEX" "CHANGELOG.md" "${SAMPLE_SETTINGS_FILES[@]}"
if ! git diff --cached --quiet; then
  git commit -m "chore(release): bump version to $VERSION" --trailer "Co-authored-by: Junie <junie@jetbrains.com>"
  echo "✓ Committed version $VERSION bump across project files."
else
  echo "✓ Version $VERSION is already synchronized across project files."
fi

if [[ "$TAG_EXISTS" == true ]]; then
  if [[ "$NO_PUSH" == true ]]; then
    echo "ℹ️  Git tag '$TAG_NAME' already exists locally and version metadata is synchronized."
    echo "Run without --no-push to push the branch and tag to remote origin:"
    echo "   mise run release $VERSION"
    exit 0
  fi

  echo "ℹ️  Git tag '$TAG_NAME' exists locally but not on remote origin."
  echo "Treating this invocation as the push path for '$TAG_NAME'..."
  echo "Pushing '$BRANCH' and '$TAG_NAME' to origin..."
  git push origin "$BRANCH"
  git push origin "$TAG_NAME"
  echo "✓ Pushed commit and tag to remote origin."
  exit 0
fi

echo "🚀 Creating git tag '$TAG_NAME' on branch '$BRANCH'..."
git tag -a "$TAG_NAME" -m "Release version $VERSION"
echo "✓ Created annotated tag: $TAG_NAME"

if [[ "$NO_PUSH" == true ]]; then
  echo ""
  echo "Tag created locally (--no-push/--commit-only specified). When ready to publish:"
  echo "   mise run release $VERSION"
  echo "   (or: git push origin $BRANCH && git push origin $TAG_NAME)"
else
  echo "Pushing '$BRANCH' and '$TAG_NAME' to origin..."
  git push origin "$BRANCH"
  git push origin "$TAG_NAME"
  echo "✓ Pushed commit and tag to remote origin."
fi
