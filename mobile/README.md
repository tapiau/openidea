# OpenIDEA Mobile

The phone runs the shared workbench against the paired desktop's backend. A project open on both is one project: the phone and the desktop show the same unsaved edits, agent conversations and terminals.

To pair directly with a remote host instead, open its SSH or P2P project on the desktop. Click the host in the status bar, choose **Pair Mobile Device with ‹host›…**, then scan the QR code or paste the pairing code on the phone. The host appears under **Direct Connections**. No desktop pairing is required, and the desktop can be off while `openidea-server` is running. Use the same host menu to revoke a phone's access. The settings menu's **Pair Mobile Device…** always pairs with the desktop.

Under **Direct Connections**, tap **Allow** next to an SSH host from the desktop’s recent projects. The paired desktop must be online for this step. It reuses an open connection or starts `openidea-server` over SSH in the background without opening a project window. The phone then connects directly and can reconnect while the desktop is off. If the host restarts, start the server again by opening a remote project from the desktop.

## Android

Install the Android SDK (including the platform matching `mobile/gen/android/app/build.gradle.kts`), NDK, an Android emulator or a connected phone, and a compatible JDK. Set `ANDROID_HOME`, `NDK_HOME` and `JAVA_HOME`, and put the SDK's `platform-tools` on PATH.

From the repository root:

```sh
rustup target add aarch64-linux-android
pnpm install
cd mobile
pnpm exec tauri android build --debug --target aarch64 --apk
adb install -r gen/android/app/build/outputs/apk/universal/debug/app-universal-debug.apk
adb shell am start -n ai.l0ng.openidea.mobile/.MainActivity
```

For a live development session, run `pnpm exec tauri android dev` from `mobile/`. Use `pnpm exec tauri` here rather than the repository's desktop-only `pnpm tauri` wrapper.

On the desktop, run **Pair Mobile Device…**, select **Copy Pairing Code**, and paste the code into the phone's pairing screen.

## Pairing relays

The desktop, phone and `openidea-server` share the endpoint builder in `crates/ide-pair`. It adds the OpenIDEA relay in China to iroh's production relays. Each endpoint measures the candidates and chooses a home relay. Direct connections and n0 address lookup remain enabled. The phone's link indicator shows the active path type and round-trip time.

The relay is configurable: Settings › Tools › Mobile Pairing lists the relay URLs (`[mobile] relayUrls` in `settings.toml`, comma-separated), defaulting to `https://122.51.164.233` — point it at your own relay to cut latency, or when the built-in one is unreachable. `openidea-server` reads the same setting from its config directory; the phone reads its own `relays.json` (a JSON array of the same URLs) from its app data directory, falling back to the built-in relay without one. Invalid URLs are skipped with a warning, and a change takes effect on restart. When the desktop pairs over a different relay, the pairing ticket carries it, so the phone reaches the desktop without extra configuration.

## Samsung DeX: an OpenIDEA server on the device

Instead of pairing with a computer, the app can load the workbench of an OpenIDEA server
(`openidea-server --web`). In DeX it opens as a resizable desktop window, and with a mouse and
keyboard it shows the desktop layout. The server can run in [Termux](https://termux.dev) on the
same device, where Termux's packages give it git, JDKs, compilers and language servers.

On a computer with Docker and the contributor toolchain:

```sh
mobile/scripts/termux-server.sh        # → target/openidea-termux.tar.gz
adb push target/openidea-termux.tar.gz /sdcard/Download/
```

In Termux:

```sh
termux-setup-storage                   # once, for /sdcard
pkg install git openjdk-21             # and the toolchains your projects need
tar -xzf /sdcard/Download/openidea-termux.tar.gz -C "$PREFIX"
openidea-dex                           # prints "Access URL with token: http://127.0.0.1:8080/?token=…"
```

In the app, under **Or connect to an OpenIDEA server**, enter that URL with its token and select
**Connect to Server**. The app goes back to it on every start. Back returns to the app's own
screen, where **Use Another Server or Computer** forgets the server.

When that server is on the device (`127.0.0.1` or `localhost`) and doesn't answer, the app starts
`openidea-dex --no-app` in Termux through Termux's `RUN_COMMAND` intent (`MainActivity.kt`), as a
background task: it asks for the `com.termux.permission.RUN_COMMAND` permission once, and Termux
needs `allow-external-apps = true`, which `openidea-update` sets.

`mobile/scripts/release.sh` builds both from a pushed HEAD and publishes them as a release of the
fork (`origin`) named `dex-<commit date>-<commit>`, marked latest; `.github/workflows/android-dex.yml`
does the same on GitHub for every push to `android-dex`. In Termux, `openidea-update` fetches and
unpacks the latest package, `openidea-update --apk` also saves the app to Downloads and opens its installer,
and `openidea-update [--apk] <tag>` goes back to an earlier release. The app is signed with the
debug key in `~/.android/debug.keystore`; the workflow takes the same key from the
`ANDROID_DEBUG_KEYSTORE` secret (`base64 -w0 ~/.android/debug.keystore`), so builds from either
install over each other.

Install language servers and debuggers with `pkg` (for example `pkg install rust-analyzer
nodejs`) so the server finds them on PATH: the tools OpenIDEA offers to download are built for
desktop Linux and don't run on Android.

Plain HTTP is allowed only to `127.0.0.1` and `localhost`; a server on another machine needs
HTTPS (or an SSH tunnel to a local port). Android has no system trash, so deleting files from the
server's projects on the device is permanent.

## Releasing

`.github/workflows/mobile.yml` builds both platforms at the workspace version. Push a `mobile-v<version>` tag on a commit with that version: the iOS build goes to TestFlight and a signed arm64 APK goes to a draft `mobile-v<version>` release. A manual run of the workflow builds and signs both without uploading. Pull requests that touch the phone app build both unsigned.

Android installs an APK over an older one only when its version is higher, so each Android release needs a new version; TestFlight builds only need a higher build number, which defaults to the time.

To upload from a Mac signed in to the team in Xcode: `mobile/scripts/testflight.sh` (`--no-upload` exports a signed `.ipa`, `--unsigned` only archives).

Starting in April 2027, App Store Connect requires the iOS 27 SDK or later for TestFlight and App Store uploads (ITMS-90725). Before then, select Xcode 27 or later on the release Mac and the iOS CI runner. Check both with `xcodebuild -version` and `xcrun --sdk iphoneos --show-sdk-version`.

The workflow reads the repository secrets `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8` (an App Store Connect API key with the App Manager role) and `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, and the variable `ANDROID_CERT_SHA256` (the release key certificate's SHA-256, lowercase hex without colons).
