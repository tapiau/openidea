# OpenIDEA on Android (Samsung DeX)

This fork runs OpenIDEA on an Android phone or tablet. The IDE's server runs in
[Termux](https://termux.dev) on the device, and the OpenIDEA app shows its workbench. With a
Samsung phone in DeX mode, a monitor, a keyboard and a mouse, you get the desktop IDE without a
computer.

**This is a test build.** Expect rough edges. Read [Limitations](#limitations) before you use it
on code you care about.

**In short:** install Termux, paste a few commands into it, run `openidea-update --apk`, install the
app, then run `openidea-dex` once. After that, opening the app starts the IDE. To update later, run
`openidea-update --apk` again.

## What you need

- A 64-bit ARM Android device (arm64) with Android 9 or later. A Samsung phone with DeX is the
  main target, but any arm64 phone or tablet works.
- About 1 GB of free storage, plus space for your projects and toolchains.
- For desktop use: a USB-C dock or DeX cable, a monitor, a keyboard and a mouse.
- **Termux**, a terminal app for Android. Get it from
  [F-Droid](https://f-droid.org/packages/com.termux/) or
  [GitHub](https://github.com/termux/termux-app/releases) if you can: that version can open the
  app installer by itself. The Google Play version also works, but you install the app from
  My Files yourself (step 4 below).

## Install

You do this once.

1. **Install Termux.** The easiest way is the Google Play Store: search for Termux.
   Or, from F-Droid or GitHub: open the link above in the phone's browser, download the APK
   (on GitHub, the file whose name ends in `arm64-v8a.apk`) and open it. Android asks you to
   allow the browser to install apps: select **Settings**, turn on **Allow from this source**,
   go back and select **Install**.

2. **Open Termux.** You see a black screen with a `$` prompt. That is where you type or paste
   the commands below. To paste, long-press the screen and select **Paste**. Press Enter after
   each command. When Termux asks `Do you want to continue? [Y/n]`, press Enter.

3. **Install the OpenIDEA server.** Paste these commands one at a time:

   ```sh
   pkg upgrade
   pkg install curl git
   curl -fL https://github.com/tapiau/openidea-android/releases/latest/download/openidea-termux.tar.gz | tar -xz -C "$PREFIX"
   ```

4. **Install the OpenIDEA app:**

   ```sh
   termux-setup-storage
   openidea-update --apk
   ```

   `termux-setup-storage` asks for access to your files: select **Allow**. Termux needs it to save
   the app to your Downloads folder.

   `openidea-update --apk` saves `openidea-<release>.apk` to Downloads and tries to open the
   Android installer. Android may show a list of apps to open it with: select **Package
   installer**. Then:

   - If Android says Termux isn't allowed to install apps: select **Settings**, turn on
     **Allow from this source**, go back and select **Install**.
   - **If nothing happens** (always with Termux from Google Play): open **My Files**, go to
     **Downloads**, tap `openidea-dex-….apk` and select **Install**. The first time, allow My Files
     to install apps the same way.

   You can also download `openidea-mobile-arm64.apk` from the
   [latest release](https://github.com/tapiau/openidea-android/releases/latest) in a browser and open it.

## Start

**The first time**, start the server from Termux, so the app learns its address and token:

```sh
openidea-dex
```

When the server is ready, `openidea-dex` opens the OpenIDEA app, already connected to it. The
workbench opens. Open or clone a project in your Termux home folder, for example `~/projects`.

**From then on, just open the OpenIDEA app.** If the server isn't running, the app starts it in
Termux by itself ("Starting openidea-server in Termux…") and opens the workbench when it's ready.
The first time it does that, Android asks whether OpenIDEA may run commands in Termux: select
**Allow**. While the server runs, Termux keeps Android from stopping it (a wake lock) and shows a
notification. To stop the server, select **Exit** in that notification.

`openidea-dex` stays the manual way: it runs the server in the Termux window, where Ctrl+C stops
it. With a keyboard, press Ctrl+C as on a computer; on the touch screen, tap **CTRL** in the row of
keys above the on-screen keyboard, then **c**. To start the server without opening the app, run
`openidea-dex --no-app`.

If the app doesn't open, for example because Termux wasn't on the screen, open it yourself. Under
**Or connect to an OpenIDEA server**, paste the URL that `openidea-dex` prints after
`Access URL with token:`, and select **Connect to Server**. To copy the URL in Termux, long-press
it. The token stays the same every time you start the server.

If the server can't be started or reached, the app shows **Connect** (try again) and **Use
Another Server or Computer** (forget the server). Back in the workbench returns to that screen.

To use projects in the phone's shared storage (`/sdcard`), run `termux-setup-storage` once in
Termux. Those files are then under `~/storage/shared`.

## Languages and tools

OpenIDEA finds compilers, language servers and debuggers on Termux's `PATH`. Install them with
`pkg`, for example:

```sh
pkg install rust rust-analyzer    # Rust
pkg install openjdk-21            # Java
pkg install nodejs python golang clang
```

Install other language servers with `pkg`, or with `npm` or `pip` when Termux doesn't package
them.

To find a package, use `pkg search <name>`. Don't use the IDE's offers to
download a language server: those downloads are built for desktop Linux and don't run on Android.

## Update

1. In Termux, stop the server: Ctrl+C.
2. Run:

   ```sh
   openidea-update --apk
   ```

   It updates the server and saves the new app to Downloads, then opens the installer as in
   [Install](#install), step 4. Install the app over the old one; your settings stay.
   When you already have the latest release, it downloads nothing.

3. Start the server again with `openidea-dex`.

`openidea-update` without `--apk` updates only the server, not the app.

Every build is a separate [release](https://github.com/tapiau/openidea-android/releases). To go back to an
earlier one, give its tag (the name in the release list, such as `dex-20261212-3d86447`):
`openidea-update --apk <tag>`.

**If you installed before release `dex-20261212-3d86447`**, your `openidea-update` is an older version. Run
`termux-setup-storage` once, then `openidea-update --apk` twice: the first run gets the new
`openidea-update`, the second one gets the app.

## Limitations

- **Deletes are permanent.** Android has no system trash: when you delete a file in the IDE, it is
  gone. Undo can't restore files over 2 MB or symbolic links. Use git.
- **The server only listens on the device itself** (`127.0.0.1`). The app allows plain HTTP only
  to `127.0.0.1` and `localhost`. A server on another machine needs HTTPS.
- **Android can stop Termux** to save power, especially with the screen off. The server holds
  Termux's wake lock while it runs; also turn off battery optimisation for Termux in Android's
  settings.
- **The app is a debug build**, signed with this fork's own key. Before you install it, uninstall
  any other OpenIDEA app on the device.
- **Not every feature works.** Features that need desktop-only tools, such as downloaded language
  servers, some debuggers and Docker, may fail.

## Troubleshooting

- **"Can't reach …"**: the app couldn't start the server. Check that Termux is installed, that
  OpenIDEA may run commands in Termux (Settings › Apps › OpenIDEA › Permissions), and that
  `allow-external-apps = true` is in `~/.termux/termux.properties` (`openidea-update` adds it).
  Or start `openidea-dex` in Termux yourself and select **Connect**.
- **The page says the token is wrong, or shows 401**: paste the full URL that `openidea-dex` prints,
  including `?token=…`.
- **The editor doesn't accept typing**: on a touch screen, files open for reading. Connect a mouse
  or touchpad, and the IDE switches to the desktop layout, where files open for editing. Or just
  type on a hardware keyboard: the first key turns editing on. Or tap Edit (the pencil) in the
  editor tab row; Done (the check mark) returns to reading.
- **`openidea-update --apk` downloads the app, but no installer opens**: install it from My Files ›
  Downloads, as in [Install](#install), step 4.
- **`Run termux-setup-storage once`**: run `termux-setup-storage`, allow access to files, then run
  `openidea-update --apk` again.
- **"App not installed" or a package conflict**: uninstall the old OpenIDEA app first, then
  install again. Builds signed with a different key can't replace each other; builds from
  release `dex-20261211-9eca4aa` on all use the same key.
- **`command not found: openidea-dex`**: the server isn't installed. Do [Install](#install),
  step 3.

## For developers

How the build and the releases work: [`mobile/README.md`](mobile/README.md). Upstream proposal:
[l0ng-ai/openidea#9690](https://github.com/l0ng-ai/openidea/issues/9690).
