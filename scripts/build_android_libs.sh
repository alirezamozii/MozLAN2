#!/bin/bash
set -e

# Setup paths
if [ -z "$ANDROID_NDK_HOME" ]; then
    export ANDROID_NDK_HOME=/opt/android-sdk/ndk/26.1.10909125
fi
export TOOLCHAIN=$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin
export API=24

# Ensure directories exist
mkdir -p ui/android/app/src/main/jniLibs/arm64-v8a
mkdir -p ui/android/app/src/main/jniLibs/armeabi-v7a
mkdir -p ui/android/app/src/main/jniLibs/x86_64

echo "Building for arm64-v8a..."
CC=$TOOLCHAIN/aarch64-linux-android$API-clang \
CXX=$TOOLCHAIN/aarch64-linux-android$API-clang++ \
CGO_ENABLED=1 \
GOOS=android \
GOARCH=arm64 \
go build -buildmode=c-shared -o ui/android/app/src/main/jniLibs/arm64-v8a/libmozlan_core.so main.go

echo "Building for armeabi-v7a..."
CC=$TOOLCHAIN/armv7a-linux-androideabi$API-clang \
CXX=$TOOLCHAIN/armv7a-linux-androideabi$API-clang++ \
CGO_ENABLED=1 \
GOOS=android \
GOARCH=arm \
GOARM=7 \
go build -buildmode=c-shared -o ui/android/app/src/main/jniLibs/armeabi-v7a/libmozlan_core.so main.go

echo "Building for x86_64..."
CC=$TOOLCHAIN/x86_64-linux-android$API-clang \
CXX=$TOOLCHAIN/x86_64-linux-android$API-clang++ \
CGO_ENABLED=1 \
GOOS=android \
GOARCH=amd64 \
go build -buildmode=c-shared -o ui/android/app/src/main/jniLibs/x86_64/libmozlan_core.so main.go

echo "Build complete."
