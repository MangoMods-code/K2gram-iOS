# K2gram for iPhone: design

## What it is and why

K2gram on the iPhone: the K2 look from the PC version on top of Swiftgram, which already has many of the
extras. The owner cares most about the look (red and black, like the K2 menu, with a very subtle moving
background). Features come second, and Swiftgram already does many of them well.

### Goals
- It looks like K2, not like Telegram with a red accent.
- It installs through Mango Signer with the owner's own certificate and works as a daily messenger.
- Every K2 extra has its own switch, and a broken extra never breaks messaging.

### Non-goals
- App Store or TestFlight. Watch app, CarPlay and Siri work. iPad layouts beyond what works already.
- Matching the PC feature list one to one.

### Anti-goals
- Draining the battery or stuttering because of effects.
- An app that opens only with one kind of certificate.
- Leaking the API ID and hash.

## Constraints

- **Same limits as the PC version.** Never fakes Premium. Left out: ghost mode, hiding typing or online
  status, keeping self-destructing messages, hiding sponsored messages, saving deleted or edited messages,
  getting around "restrict saving content". Swiftgram's story stealth switch is removed for the same reason.
- **Swiftgram's paid section is removed,** not unlocked: purchases, paywall, session backup, and everything
  that checks for a Pro status. K2 has its own keyword alerts and text tools from the PC version.
- **No Swiftgram servers.** Removed: its API and web settings (`api.swiftgram.app`, `my.swiftgram.app`), its
  bot, and the settings and translations it downloads from GitHub. Registration date goes too, because it
  comes from that API. Translations ship inside the app.
- **Other services** (such as Google Translate) are off by default and say so.
- **Name and logo.** K2gram with the K2 logo and an "unofficial" line. No Telegram or Swiftgram branding;
  Swiftgram is credited on the About page.
- **License.** Neither repo has a license file at its top level. The terms are settled before the app is
  given to anyone else. Until then it is for the owner's own phone. The source is public either way.
- **iOS 15 or newer,** as upstream.

## Approaches

| | Approach | Trade-off |
|---|---|---|
| **A** | **Fork Swiftgram** | Extras from day one and close to official Telegram's code. Its servers, paid section and branding must come out. |
| B | Fork official Telegram | Cleanest base, but every extra is rebuilt. |
| C | Inject a tweak into the official app | Quick builds. A full look is hard and updates break it. |

**Chosen: A**, by the owner.

## Building without a Mac

- A **new public GitHub repo**, `K2gram-iOS`, builds on GitHub's free `xcode-27` Mac with Xcode 27.1.
  Creating the repo and pushing need the owner's yes.
- **Limits of that Mac:** 3 cores, 7 GB memory, 14 GB listed storage, 6 hours per job. Telegram may not fit.
  This is the biggest risk, so it is tested first, with the app unchanged and extensions off.
- **If it does not fit,** in this order: free up space and lower parallel work, reuse saved build results
  between runs, split the build over several runs. If all fail, stop and show the owner the choices (a paid
  cloud Mac with its price, or borrowing a Mac). Nothing is paid for without a yes.
- **API ID and hash** live in GitHub's secrets and are written to a temporary file during the build.
- **The finished app is encrypted before upload.** Files made by a public repo can be downloaded by others,
  and the API ID and hash can be dug out of any built app. The password is a second secret, and a script on
  the owner's PC unlocks the file for Mango Signer.
- Builds start only from the owner's own pushes or by hand, never from other people's pull requests. Saved
  build results never include the file holding the API ID and hash.

## Signing

- Mango Signer re-signs the app with the owner's certificate and bundle ID.
- Swiftgram stops with "Error 2" when the certificate does not allow an app group. K2gram falls back to its
  own private storage instead and opens normally. In that mode the share sheet, widgets and notification
  previews are off, and K2 settings says why.
- If a later certificate does allow app groups, data is copied over once and checked before the old copy
  is used no more.
- **Notifications** need a certificate with push, plus that push key registered with Telegram for the
  owner's API ID. Without both, messages arrive when the app is opened. K2 settings shows which case applies.

## The look

