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
cd FoodMemory
xcodegen generate
open FoodMemory.xcodeproj
```

`project.yml` encodes the configuration from
[plan-phase-1-3.md §1](plan-phase-1-3.md): iOS 26 target, Swift 6 language mode,
iPhone-only, portrait-only, generated Info.plist.

Once generated, you can commit `FoodMemory.xcodeproj` and stop using XcodeGen — it is
a bootstrap, not a dependency.

### Path B — no extra tools

1. Xcode → File → New → Project → iOS → App
2. Product Name `FoodMemory`, Interface SwiftUI, Language Swift, Storage **None**,
   Testing System **Swift Testing**
3. Create it **outside** this repo, then move the generated `FoodMemory.xcodeproj`
   into the repo root
4. Delete the template's `ContentView.swift` and `FoodMemoryApp.swift`
5. Drag the `FoodMemory/` and `FoodMemoryTests/` folders into the project, choosing
   **"Create folder references"** — Xcode 16+ synchronised folder groups mean new
   files on disk appear in the target with no project-file edit
6. Set the deployment target to 26.0 and Swift Language Version to 6

## 2. Build and run

```sh
xcodebuild -scheme FoodMemory -destination 'platform=iOS Simulator,name=iPhone 17' build
xcodebuild -scheme FoodMemory -destination 'platform=iOS Simulator,name=iPhone 17' test
```

Or just press ⌘R in Xcode.

## 3. What you should see

Three tabs — Journal, Insights, Discover.

Journal shows five sample meals grouped under "Today" / "Yesterday" / a date, each a
rounded card with a large photo area, name, restaurant, time and stars. A red circular
camera button floats bottom-right and opens a stub sheet. Tapping a card pushes a
detail screen.

**Photos will be grey placeholders.** Binary image assets could not be authored
here. To judge the real thing — which is the entire point of M0 — drop five JPEGs into
`FoodMemory/Resources/Assets.xcassets` named:

```
sample-ramen   sample-toast   sample-tacos   sample-pizza
```

(The third sample meal deliberately has no photo, to exercise the empty state.)

## 4. Expected first-run friction

Most likely causes of a build error, in rough order of likelihood:

- `Tab(...)` in `RootView` — the iOS 18+ `TabView` syntax. If it complains, fall back
  to `.tabItem { Label(...) }`.
- `.background(Color.accentColor, in: .circle)` in `LogFoodButton` — shorthand shape
  syntax. Fall back to `.background(Circle().fill(Color.accentColor))`.
- `@Test(arguments:)` tuple destructuring in the Swift Testing files.
- `Color(.secondarySystemGroupedBackground)` needs UIKit in scope; `import SwiftUI`
  should be enough, but `import UIKit` if not.

## 5. Signing

Free personal team is sufficient for everything through Phase 7. Set your team in
Signing & Capabilities; the bundle ID `com.zhaoyuan.foodmemory` may need a suffix if
it collides.

CloudKit (Phase 8) requires a **paid** Apple Developer account — a free personal team
cannot enable iCloud entitlements. Worth confirming before planning that phase.

## 6. Where to pick up

M0 is done. Next is **M1 — persistence**: `SchemaV1`, the two `@Model` types,
`ModelContainer` wiring, `ExperienceRepository`, and swapping `SampleData` for
`@Query`. See [plan-phase-1-3.md §14](plan-phase-1-3.md).

The CloudKit schema rules in §4.4 apply from the very first model, five phases before
sync exists — defaults on every non-optional property, no `@Attribute(.unique)`, every
relationship optional with an inverse. Retrofitting them later means migrating live
personal data.
