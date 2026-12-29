# DrawBridge for macOS (Apple Silicon)

A small native window app around the `drawbridge` command line tool.

## Build

Needs the Xcode command line tools (`xcode-select --install`).

    ./build.sh

The app is written to `build/DrawBridge.app`.

## Use

- Pick the serial port (`/dev/cu.usbserial-...`).
- Read a disk, write a file to disk, or run diagnostics.
- "Verify" works for ADF, IMG, IMA and ST files. It is not supported for SCP and IPF.
- Use the Keyboard row (Enter, Esc, R/S/A) to answer prompts from `drawbridge`.

If macOS blocks the app: `xattr -dr com.apple.quarantine build/DrawBridge.app`