- **Colors** are the PC version's: matte black `#09090A` to `#1C1A1D`, blood red `#E50914`, text `#F2F0F2`,
  muted `#968E96`. All six themes: Blood (default), Smoke, Ice, Toxic, Violet, Gold, and custom colors.
- **How:** K2 themes are added as built-in themes beside Telegram's, so the whole app follows them,
  including keyboards, menus and calls. The other themes still work.
- **Shape:** glass bubbles with a thin border, red hairline under headers, K2 switches, round photos by
  default, K2 icon, launch screen and intro.
- **Moving background:** the PC's drifting dots and faint red lines, at the same subtle strength, behind the
  chat list, empty space in chats, settings and intro. Dots drift away from the finger while it touches or
  scrolls. Never in front of text.
- **Battery:** it stops when the app is in the background, in Low Power Mode, with Reduce Motion on, during
  calls and full-screen video, and when the phone is hot. It slows down after a few seconds without touch.
  Strength slider and off switch.

## Features

**Kept from Swiftgram:** compact chat list, hiding stories and buttons, folder and tab bar options, message
menu options, seconds in message times, confirm calls, photo quality, double-tap action, video options.

**Brought over from the PC version:**

| Extra | On the iPhone |
|---|---|
| Undo send | Same. If the app leaves the screen, a waiting message goes back to being a draft. |
| Ask before sending | Same: voice, stickers, GIFs, big groups |
| Streamer mode | Blurs names, photos and messages until touched; also turns on by itself while the screen is recorded, if wanted |
| Panic | Shake or a three-finger tap locks the app behind its passcode |
| Nicknames, notes, bookmarks, reminders | Same, stored encrypted on the phone |
| Text tools, clean links, saved replies, keyword alerts | Same. Keyword alerts work while the app is running. |
| Command bar | A K2 button in search: jump to chats, run actions, change settings |
| Focus mode | Hides everything but the open chat |

**Not on iPhone:** hotkeys, side by side, hiding the window from screenshots (iOS does not let apps block
them; K2gram covers itself in the app switcher instead).

**Safe mode:** three failed launches in a row start the app with all extras off. K2 settings has it as a
button too.

## How it fits together

- New code lives in one `K2/` folder, split into small modules. Changes to Telegram's and Swiftgram's files
  are short hooks marked `// K2`, so updates can still be merged.
- Logic without a screen (rules, text tools, held messages, colors, storage) is plain Swift with its own
  tests. The PC version's test cases are carried over so both apps behave the same.
- One K2 settings page holds the kept Swiftgram options and all K2 extras.
- The phone and PC do not sync K2 data in this version.

## When something fails

- A failing extra turns itself off, says so once, and leaves messaging working.
- Damaged K2 settings are saved aside and reset without touching the login.
- Text is never lost: a message that could not be sent goes back to the message box.

## Build order

Each stage ends in an app the owner can install and try before the next one starts.

1. **Proof:** the app builds in the cloud with nothing changed, then with only the fallback storage added; it
   is signed with Mango Signer and opens on the owner's iPhone. **No login yet:** Swiftgram contacts its own
   servers right after login.
2. **K2gram:** name, icon, own API ID; Swiftgram's servers, paid section and branding out; then the first login
3. **The look:** themes, bubbles, moving background, K2 settings page, safe mode
4. **Extras, part one:** undo send, ask before sending, streamer mode, panic, focus mode
5. **Extras, part two:** nicknames, notes, bookmarks, reminders, text tools, saved replies, command bar
6. **Notifications and extensions:** as far as the certificate allows

## Checking it works

- K2 logic tests run in the cloud on every push, before the long app build.
- Screens are checked with pictures from a simulated iPhone in the cloud, without logging in to a real
  account there.
- A check fails the build if the app still contains Swiftgram's server addresses, or if a log or public
  file contains the API hash.
- The owner logs in and tries each stage on their own iPhone: send, receive, media, a call, restart, and
  battery use over a day.

## Left to the builder

File layout inside `K2/`, how build results are saved between runs, exact strength of the background on a
phone screen, wording, and the order of work inside each stage.
