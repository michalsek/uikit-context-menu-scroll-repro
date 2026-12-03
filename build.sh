#!/bin/sh
# Builds MenuScroll.app for the iOS simulator and installs it on the booted one.
set -e
cd "$(dirname "$0")"
mkdir -p build/MenuScroll.app
cp Info.plist build/MenuScroll.app/
xcrun -sdk iphonesimulator swiftc -target arm64-apple-ios17.0-simulator main.swift -o build/MenuScroll.app/MenuScroll
codesign -f -s - build/MenuScroll.app
xcrun simctl install booted build/MenuScroll.app
xcrun simctl launch booted dev.repro.menuscroll
