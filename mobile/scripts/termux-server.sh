#!/usr/bin/env bash
# Packages openidea-server and the web workbench for Termux on an arm64 Android device
# (Samsung DeX): target/openidea-termux.tar.gz, unpacked into Termux's $PREFIX.
# The server is cross-built in the cross-rs Android NDK image with this machine's rustup.
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
TARGET=aarch64-linux-android
OUT="$ROOT/target/openidea-termux"
cd "$ROOT"

rustup target add "$TARGET" >/dev/null
docker run --rm -u "$(id -u):$(id -g)" \
  -e HOME=/tmp -e RUSTUP_HOME=/rustup -e CARGO_HOME=/cargo \
  -e PATH=/cargo/bin:/usr/local/bin:/usr/bin:/bin:/android-ndk/bin \
  -e CARGO_TARGET_DIR=/src/target/android -e CARGO_PROFILE_RELEASE_STRIP=symbols \
  -v "${RUSTUP_HOME:-$HOME/.rustup}:/rustup" -v "${CARGO_HOME:-$HOME/.cargo}:/cargo" -v "$ROOT:/src" -w /src \
  ghcr.io/cross-rs/aarch64-linux-android:main \
  cargo build --release --target "$TARGET" -p ide-host --bin openidea-server

[[ "${1:-}" == "--skip-web" ]] || pnpm build

rm -rf "$OUT"
mkdir -p "$OUT/bin" "$OUT/share/openidea"
cp "target/android/$TARGET/release/openidea-server" "$OUT/bin/"
cp -r dist "$OUT/share/openidea/web"
# Starts the server on this device with a token kept between runs, so the app's saved
# address (which carries it) keeps working.
cat >"$OUT/bin/openidea-dex" <<'EOF'
#!/data/data/com.termux/files/usr/bin/sh
set -e
token_file="$HOME/.openidea/web-token"
if [ ! -s "$token_file" ]; then
  mkdir -p "$HOME/.openidea"
  (umask 077 && od -An -tx1 -N24 /dev/urandom | tr -d ' \n' >"$token_file")
fi
exec openidea-server --web --host 127.0.0.1 --port "${OPENIDEA_PORT:-8080}" --token "$(cat "$token_file")" "$@"
EOF
chmod +x "$OUT/bin/openidea-dex"
tar -czf "$ROOT/target/openidea-termux.tar.gz" -C "$OUT" bin share
echo "$ROOT/target/openidea-termux.tar.gz"
