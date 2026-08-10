# Developing Mealory on macOS

Everything here was authored on a Windows machine with no Xcode, so **no line of this
project has ever been compiled.** Expect first-build errors — that is the cost of writing
without a compiler, not a sign anything is structurally wrong. §6 lists the most likely
ones with fixes.

Read §1–§5 once in order. After that, §7 onwards is reference.

**Shortcut worth knowing before you start:** you can get the compile errors *without*
setting any of this up. Trigger the CI workflow from the repository's Actions tab and it
builds and tests on a GitHub-hosted macOS runner, then lists every error in the run summary.
See §6.1.

**Contents**

1. [Prerequisites](#1-prerequisites)
2. [Getting the code](#2-getting-the-code)
3. [Generating the Xcode project](#3-generating-the-xcode-project)
4. [Running the app](#4-running-the-app)
5. [Running the tests](#5-running-the-tests)
6. [First-build troubleshooting](#6-first-build-troubleshooting)
7. [Day-to-day development](#7-day-to-day-development)
8. [Rules the code follows](#8-rules-the-code-follows)
9. [Running on a real iPhone](#9-running-on-a-real-iphone)
10. [Command cheat sheet](#10-command-cheat-sheet)
11. [Where to pick up next](#11-where-to-pick-up-next)

---

## 1. Prerequisites

### Xcode

Install **Xcode 26 or later** from the Mac App Store, or from
<https://developer.apple.com/download/all/> if you want a specific build. It is a large
download — start it before anything else.

Check the App Store listing for the minimum macOS version it requires and update macOS
first if needed.

Then, in Terminal:

```sh
xcode-select --install                 # command line tools
sudo xcodebuild -license accept        # accept the licence non-interactively
xcodebuild -version                    # confirm: should print Xcode 26.x
```

If you have more than one Xcode installed, point the tools at the right one:

```sh
sudo xcode-select -s /Applications/Xcode.app
```

Open Xcode once and let it install any additional components it asks for, plus an
**iOS 26 simulator runtime** (Xcode → Settings → Components).

### Homebrew

Skip if you already have it.

```sh
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

Follow the instructions it prints at the end about adding Homebrew to your `PATH`.

### XcodeGen

```sh
brew install xcodegen
```

Why this exists: the repo has **no `.xcodeproj`**. Hand-writing a `project.pbxproj` on a
machine without Xcode risks producing a file that will not open, or worse, one that opens
but misbehaves subtly. `project.yml` generates a guaranteed-valid project instead. It is a
bootstrap, not a dependency — see §3.

### Optional but pleasant

```sh
brew install xcbeautify    # makes xcodebuild output readable
```

---

## 2. Getting the code

### 2.1 An SSH key for this Mac

The repo lives at <https://github.com/zhaoyuan98/mealory>. The existing SSH key is on the
Windows machine and cannot be reused here, so make a new one. GitHub allows many keys per
account — it only forbids the *same* key on two different accounts.

```sh
ssh-keygen -t ed25519 -C "zhaoyuan98@mac" -f ~/.ssh/id_ed25519_zhaoyuan98
pbcopy < ~/.ssh/id_ed25519_zhaoyuan98.pub
```

Add the copied key at <https://github.com/settings/ssh/new> — **while logged in as
`zhaoyuan98`**, not any work account. Getting this wrong is the single most common failure
here; it produces `Permission to zhaoyuan98/mealory.git denied to <other-account>`.

Verify:

```sh
ssh -T git@github.com     # expect: Hi zhaoyuan98!
```

If that greets you as the wrong account, the key landed on the wrong one. Delete it there
and re-add it to `zhaoyuan98`.

**Only if this Mac also has a work GitHub account**, add a host alias so the two never
cross. Otherwise skip this.

```sh
cat >> ~/.ssh/config <<'EOF'

Host github-personal
    HostName github.com
    User git
    IdentityFile ~/.ssh/id_ed25519_zhaoyuan98
    IdentitiesOnly yes
EOF
```

With the alias, substitute `github-personal` for `github.com` in the clone URL below.

### 2.2 Clone

```sh
cd ~/Developer                      # or wherever you keep projects
git clone git@github.com:zhaoyuan98/mealory.git
cd mealory
```

### 2.3 Set the commit identity for this repo

**Do not skip this.** Git config is not stored in the repo, so a fresh clone falls back to
your global identity — which is likely a work address. Setting it per-repo keeps work and
personal commits apart without touching your global config.

```sh
git config user.name "zhaoyuan98"
git config user.email "zhaoyuan98@users.noreply.github.com"

git config user.email          # confirm
```

Use your real personal address instead of the `noreply` one if you would rather have it
public.

---

## 3. Generating the Xcode project

### Path A — XcodeGen (recommended)

From the repo root:

```sh
xcodegen generate
open Mealory.xcodeproj
```

`project.yml` encodes the configuration from [plan-phase-1-3.md §1](plan-phase-1-3.md):
iOS 26 deployment target, Swift 6 language mode, iPhone only, portrait only, generated
Info.plist, camera usage string, and both targets with a shared scheme.

Source folders are referenced as whole paths, so **new `.swift` files are picked up
automatically** — no project-file edit, and no `project.pbxproj` merge conflicts.

`.gitignore` excludes only per-user state *inside* a project (`xcuserdata`, breakpoints,
window layout), not the project itself — so you can commit `Mealory.xcodeproj` whenever you
like. Pick one habit:

- **Commit it once and drop XcodeGen** — `git add Mealory.xcodeproj`, then delete
  `project.yml`. Simplest day to day, and synchronised folder groups mean the committed
  project rarely needs touching again. Recommended once the build is green.
- **Keep regenerating** — leave the project uncommitted and run `xcodegen generate` after
  pulling changes to `project.yml`. Keeps generated files out of the repo, at the cost of
  one command after each clone.

### Path B — no extra tools

If you would rather not install XcodeGen:

1. Xcode → File → New → Project → iOS → App
2. Product Name `Mealory`, Interface **SwiftUI**, Language **Swift**, Storage **None**,
   Testing System **Swift Testing**
3. Create it **outside** this repo, then move the generated `Mealory.xcodeproj` into the
   repo root
4. Delete the two files Xcode's template generated inside the new project group
   (`ContentView.swift` and its own `MealoryApp.swift`) — this repo has its own in
   `Mealory/App/`
5. Drag the `Mealory/` and `MealoryTests/` folders from Finder into the project navigator,
   choosing **"Create folder references"**, and assign them to the app and test targets
   respectively
6. In Build Settings, set **iOS Deployment Target** to 26.0 and **Swift Language Version**
   to 6
7. In Info, add `NSCameraUsageDescription` — *"Mealory uses the camera to photograph your
   meals."* Without it the app crashes the moment the camera opens.

---

## 4. Running the app

### From Xcode

Pick an **iPhone / iOS 26** simulator in the scheme selector, then `⌘R`.

### From the command line

Find a simulator that actually exists on your machine rather than guessing at a name:

```sh
xcrun simctl list devices available | grep -i iphone
```

Then, substituting the name you found:

```sh
xcodebuild -project Mealory.xcodeproj -scheme Mealory \
  -destination 'platform=iOS Simulator,name=iPhone 17' build
```

Add `| xcbeautify` if you installed it.

### What you should see

Three tabs — **Journal**, **Insights**, **Discover**.

Journal starts empty with a prompt to log your first meal. The red camera button
bottom-right opens the capture flow, which presents the camera immediately. Take a photo and
you land on the confirm form: photo at the top, then rating, food, restaurant, cuisine, meal
type, date, tags, price, notes. Save, and the meal appears grouped under "Today".

Cancel the camera and you stay on the form with an empty photo slot — tap it to choose from
your library, or just save with no photo. Nothing on the form is mandatory.

Tap a card for the detail screen: full-size photo, every field, Edit and Delete. Editing can
replace or remove the photo. Long-press a card in the journal for a Delete shortcut.

Quit and relaunch — everything is still there, photos included. That is the point of
Phases 2 and 3.

### Simulator notes

**There is no camera on the Simulator.** The capture flow detects that and goes straight to
the form; use the photo slot to pick from the simulator's library. The camera path needs a
real device (§9).

**Add photos to the simulator's library** by dragging image files onto the simulator window.

**Populate the journal fast:** the ladybug menu at the top right of Journal (Debug builds
only) has **Seed sample meals** — six meals across several days, two of them sharing a
restaurant so the dedupe path gets exercised. It also has **Delete all meals**.

Seeded meals have no photos, so they show the grey placeholder. That is expected: seeding
writes records, not image files.

The asset names `sample-ramen`, `sample-toast`, `sample-tacos` and `sample-pizza` are used
by **SwiftUI Previews only**. Dropping JPEGs under those names into
`Mealory/Resources/Assets.xcassets` makes the Previews look real. The running app reads
from the photo store instead.

---

## 5. Running the tests

**Run the tests before you run the app.** They cover the store, dedupe, image derivatives,
EXIF parsing and the capture state machine with no UI involved, so they localise a problem
far faster than launching the app and poking at it.

### From Xcode

`⌘U`. Results appear in the test navigator (`⌘6`).

### From the command line

```sh
xcodebuild -project Mealory.xcodeproj -scheme Mealory \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```

Run one suite, or one case:

```sh
# one suite
xcodebuild test -project Mealory.xcodeproj -scheme Mealory \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -only-testing:MealoryTests/ExperienceRepositoryTests

# one case
xcodebuild test -project Mealory.xcodeproj -scheme Mealory \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -only-testing:MealoryTests/ExperienceRepositoryTests/createPersistsTheDraft
```

### What is covered

123 cases across 20 suites. Persistence tests use an in-memory `ModelContainer`, so they are
fast and cannot leak state between cases. Photo tests write to a unique temporary directory
per case and clean up after themselves — nothing lands in your real Application Support
folder.

| File | Covers |
|---|---|
| `ExperienceRepositoryTests` | CRUD, derived keys, blank→nil, rating validation, `updatedAt`, delete semantics, recent-foods-at-a-place |
| `RestaurantRepositoryTests` | Name-variant collapsing, 60 m proximity, chain branches, coordinate backfill, computed aggregates |
| `PhotoStoreTests` | Derivative sizes, EXIF actually stripped, orphan sweep, missing files, capture state machine |
| `ImageProcessingTests` | Downsampling, aspect ratio, never upscaling, thumbnail size ceiling |
| `ExifMetadataTests` | Date format, local-time reading, GPS hemispheres, out-of-range, Null Island |
| `ExperienceDraftSuggestionTests` | User edits never overwritten, including a deliberately cleared field |
| `MealTypeHeuristicTests` | Every clock boundary, and every minute of the day resolving |
| `StringNormalizationTests`, `UtilitiesTests` | Normalisation incl. CJK and full-width, tags, price locales, geo distance, date titles |

Views have no unit tests. Previews cover iteration; UI tests for the capture flow belong to
Phase 9.

---

## 6. First-build troubleshooting

Most likely causes of a compile error, roughly in order. All are API-shape guesses I could
not verify without a compiler — the surrounding logic is unaffected either way.

| Symptom | Where | Fix |
|---|---|---|
| `Tab(...)` unavailable | `App/RootView.swift` | Fall back to `TabView { TimelineView().tabItem { Label("Journal", systemImage: "book.closed") } … }` |
| `@Previewable` unknown | `StarRatingPicker`, `MealFormView` previews | Delete the `#Preview` block; nothing depends on it |
| `#Predicate` won't compile | `Repositories/*` | SwiftData's macro is fussy about captured values — assign the captured value to a plain `let` immediately before the predicate |
| `CFDictionary` cast errors | `Services/Photo/ImageProcessing.swift` | The `[CFString: Any]` → `CFDictionary` casts; try `as [CFString: Any] as CFDictionary` or build an `NSMutableDictionary` |
| `.photosPicker` not found | `Views/Capture/PhotoSourcePicker.swift` | Needs `import PhotosUI` (present) — check the argument labels against the SDK |
| `await #expect(throws:)` | `MealoryTests/PhotoStoreTests.swift` | Swift Testing's async throwing form; if it differs, use `do { … ; #expect(Bool(false)) } catch { … }` |
| `.background(_, in: .circle)` | `Views/Home/LogFoodButton.swift` | Use `.background(Circle().fill(Color.accentColor))` |
| `TextField(axis:)` / `lineLimit(3...8)` | `Views/Form/MealFormView.swift` | Replace with a plain `TextField`, or a `TextEditor` |
| `Button(_:systemImage:role:)` | Several views | Use `Button(role:) { … } label: { Label(…) }` |
| `@Test(arguments:)` tuple mismatch | Test files | Swap the tuple array for `zip(inputs, expected)` |
| `Color(.secondarySystemGroupedBackground)` | `TimelineCard`, `TagChip` | Add `import UIKit` |
| `ModelConfiguration(schema:isStoredInMemoryOnly:)` no such initialiser | `App/ModelContainerFactory.swift` | Use `ModelConfiguration(for: FoodExperience.self, Restaurant.self, isStoredInMemoryOnly: true)` instead |
| `CaptureModel()` in a `@State` default value | `Views/Capture/CaptureFlowView.swift` | It is `@MainActor`; if Swift 6 objects, mark its `init` `nonisolated` — it only assigns a value type |
| Crash the instant the camera opens | — | `NSCameraUsageDescription` missing from Info.plist (§3 Path B step 7) |
| `#Preview` crashes in the canvas | Previews using `PreviewData` | Previews build a real in-memory container; check the Preview device runs iOS 26 |

Two general notes:

- Fix the **test target** first. If the tests compile and pass, the model, repository, photo
  and utility layers are sound and any remaining errors are view-shaped.
- Swift 6 language mode is on deliberately. If concurrency errors pile up, the correct fix
  is almost always to pass a value type across the boundary rather than to add
  `@unchecked Sendable`. `@Model` objects are not `Sendable` and must not cross actors —
  that is what `ExperienceSnapshot` and `ExperienceDraft` exist for.

### 6.1 Let CI find the errors for you

There is a GitHub Actions workflow at
[`.github/workflows/ci.yml`](../.github/workflows/ci.yml) that builds and tests on a
GitHub-hosted macOS runner. **You do not need a Mac to get compile errors out of it** — push
to `main`, or trigger it manually from the Actions tab, and read the run summary.

On failure it writes a de-duplicated list of every `error:` line into the run summary, and
uploads the full `build.log` and `test.log` as artifacts. That list is the fastest thing to
hand back for fixing.

Two deliberate choices in it:

**It defaults the deployment target to iOS 18.0, not 26.0.** Nothing in the code today
actually needs iOS 26 — the target exists for Phase 4's Foundation Models work. Overriding
it means CI still compiles on runner images that lack the iOS 26 SDK, which is the
difference between useful feedback and a red X for environment reasons. Pass a different
value via the manual trigger's input once runners have Xcode 26. Note the trade: a green CI
run proves the code compiles, not that it compiles *against the iOS 26 SDK*.

**It does not run on every branch or pull request.** macOS runner minutes bill at 10x on
private repositories, so a full build and test run costs a noticeable slice of a free
allowance. Use the manual trigger while iterating.

---

## 7. Day-to-day development

### Adding a file

Just create it in the right folder. Synchronised folder groups pick it up with no project
edit. If you used XcodeGen and it does not appear, re-run `xcodegen generate`.

### Previews

Most views have a `#Preview`. Ones that need data use `PreviewData.container()`, which
builds an in-memory store seeded from `SampleData` — no disk, no simulator state.

`⌥⌘P` resumes a paused canvas.

### Resetting the store

The store is a real SQLite file in the app's container, so it survives a rebuild.

- In-app: ladybug menu → **Delete all meals**
- Delete the app: long-press its icon in the simulator, or
  `xcrun simctl uninstall booted com.zhaoyuan.mealory`
- Nuclear: `xcrun simctl erase all` (wipes every simulator)

### Inspecting what was actually written to disk

Useful for confirming the photo store is behaving:

```sh
open "$(xcrun simctl get_app_container booted com.zhaoyuan.mealory data)/Library/Application Support"
```

You should see `default.store` (SwiftData) and a `MealoryPhotos/` folder of UUID-named
JPEGs.

### Orphaned photo files

Deleting a meal leaves its photo file behind on purpose — record and file are two separate
stores, and a combined delete can half-fail. `PhotoMaintenance.sweepOrphans` reconciles them
at launch and logs how many it removed. So a file lingering until the next launch is correct
behaviour, not a leak.

### Committing

```sh
git add -A
git commit -m "Add nearby restaurant suggestions"
git push
```

Messages are plain capitalised imperative sentences — no `feat:` or ticket prefixes.

---

## 8. Rules the code follows

Worth knowing before you extend it, because each of these is load-bearing somewhere.

**Views never write to the store.** Everything goes through `ExperienceRepository` or
`RestaurantRepository`. That is where `updatedAt`, `foodNameKey`, `tagsKey`, tag
de-duplication and restaurant resolution live. Bypassing it silently breaks invariants.

**Logic operates on `ExperienceSnapshot` / `ExperienceDraft`, not on `@Model` objects.**
This is what will let Phase 6 aggregation and Phase 7 scoring be pure, synchronous,
instantly-testable functions. `Domain/` imports neither SwiftUI nor SwiftData — keep it that
way.

**Time is injected, never read.** Recency, novelty and meal-type inference all take `now` as
a parameter. Calling `Date()` inside that logic makes it untestable.

**The dirty-field set is not optional.** `ExperienceDraft.userEditedFields` and
`applyingSuggestions(from:)` are already written and tested, four milestones before there is
any AI to feed them. When you wire the analyzer at Phase 4, route suggestions through that
function. It is what stops a result arriving at t=9s from silently overwriting a correction
the user made at t=8s — the exact mechanism by which spec §5's promise gets broken.

**CloudKit's constraints apply now.** Every non-optional property has a default, there are
no `@Attribute(.unique)` anywhere, and every relationship is optional with an inverse. Break
any of those and Phase 8 becomes a migration of live personal data instead of a
configuration change.

**Analysis runs alongside the user, never in front of them.** Rating and Save are live from
the moment the shutter fires. Save awaits any pending photo encode so it cannot race and
drop the image, but it never blocks typing. Keep that shape when analysis joins the flow.

---

## 9. Running on a real iPhone

A device is needed to exercise the camera at all, and it is the only honest way to judge
whether the capture flow really lands inside the 10–15 second target.

1. Connect the iPhone, trust the Mac
2. On the phone: Settings → Privacy & Security → **Developer Mode** → on, then reboot
3. Xcode → project → target **Mealory** → Signing & Capabilities → check **Automatically
   manage signing** and pick your personal team
4. If the bundle ID `com.zhaoyuan.mealory` is taken, append something — e.g.
   `com.zhaoyuan.mealory.dev`
5. Select the device in the scheme selector and `⌘R`
6. First launch will be blocked: on the phone, Settings → General → VPN & Device Management
   → trust your developer certificate

**Free personal team caveat:** builds expire after 7 days and need re-installing. Fine for
personal use, mildly annoying.

**CloudKit (Phase 8) requires a paid Apple Developer account** — $99/year. A free personal
team cannot enable iCloud entitlements at all. Worth confirming your account status before
planning that phase, since it gates it entirely.

---

## 10. Command cheat sheet

```sh
# project
xcodegen generate                                  # regenerate the Xcode project
open Mealory.xcodeproj

# simulators
xcrun simctl list devices available | grep -i iphone
xcrun simctl erase all                             # wipe all simulator state

# build and test
xcodebuild -project Mealory.xcodeproj -scheme Mealory \
  -destination 'platform=iOS Simulator,name=iPhone 17' build
xcodebuild -project Mealory.xcodeproj -scheme Mealory \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
xcodebuild ... test -only-testing:MealoryTests/RestaurantRepositoryTests

# app data
xcrun simctl uninstall booted com.zhaoyuan.mealory
xcrun simctl get_app_container booted com.zhaoyuan.mealory data

# git
ssh -T git@github.com                              # confirm the account
git config user.email                              # confirm commit identity
```

Xcode keys: `⌘R` run · `⌘U` test · `⌘B` build · `⌘6` test navigator · `⇧⌘K` clean ·
`⌥⌘P` resume preview

---

## 11. Where to pick up next

M0 through M4 are written — **spec Phases 1, 2 and 3 complete**, the entire scope of
[plan-phase-1-3.md](plan-phase-1-3.md).

**Immediate task: get it compiling.** Fix the test target first, then the app target. That
work also tells you which of my API guesses were wrong, which makes everything afterwards
more reliable.

**Then Phase 4 — AI analysis** behind the existing `FoodAnalyzer` protocol: mock
implementation first, then a real provider. It needs its own plan document; §2 and §9 of the
current plan are the starting points.

Two things to establish on the Mac first, because both change the analyzer's design and
neither could be checked from Windows:

1. **Does the current Foundation Models SDK accept image input, or text only?** Text-only
   means a two-stage pipeline: Vision's `ClassifyImageRequest` produces labels on-device,
   then the model turns those labels plus the clock plus the restaurant name into a
   structured result.
2. **Is the on-device pipeline fast enough** to sit inside the 10–15 second budget behind a
   ~3 second timeout?

And one product note carried over from the plan, worth more than any model choice: the
strongest predictor of what you are eating is **what you have eaten at this restaurant
before**. `ExperienceRepository.recentFoodNames(at:)` already provides it. Treat it as a
first-class suggestion source alongside the AI, not a fallback — it is free, offline, needs
no model, and gets better the more the app is used.
