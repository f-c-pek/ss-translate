# SS Translate

Translate text you can see but can’t select. SS Translate is a macOS menu bar app that reads a region of your screen and opens an editable translation next to your cursor.

<img src="panel.png" width="420" alt="SS Translate showing the English phrase “I’ll give it a shot.” and its Turkish translation “Deneyeceğim.”">

## Try it with a paused video

1. Press **⌘ + "** on a Turkish Q keyboard, or choose **Select area and translate** from the menu bar.
2. Drag around a subtitle and release. The app captures one frame and displays the original text above the translation.
3. Edit the original to try a different phrase. Change *I’ll give it a shot* to *We gave it a shot* and listen to both versions using the speaker button.

Use **⇄** to move the translation into the editor and reverse the language pair. Each text has its own copy button. Drag the top handle to move the panel, use the corner buttons to dock it on either side, or press **Esc** to dismiss it.

## Build and run

You’ll need macOS 26 or later, Xcode Command Line Tools with the macOS 26 SDK or newer, and the English and Turkish translation packs installed on your Mac. The build has been tested on Apple silicon running macOS 27.3.

If the developer tools are missing, run `xcode-select --install` and wait for installation to finish. Then run the following commands in Terminal.

```bash
git clone https://github.com/fikricanpek-ops/ss-translate.git
cd ss-translate
bash build.sh
open ".build/SS Translate.app"
```

Look for the translation icon in the menu bar. The build script signs the app locally. Quit any previous version before launching a new build to avoid shortcut conflicts.

## Screen access and privacy

When prompted, allow SS Translate in **System Settings → Privacy & Security → Screen & System Audio Recording**. You can also choose **Choose a display with macOS** from the app menu. Rebuilding the app changes its local signature, so macOS may ask again.

ScreenCaptureKit captures the selection once. Vision reads the image in memory, and Apple Translation uses installed language packs. The app does not save screenshots or send text to a third-party translation service.

## Troubleshooting

- **Shortcut doesn’t work** — The shortcut uses physical key code 10. On other keyboard layouts, use the menu bar command.
- **Wrong language** — The app translates Turkish into English and other detected languages into Turkish. Short phrases can be ambiguous. Use the swap button to reverse the current pair.
- **Translation unavailable** — Check that the language pair is supported and that both language packs are installed.
- **Missing words** — Zoom in and select just the text. You can correct recognition errors in the upper field.
