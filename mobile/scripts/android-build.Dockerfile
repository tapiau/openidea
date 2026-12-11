# Node, pnpm, JDK and the Android SDK/NDK for `tauri android build` (see release.sh).
FROM node:22.23.5-bookworm
RUN apt-get update -qq && apt-get install -y -qq openjdk-17-jdk-headless unzip >/dev/null && rm -rf /var/lib/apt/lists/*
ENV ANDROID_HOME=/opt/android JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
RUN mkdir -p $ANDROID_HOME/cmdline-tools && cd /tmp \
 && curl -fsSLo t.zip https://dl.google.com/android/repository/commandlinetools-linux-13114758_latest.zip \
 && unzip -q t.zip && mv cmdline-tools $ANDROID_HOME/cmdline-tools/latest && rm t.zip \
 && (yes || true) | $ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager --licenses >/dev/null \
 && $ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager --install "ndk;28.2.13676358" "platform-tools" >/dev/null \
 && chmod -R a+rwX $ANDROID_HOME
ENV NDK_HOME=/opt/android/ndk/28.2.13676358
RUN npm i -g pnpm@11.28.12 >/dev/null
