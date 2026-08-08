# Bootstrapping on the Mac

Every Swift file here was written on Windows, so **none of it has ever been compiled.**
Expect a handful of build errors on the first run — that is the cost of authoring
without a compiler, not a sign anything is structurally wrong.

## 1. Generate the Xcode project

There is no `.xcodeproj` in the repo, because hand-writing one blind risks a file
Xcode refuses to open. Pick either path.

### Path A — XcodeGen (recommended)

```sh
brew install xcodegen
cd Mealory
xcodegen generate
open Mealory.xcodeproj
```

`project.yml` encodes the configuration from
[plan-phase-1-3.md §1](plan-phase-1-3.md): iOS 26 target, Swift 6 language mode,
iPhone-only, portrait-only, generated Info.plist.

Once generated, you can commit `Mealory.xcodeproj` and stop using XcodeGen — it is
a bootstrap, not a dependency.

### Path B — no extra tools

1. Xcode → File → New → Project → iOS → App
2. Product Name `Mealory`, Interface SwiftUI, Language Swift, Storage **None**,
   Testing System **Swift Testing**
3. Create it **outside** this repo, then move the generated `Mealory.xcodeproj`
   into the repo root
4. Delete the template's `ContentView.swift` and `MealoryApp.swift`
5. Drag the `Mealory/` and `MealoryTests/` folders into the project, choosing
   **"Create folder references"** — Xcode 16+ synchronised folder groups mean new
   files on disk appear in the target with no project-file edit
6. Set the deployment target to 26.0 and Swift Language Version to 6

## 2. Build and run

```sh
xcodebuild -scheme Mealory -destination 'platform=iOS Simulator,name=iPhone 17' build
xcodebuild -scheme Mealory -destination 'platform=iOS Simulator,name=iPhone 17' test
```

Or just press ⌘R in Xcode.

## 3. What you should see

Three tabs — Journal, Insights, Discover.

Journal starts **empty**, with a prompt to log the first meal. The red camera button
bottom-right opens the capture flow, which presents the camera straight away. Take a
photo and you land on the confirm form: photo at the top, then rating, food, restaurant,
cuisine, meal type, date, tags, price and notes. Save, and the meal appears in the
journal grouped under "Today".

Cancel the camera instead and you stay on the form with an empty photo slot — tap it to
choose from the library, or just save without a photo. Nothing is mandatory.

Tap a card for the detail screen: full-size photo, all the fields, Edit and Delete.
Editing can replace or remove the photo. Long-press a card in the journal for a Delete
shortcut.

Everything survives an app restart, photos included.

**On the Simulator there is no camera.** The flow detects that and goes straight to the
form; use the photo slot to pick from the simulator's built-in photo library. Test on a
device to exercise the camera path.

**Fastest way to populate it:** the ladybug menu top-right (Debug builds only) has
**Seed sample meals** — six meals across several days, two sharing a restaurant so
dedupe gets exercised. Seeded meals have no photos, so they show the grey placeholder.

`sample-ramen`, `sample-toast`, `sample-tacos` and `sample-pizza` in
`Mealory/Resources/Assets.xcassets` are referenced by SwiftUI Previews only. Adding
JPEGs under those names makes the Previews look real; the running app uses the photo
store instead.

## 4. Expected first-run friction

Most likely causes of a build error, in rough order of likelihood:

- `Tab(...)` in `RootView` — the iOS 18+ `TabView` syntax. If it complains, fall back
  to `.tabItem { Label(...) }`.
- `@Previewable @State` in `StarRatingPicker` and `MealFormView` previews — iOS 18+.
  Delete the preview if it fights you; it is not load-bearing.
- `#Predicate` in the repositories — SwiftData's macro is fussy about captured values.
- `CGImageSourceCreateThumbnailAtIndex` option keys in `ImageProcessing` — the
  `[CFString: Any]` dictionary casts to `CFDictionary` are the fiddly part.
- `.photosPicker(isPresented:selection:matching:)` in `PhotoSourcePicker`.
- `await #expect(throws:)` in the photo tests — Swift Testing's async throwing form.
- `.background(Color.accentColor, in: .circle)` in `LogFoodButton` — shorthand shape
  syntax. Fall back to `.background(Circle().fill(Color.accentColor))`.
- `TextField(..., axis: .vertical)` with `lineLimit(3...8)` in `MealFormView`.
- `Button("...", systemImage:, role:)` — the label+role initialiser is recent.
- `@Test(arguments:)` tuple destructuring in the Swift Testing files.
- `Color(.secondarySystemGroupedBackground)` needs UIKit in scope; `import SwiftUI`
  should be enough, but `import UIKit` if not.

Run the tests first (`⌘U`) — they cover the persistence and dedupe logic without any UI,
so they will tell you whether the model layer is sound before you go hunting through
view code.

## 5. Signing

Free personal team is sufficient for everything through Phase 7. Set your team in
Signing & Capabilities; the bundle ID `com.zhaoyuan.mealory` may need a suffix if
it collides.

CloudKit (Phase 8) requires a **paid** Apple Developer account — a free personal team
cannot enable iCloud entitlements. Worth confirming before planning that phase.

## 6. Where to pick up

M0 through M4 are written — **spec Phases 1, 2 and 3 complete**, which is the entire
scope of [plan-phase-1-3.md](plan-phase-1-3.md). Next is **Phase 4 — AI analysis** behind
the `FoodAnalyzer` protocol, mock first, then a real provider. That needs a new plan
document; §2 and §9 of the existing one are the starting points.

Before Phase 4, two things are worth checking on the Mac, because they change the
analyzer design and neither could be verified from Windows:

1. Whether the current Foundation Models SDK accepts **image** input or text only
   (plan §2). Text-only means Vision produces labels first and the model structures them.
2. That the on-device pipeline is fast enough to sit inside the 10–15 second budget with
   a ~3 second timeout in front of it (plan §9).

Two things to keep in mind while continuing:

The CloudKit schema rules in §4.4 apply from the very first model, five phases before
sync exists — defaults on every non-optional property, no `@Attribute(.unique)`, every
relationship optional with an inverse. Retrofitting them later means migrating live
personal data.

The dirty-field logic in `ExperienceDraft` and `applyingSuggestions(from:)` is already
written and tested, four milestones before there is any AI to feed it. Do not bypass it
when wiring the analyzer at Phase 4 — it is what stops a late-arriving suggestion from
silently overwriting a correction the user just made.
