#!/bin/sh
# Builds DrawBridge.app (macOS, Apple Silicon) with the Xcode command line tools.
set -e
cd "$(dirname "$0")"
L=../lib
OUT=build/DrawBridge.app
rm -rf build && mkdir -p "$OUT/Contents/MacOS" "$OUT/Contents/Resources"
clang++ -std=c++14 -O3 -pthread -I$L -arch arm64 -framework IOKit -framework CoreFoundation \
  -o "$OUT/Contents/Resources/drawbridge" ../ArduinoFloppyReader/Main.cpp \
  $L/ftdi.cpp $L/SerialIO.cpp $L/RotationExtractor.cpp $L/pll.cpp $L/ArduinoInterface.cpp \
  $L/ADFWriter.cpp $L/capsapi/CapsPlug.cpp $L/ibm_sectors.cpp
swiftc -O -target arm64-apple-macos12 -o "$OUT/Contents/MacOS/DrawBridge" main.swift
cp Info.plist "$OUT/Contents/"
codesign --force --deep -s - "$OUT"
echo "Built $OUT"
