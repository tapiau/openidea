#!/usr/bin/env bash
# Builds the Termux package and the Android app from HEAD and publishes them as the
# fork's (origin's) release dex-<commit date>-<commit>, marked latest. A build of the same
# commit, here or by .github/workflows/android-dex.yml, replaces that release's files.
# Needs Docker and an authenticated gh. --publish-only publishes what target/ holds.
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
IMAGE=openidea-android-build
cd "$ROOT"

if [[ "${1:-}" != "--publish-only" ]]; then
  [[ -z "$(git status --porcelain)" ]] || { echo "Commit your changes first." >&2; exit 1; }
  [[ -n "$(git branch -r --contains HEAD)" ]] || { echo "Push HEAD first: the release points at it." >&2; exit 1; }
  gh auth status >/dev/null

  docker build -q -t "$IMAGE" -f mobile/scripts/android-build.Dockerfile mobile/scripts >/dev/null
  # The debug signing key lives in ~/.android, so every build installs over the last one.
  mkdir -p "$HOME/.android"
  in_image() {
    docker run --rm -u "$(id -u):$(id -g)" \
      -e HOME=/tmp/h -e ANDROID_USER_HOME=/tmp/h/.android -e RUSTUP_HOME=/rustup -e CARGO_HOME=/cargo -e PATH=/cargo/bin:/usr/local/bin:/usr/bin:/bin \
      -e CARGO_TARGET_DIR=/src/target/android-apk -e GRADLE_USER_HOME=/gradle -e CI=true -e npm_config_store_dir=/store \
      -v "${RUSTUP_HOME:-$HOME/.rustup}:/rustup" -v "${CARGO_HOME:-$HOME/.cargo}:/cargo" \
      -v openidea-gradle:/gradle -v openidea-pnpm-store:/store -v "$HOME/.android:/tmp/h/.android" \
      -v "$ROOT:/src" -w /src --entrypoint sh "$IMAGE" -c "mkdir -p /tmp/h && $1"
  }
  in_image 'pnpm install --frozen-lockfile && pnpm build'
  mobile/scripts/termux-server.sh --skip-web
  in_image 'cd mobile && pnpm exec tauri android build --debug --apk --target aarch64'
  git checkout -q mobile/gen/schemas
  cp mobile/gen/android/app/build/outputs/apk/universal/debug/app-universal-debug.apk target/openidea-mobile-arm64.apk
fi

SHA=$(git rev-parse HEAD)
DATE=$(git log -1 --format=%cd --date=format:%Y%m%d)
TAG="dex-$DATE-${SHA::7}"
FILES=(target/openidea-termux.tar.gz target/openidea-mobile-arm64.apk)
if gh release view "$TAG" >/dev/null 2>&1; then
  gh release upload "$TAG" "${FILES[@]}" --clobber
else
  gh release create "$TAG" --latest --target "$SHA" \
    --title "DeX build $DATE (${SHA::7})" \
    --notes "Android / Samsung DeX test build of $(git log -1 --format=%s). How to install and update: https://github.com/${GITHUB_REPOSITORY:-$(git remote get-url origin | sed -E 's#^(git@github.com:|https://github.com/)##; s#\.git$##')}/blob/$SHA/ANDROID.md" \
    "${FILES[@]}"
fi
echo "Published $TAG"
