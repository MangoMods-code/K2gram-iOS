# K2gram for iPhone, stage 1: the proof

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use checkbox syntax.

**Goal:** Swiftgram builds on GitHub's free Mac, and the result opens on the owner's iPhone.

**Architecture:** One workflow renews the placeholder signing files, builds with extensions off, encrypts the
app and uploads it. A script on the PC unlocks it. One small Swift module picks the storage folder.

**Tech Stack:** GitHub Actions `xcode-27`, Bazel through `Make.py`, Python 3 + OpenSSL, Swift.

**Spec:** `docs/superpowers/specs/2026-12-31-k2gram-ios-design.md`

## Global Constraints

- No login in this stage. The build uses a placeholder API ID, never the owner's.
- Bundle ID `app.k2gram.ios`, placeholder team `K2GRAM0000`. Mango Signer replaces both.
- Triggers: pushes to `k2` and by hand. Never `pull_request`. Workflow permission: `contents: read`.
- The app is uploaded only encrypted. The password is the secret `K2_APP_KEY`, kept in `K2Private` on the PC.
- Job limit 6 hours: the build step stops at 5 h 15 min and build results are saved either way.
- Nothing that costs money.
- Changes to upstream files are short and marked `K2`.

## Review Focus

- Certificate without app groups: the app opens and keeps its settings after a restart.
- Certificate with app groups: storage stays in the shared folder, as upstream.
- Wrong or missing password: unlocking says so and leaves no half-written file.
- A build cut off by the time limit: the next run continues from the saved results.
- Expired signing files: they are renewed on every run.

## Tasks

### Task 1: Signing files that are not expired
**Files:** create `build-system/k2/profiles.py`, `build-system/k2/test_profiles.py`
**Produces:** `renew(source, destination, p12, bundle_id, team_id, days=365)`; command line
`profiles.py <destination>` writes `profiles/*.mobileprovision`, `certs/` and `configuration.json`.
- [ ] Failing test: a renewed profile expires in the future, has `K2GRAM0000.app.k2gram.ios`, group
  `group.app.k2gram.ios`, the certificate of the `.p12`, and `openssl smime -verify` can read it
- [ ] Implement, pass, commit

### Task 2: Locking and unlocking the app
**Files:** create `build-system/k2/app_lock.py`, `build-system/k2/test_app_lock.py`
**Produces:** `lock(source, destination, password)`, `unlock(source, destination, password)`.
AES-256-CBC with PBKDF2 (600000 rounds) through OpenSSL, then HMAC-SHA256 over the result.
- [ ] Failing tests: round trip; wrong password and changed file raise `BadLock` and leave no output file
- [ ] Implement, pass, commit

### Task 3: The cloud build
**Files:** create `.github/workflows/k2.yml`; delete upstream's `build.yml`; `Make.py`: `K2_NO_DSYMS` skips
debug files
- [ ] Tests job runs tasks 1 and 2 on the Mac
- [ ] Build job: free disk space, submodules, saved results, build with extensions off, lock, upload
- [ ] Set `K2_APP_KEY`, make `k2` the default branch, push, read the result
- [ ] Fix failures by cause until an encrypted app comes out. If space, memory or time runs out, follow the
  spec's order and stop for the owner before anything paid

### Task 4: Opening without app groups
**Files:** create `K2/Storage/Sources/K2Storage.swift`, `K2/Storage/BUILD`, `K2/Storage/Tests/main.swift`;
modify `AppDelegate.swift`, `PasscodeCore/Sources/Passcode.swift` and their `BUILD` files
**Produces:** `K2StorageChoice.choose(group: URL?, own: URL) -> K2StorageChoice` with `url` and `isShared`
- [ ] Failing test: a group folder is used when there is one; otherwise `<own>/K2Shared` with `isShared` false
- [ ] `AppDelegate` uses it instead of "Error 2"; the passcode store uses the app's own keychain group when
  there is no shared folder
- [ ] Build, commit

### Task 5: Hand over
- [ ] Unlock on the PC, check the app: right bundle ID, iPhone program present, no extensions, API ID is the
  placeholder
- [ ] Give the owner the `.ipa` and the steps for Mango Signer, with the "do not log in" note
