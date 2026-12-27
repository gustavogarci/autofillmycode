<img src="docs/icon.png" width="96" alt="AutoFillMyCode icon">

# AutoFillMyCode

*for iCloud Passwords in Chrome and Edge on Mac* · [autofillmycode.com](https://autofillmycode.com/)

Tired of "Enter this verification code into the Chrome extension to enable Password AutoFill"?
**Click once and it's filled in.**

**It never sees your passwords.** It only reads the 6-digit code on screen and types it into Apple's own popup, when you ask.

<a href="https://buymeacoffee.com/gustavogarcia"><img src="docs/coffee.png" height="48" alt="Buy me a coffee"></a>

<img src="docs/demo.gif" width="800" alt="Clicking Fill types the six-digit code into the popup">

*An illustration with a made-up code. The bar is the real one.*

## How it works

1. Click the iCloud Passwords icon in your browser. Apple shows its code window, as usual.
2. A small bar slides out below it: **Fill this code in Chrome?**
3. Click **Fill**, or press ⌘↩. Done.

AutoFillMyCode always waits for you. It never opens the popup or types a code by itself.

## Requirements

- macOS 14 or later, on Apple silicon or Intel
- Google Chrome or Microsoft Edge, with Apple's [iCloud Passwords](https://chromewebstore.google.com/detail/icloud-passwords/pejdijmoenmkgeppbflobdenhhabjlaj) extension

So far it has been used with Chrome on macOS 26. Edge and older versions of macOS should work but are untested, so [reports are welcome](https://github.com/gustavogarci/autofillmycode/issues).

It recognizes Apple's code window in every language Apple translates it into. AutoFillMyCode's own text is in English.

## Install

1. **[Download AutoFillMyCode](https://github.com/gustavogarci/autofillmycode/releases/latest/download/AutoFillMyCode.zip)** and open the zip.
2. Move the app to your Applications folder and open it.
3. Click **Allow Accessibility…** and turn on AutoFillMyCode in the list.

The download is signed and notarized by Apple.

AutoFillMyCode lives in the menu bar. You can hide the icon in Settings. To get back to Settings, open the app again.

### Build it yourself

You need Xcode:

```sh
git clone https://github.com/gustavogarci/autofillmycode.git
cd autofillmycode
./scripts/build.sh
open build/AutoFillMyCode.app
```

If you switch between the download and your own build, remove AutoFillMyCode from the Accessibility list first, then allow it again.

## Is it safe?

Accessibility is a powerful permission, so you should be picky about which apps get it. Here is what AutoFillMyCode does with it:

- **Types only into Apple's popup.** It checks the browser's code signature, the extension's ID, and the six boxes, and checks again before every digit.
- **Reads only Apple's code window.** It checks that the window belongs to Apple's own signed helper.
- **Keeps nothing.** The code is never saved, logged, or copied to the clipboard.
- **Never goes online.** There is no networking code, analytics, or updater.

The app is small enough to read in one sitting. [SECURITY.md](SECURITY.md) covers the details and the limits.

## If it doesn't fill

The bar tells you what went wrong. If no bar appears, run this and include the output in an issue. It never reads or prints a code:

```sh
/Applications/AutoFillMyCode.app/Contents/MacOS/AutoFillMyCode --check
```

## Support

AutoFillMyCode is free. If it saves you some typing, you can buy me a coffee. A star helps too.

<a href="https://buymeacoffee.com/gustavogarcia"><img src="docs/coffee.png" height="48" alt="Buy me a coffee"></a>

## License

[MIT](LICENSE)

AutoFillMyCode is an independent project. It is not affiliated with or endorsed by Apple, Google, or Microsoft. iCloud is a service mark of Apple Inc.
