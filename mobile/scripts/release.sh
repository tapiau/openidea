#!/usr/bin/env bash
# Builds the Termux package and the Android app from HEAD and publishes them as the
# prerelease android-dex-latest of this fork (origin), replacing the previous one, so
# the download links stay the same. Needs Docker and an authenticated gh.
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
TAG=android-dex-latest
IMAGE=openidea-android-build
cd "$ROOT"

[[ -z "$(git status --porcelain)" ]] || { echo "Commit your changes first." >&2; exit 1; }
[[ -n "$(git branch -r --contains HEAD)" ]] || { echo "Push HEAD first: the release points at it." >&2; exit 1; }
gh auth status >/dev/null

docker build -q -t "$IMAGE" -f mobile/scripts/android-build.Dockerfile mobile/scripts >/dev/null
# The debug signing key lives in ~/.android, so every build installs over the last one.
mkdir -p "$HOME/.android"
in_image() {
  docker run --rm -u "$(id -u):$(id -g)" \
    -e HOME=/tmp/h -e RUSTUP_HOME=/rustup -e CARGO_HOME=/cargo -e PATH=/cargo/bin:/usr/local/bin:/usr/bin:/bin \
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

gh release delete "$TAG" --cleanup-tag --yes 2>/dev/null || true
gh release create "$TAG" --prerelease --target "$(git rev-parse HEAD)" \
  --title "Android / Samsung DeX build" \
  --notes "Built from $(git rev-parse --short HEAD). In Termux: openidea-update [--apk]. See mobile/README.md." \
  target/openidea-termux.tar.gz target/openidea-mobile-arm64.apk
