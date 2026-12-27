# Security

## What must be true before a digit is typed

You clicked the bar or pressed ⌘↩, and then, checked again before every digit:

| Check | Why |
|---|---|
| The code window belongs to Apple's helper, confirmed by Apple's code signature | Another app can't supply a fake code |
| Exactly one code is showing for that browser | No guessing |
| The browser in front is Chrome or Edge, confirmed by the vendor's code signature | A renamed or fake browser isn't trusted |
| Keyboard focus is in a page at `chrome-extension://<Apple's ID>/page_popup.html` | Websites and other extensions have different addresses |
| That page has exactly six enabled boxes, with the right digits so far and the rest empty | Nothing is typed into an unexpected page |

## What the app can access

- **Accessibility** is its only special permission. It uses it to read Apple's code window, find the popup's boxes, and type.
- While a code is showing, it asks the browser to make web content visible to accessibility apps, because Chromium hides the popup otherwise. Other apps you have given Accessibility access could read page content during that time. It is turned off again when the code window closes. If AutoFillMyCode is force quit at that moment, it stays on until the browser restarts.
- It stores two settings: whether it is paused, and whether the menu bar icon is hidden. It adds a login item only if you turn that on.
- It has no entitlements, no networking code, and no third-party dependencies, and uses the hardened runtime.

## Known limits

- **It can't protect a compromised Mac or browser.** Malware running as you could do what you can do.
- **An extension ID isn't proof on its own.** Someone who can load an unpacked extension into your browser can copy Apple's ID.
- **Keystrokes go to the browser, not to one box.** If focus moves in the instant between a check and a keystroke, one digit could land elsewhere. The next check then stops the rest.
- **The code stays in memory** while its window is open and isn't explicitly wiped.

The app this is based on was reviewed with an AI assistant, which also helped write this version. Neither has had an independent professional audit.

## Reporting a problem

Please report vulnerabilities privately through **Security → Report a vulnerability** on GitHub. Never include a real code or password.
