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
# Starts the server on this device with a token kept between runs, then opens the app on it,
# token included (OPENIDEA_NO_APP=1 skips that). Ctrl+C stops the server.
cat >"$OUT/bin/openidea-dex" <<'EOF'
#!/data/data/com.termux/files/usr/bin/sh
set -e
token_file="$HOME/.openidea/web-token"
if [ ! -s "$token_file" ]; then
  mkdir -p "$HOME/.openidea"
  (umask 077 && od -An -tx1 -N24 /dev/urandom | tr -d ' \n' >"$token_file")
fi
# --no-app: the app started this (MainActivity.kt) and is waiting for the server itself.
[ "$1" = "--no-app" ] && OPENIDEA_NO_APP=1 && shift
port=${OPENIDEA_PORT:-8080}
token=$(cat "$token_file")
openidea-server --web --host 127.0.0.1 --port "$port" --token "$token" "$@" &
server=$!
# Android must not stop Termux while the server runs.
termux-wake-lock 2>/dev/null || true
# A background job ignores Ctrl+C in a script: pass it on.
trap 'kill "$server" 2>/dev/null' INT TERM
if [ -z "$OPENIDEA_NO_APP" ]; then
  tries=0
  until curl -s -o /dev/null "http://127.0.0.1:$port/"; do
    kill -0 "$server" 2>/dev/null || exit 1
    tries=$((tries + 1))
    [ "$tries" -lt 100 ] || break
    sleep 0.3
  done
  url="http://127.0.0.1:$port/?token=$token"
  am start -n ai.l0ng.openidea.mobile/.MainActivity -d "$url" >/dev/null 2>&1 ||
    echo "Open the OpenIDEA app and connect to $url"
fi
status=0
wait "$server" || status=$?
termux-wake-unlock 2>/dev/null || true
exit "$status"
EOF
chmod +x "$OUT/bin/openidea-dex"
# Fetches the latest release of this fork (release.sh publishes it) and unpacks it.
REPO=$(git remote get-url origin | sed -E 's#^(git@github.com:|https://github.com/)##; s#\.git$##')
cat >"$OUT/bin/openidea-update" <<EOF
#!/data/data/com.termux/files/usr/bin/sh
# Usage: openidea-update [--apk] [<release tag>]   (the latest release by default)
set -e
apk=; [ "\$1" = "--apk" ] && apk=1 && shift
base=https://github.com/$REPO/releases
tag=\${1:-\$(curl -fsLI -o /dev/null -w '%{url_effective}' "\$base/latest" | sed 's#.*/##')}
[ -n "\$tag" ] || { echo "Cannot reach \$base." >&2; exit 1; }
url=\$base/download/\$tag
# What is installed is skipped: the release tag names the build.
stamp=\$PREFIX/share/openidea/release
if [ "\$(cat "\$stamp" 2>/dev/null)" = "\$tag" ]; then
  echo "Server is \$tag already."
else
  curl -fL -o "\$TMPDIR/openidea-termux.tar.gz" "\$url/openidea-termux.tar.gz"
  rm -rf "\$PREFIX/share/openidea/web"
  tar -xzf "\$TMPDIR/openidea-termux.tar.gz" -C "\$PREFIX"
  rm "\$TMPDIR/openidea-termux.tar.gz"
  echo "\$tag" >"\$stamp"
  echo "Server updated to \$tag. Restart openidea-dex and reopen the app."
fi
# The app starts openidea-dex through Termux's RUN_COMMAND, which needs this.
props=\$HOME/.termux/termux.properties
if ! grep -qs '^ *allow-external-apps *= *true' "\$props"; then
  mkdir -p "\$HOME/.termux"
  echo 'allow-external-apps = true' >>"\$props"
  termux-reload-settings 2>/dev/null || true
fi
if [ -n "\$apk" ]; then
  # In Downloads, so My Files can install it when Termux may not (Termux from Google Play).
  dl=\$HOME/storage/downloads
  if [ ! -d "\$dl" ]; then echo "Run termux-setup-storage once, then openidea-update --apk again." >&2; exit 1; fi
  file=\$dl/openidea-\$tag.apk
  if [ ! -f "\$file" ]; then
    rm -f "\$dl"/openidea-dex-*.apk "\$dl/openidea.apk"
    curl -fL -o "\$file.part" "\$url/openidea-mobile-arm64.apk"
    mv "\$file.part" "\$file"
  fi
  echo "App: \$file. If no installer opens, tap it in My Files > Downloads."
  termux-open "\$file" || true
fi
EOF
chmod +x "$OUT/bin/openidea-update"
tar -czf "$ROOT/target/openidea-termux.tar.gz" -C "$OUT" bin share
echo "$ROOT/target/openidea-termux.tar.gz"
