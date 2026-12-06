# Trackpad Flip

A small macOS menu bar app for using an Apple Magic Trackpad upside down. One switch rotates the trackpad 180°, so the cursor, scrolling and gestures still go the right way after you turn it around.

<img src="docs/screenshot.png" width="370" alt="Trackpad Flip menu">

**[Download TrackpadFlip.dmg](https://github.com/rasheedsulayman/TrackpadFlip/releases/latest/download/TrackpadFlip.dmg)** · [All releases](https://github.com/rasheedsulayman/TrackpadFlip/releases)

## Why

Common reasons to turn a Magic Trackpad around:

- **Keep your palms off it.** With the trackpad in front of the keyboard, your palms rest on its raised back edge while you type and nudge the cursor. Turned around, the low edge sits next to the keyboard.
- **A gentler wrist angle.** Reversed, the surface slopes away from you, so your wrist bends back less.
- **Easier charging.** The charging port is on the back edge. Turned around, it faces you, so you can plug it in without moving the trackpad out of a tray or stand.

## Install

1. Open the DMG and drag Trackpad Flip into Applications.
2. The app isn't notarized, so macOS blocks it the first time. Go to System Settings > Privacy & Security and click Open Anyway.
3. Click the trackpad icon in the menu bar and turn on **Mirror trackpad**. Turn on **Launch at login** to keep it after a restart.

Requires macOS 14 or later.

## How it works

The Magic Trackpad has a built-in orientation setting that macOS doesn't expose. Trackpad Flip changes it through Apple's private MultitouchSupport framework, so the trackpad itself reports flipped touches and everything follows. No extra permissions are needed.

The app reapplies the setting when the trackpad reconnects or the Mac wakes, leaves built-in MacBook trackpads alone, and sets the trackpad back to normal when you quit. Because the framework is private, a future macOS update could break it.

## Build from source

```sh
make test      # run the tests
make install   # build and copy to /Applications
make dmg       # build build/TrackpadFlip.dmg
```

GitHub Actions runs the tests and builds the DMG on every push. Pushing a `v*` tag publishes a release.
