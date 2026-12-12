# OpenIDEA on Android (Samsung DeX)

This fork runs OpenIDEA on an Android phone or tablet. The IDE's server runs in
[Termux](https://termux.dev) on the device, and the OpenIDEA app shows its workbench. With a
Samsung phone in DeX mode, a monitor, a keyboard and a mouse, you get the desktop IDE without a
computer.

**This is a test build.** Expect rough edges. Read [Limitations](#limitations) before you use it
on code you care about.

## What you need

- A 64-bit ARM Android device (arm64) with Android 9 or later. A Samsung phone with DeX is the
  main target, but any arm64 phone or tablet works.
- About 1 GB of free storage, plus space for your projects and toolchains.
- For desktop use: a USB-C dock or DeX cable, a monitor, a keyboard and a mouse.
- **Termux from [F-Droid](https://f-droid.org/packages/com.termux/) or
  [GitHub](https://github.com/termux/termux-app/releases).** Don't use the Google Play version: it
  is a different build with restrictions.

## Install

1. Install Termux and open it once.
2. In Termux, install the tools and the OpenIDEA server:

   ```sh
   pkg upgrade
   pkg install git
   curl -fL https://github.com/tapiau/openidea/releases/latest/download/openidea-termux.tar.gz | tar -xz -C "$PREFIX"
   ```

3. Install the app:

   ```sh
   termux-setup-storage    # once: lets Termux save to Downloads
   openidea-update --apk
   ```

   This saves `openidea-<release>.apk` to Downloads and opens the Android installer. The first time, Android
   asks you to let Termux install apps: allow it, then go back and install. If no installer opens
   (Termux from Google Play cannot install apps), tap that file in My Files › Downloads.

   You can also download `openidea-mobile-arm64.apk` from the
   [latest release](https://github.com/tapiau/openidea/releases/latest) in a browser and open it.

## Start

1. In Termux, start the server:

   ```sh
   termux-wake-lock    # keeps Android from stopping Termux in the background
   openidea-dex
   ```

   When the server is ready, `openidea-dex` opens the OpenIDEA app, already connected to it with
   its token. Leave Termux running: Ctrl+C there stops the server.

2. The workbench opens. Open or clone a project in your Termux home folder, for example
   `~/projects`.

If the app doesn't open, for example because Termux wasn't on the screen, open it yourself. Under
**Or connect to an OpenIDEA server**, paste the URL that `openidea-dex` prints after
`Access URL with token:`, and select **Connect to Server**. To copy the URL in Termux, long-press
it. The token stays the same every time you start the server. To start the server without opening
the app, run `OPENIDEA_NO_APP=1 openidea-dex`.

The app remembers the server and connects to it at every start. If the server isn't running, the
app shows **Connect** (try again) and **Use Another Server or Computer** (forget the server).
Back in the workbench returns to that screen.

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

In Termux, stop the server (Ctrl+C) and run:

```sh
openidea-update          # the server and the workbench
openidea-update --apk    # also the app
```

It downloads only what is not installed yet: run again on the same release, it changes nothing.
Then start `openidea-dex` again: it opens the app on the new server. Every build is a separate
[release](https://github.com/tapiau/openidea/releases). To go back to an earlier one, give its tag:
`openidea-update --apk dex-20261211-27b06cc`.

## Limitations

- **Deletes are permanent.** Android has no system trash. When you delete a file in the IDE, it is
  gone, even if a dialog says the items move to the Trash. Undo can't restore files over 2 MB or symbolic links.
  Use git.
- **The server only listens on the device itself** (`127.0.0.1`). The app allows plain HTTP only
  to `127.0.0.1` and `localhost`. A server on another machine needs HTTPS.
- **Android can stop Termux** to save power, especially with the screen off. Use
  `termux-wake-lock`, and turn off battery optimisation for Termux in Android's settings.
- **The app is a debug build**, signed with this fork's own key. Before you install it, uninstall
  any other OpenIDEA app on the device.
- **Not every feature works.** Features that need desktop-only tools, such as downloaded language
  servers, some debuggers and Docker, may fail.

## Troubleshooting

- **"Can't reach …"**: `openidea-dex` isn't running in Termux, or Android
  stopped it. Start it again and select **Connect**.
- **The page says the token is wrong, or shows 401**: paste the full URL that `openidea-dex` prints,
  including `?token=…`.
- **The editor doesn't accept typing**: on a touch screen, files open for reading. Connect a mouse
  or touchpad, and the IDE switches to the desktop layout, where files open for editing. Or just
  type on a hardware keyboard: the first key turns editing on. Without either, a phone-sized
  window has an Edit (pencil) button in the editor tab row, and a tablet-sized one has none yet.
- **The app doesn't install over the old one**: uninstall the old app first. Builds signed with a
  different key can't replace each other.

## For developers

How the build and the releases work: [`mobile/README.md`](mobile/README.md). Upstream proposal:
[l0ng-ai/openidea#9690](https://github.com/l0ng-ai/openidea/issues/9690).
