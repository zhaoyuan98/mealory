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
bottom-right opens a form: rating first, then food, restaurant, cuisine, meal type,
date, tags, price and notes. Save, and the meal appears in the journal grouped under
"Today". Tap it for the detail screen, where Edit and Delete both work. Long-press a
card in the journal for a Delete shortcut.

**Fastest way to see it properly:** the ladybug menu top-right (Debug builds only) has
**Seed sample meals**, which inserts six meals across several days. Two of them share a
restaurant, so it also exercises dedupe.

Everything survives an app restart. That is the point of this milestone.

**Photos will be grey placeholders** — no camera until M4, and binary image assets
could not be authored on Windows. To see the journal as a photo journal, drop JPEGs
into `Mealory/Resources/Assets.xcassets` named:

```
sample-ramen   sample-toast   sample-tacos   sample-pizza
```

Those names are used by SwiftUI Previews only. Seeded meals have no photo, because the
store has nowhere to put one until M3.

## 4. Expected first-run friction

Most likely causes of a build error, in rough order of likelihood:

- `Tab(...)` in `RootView` — the iOS 18+ `TabView` syntax. If it complains, fall back
  to `.tabItem { Label(...) }`.
- `@Previewable @State` in `StarRatingPicker` and `MealFormView` previews — iOS 18+.
  Delete the preview if it fights you; it is not load-bearing.
- `#Predicate` in the repositories — SwiftData's macro is fussy about captured values.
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

M0, M1 and M2 are written — spec Phase 1 and Phase 2 complete. Next is **M3 — photos**:
`PhotoStore` and `FilePhotoStore`, image resizing, EXIF read-then-strip, and the
`PhotosPicker` import path before the camera. See
[plan-phase-1-3.md §7 and §14](plan-phase-1-3.md).

Two things to keep in mind while continuing:

The CloudKit schema rules in §4.4 apply from the very first model, five phases before
sync exists — defaults on every non-optional property, no `@Attribute(.unique)`, every
relationship optional with an inverse. Retrofitting them later means migrating live
personal data.

The dirty-field logic in `ExperienceDraft` and `applyingSuggestions(from:)` is already
written and tested, four milestones before there is any AI to feed it. Do not bypass it
when wiring the analyzer at Phase 4 — it is what stops a late-arriving suggestion from
silently overwriting a correction the user just made.
