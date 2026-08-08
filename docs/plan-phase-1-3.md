# Technical Implementation Plan — Phases 1–3

Scope: everything needed to get from an empty Xcode project to *"take a photo of a
meal, correct what the app got wrong, save it, see it in a photo journal, edit and
delete it"* — with no AI, no location, and no cloud sync yet.

Phases 4–9 are referenced only where a Phase 1–3 decision would otherwise paint us
into a corner. Companion document: [spec.md](spec.md).

---

## 0. Decisions summary

The table is the plan in one screen. Rationale follows in the numbered sections.

| # | Decision | Choice | Alternative rejected |
|---|---|---|---|
| 1 | Deployment target | **iOS 26.0** | iOS 18.0 (loses on-device LLM path) |
| 2 | Architecture | **MV + repositories for writes** | MVVM everywhere (fights `@Query`) |
| 3 | `Food` entity | **Not modelled** — normalised string key | Full entity + dedupe machinery |
| 4 | `Tag` entity | **Not modelled** — `[String]` on experience | Join table |
| 5 | `Restaurant` aggregates | **Computed, not stored** | Stored counters that drift |
| 6 | CloudKit constraints | **Honoured from day one** | Retrofit at Phase 8 (painful migration) |
| 7 | Photo storage | **App-owned files + inline thumbnail** | Photo library asset IDs (unstable) |
| 8 | Camera | **`UIImagePickerController` wrapper** | Custom `AVCaptureSession` (Phase 9) |
| 9 | Analyzer input | **`FoodImage` value type, not `UIImage`** | `UIImage` (not `Sendable`) |
| 10 | Analyzer signature | **Adds an `AnalysisContext`** | Image-only (throws away the best signal) |
| 11 | Scoring / aggregation | **Pure functions over snapshots** | Logic over `@Model` objects |
| 12 | Test framework | **Swift Testing** | XCTest |
| 13 | Third-party deps | **Zero** | — |

---

## 1. Recommended Xcode project configuration

| Setting | Value | Note |
|---|---|---|
| Xcode | 26.x | Must match the iOS 26 SDK |
| Template | iOS → App | — |
| Product Name | `Mealory` | — |
| Organization Identifier | `com.zhaoyuan` | Bundle ID `com.zhaoyuan.mealory` |
| Interface | SwiftUI | — |
| Language | Swift | — |
| Storage | **None** | Wire SwiftData by hand; the template's boilerplate is noise |
| Testing System | **Swift Testing** | — |
| Include Tests | Yes | — |
| Host in CloudKit | **No** | Deliberately deferred to Phase 8 |

**Build settings to change from the template defaults**

- `SWIFT_VERSION` = 6.0, **Swift 6 language mode on**. See §11 for why this is worth
  the early friction.
- `IPHONEOS_DEPLOYMENT_TARGET` = 26.0
- `TARGETED_DEVICE_FAMILY` = 1 (iPhone only). iPad support is a real design cost —
  a photo journal wants a different grid on a 13" screen — and it is not in the spec.
- `SUPPORTED_ORIENTATIONS` = Portrait only. A capture flow does not benefit from
  landscape; allowing it doubles the layout work.
- `ENABLE_USER_SCRIPT_SANDBOXING` = Yes (default; leave it).
- **Use synchronized folder groups** (the Xcode 16+ default for new projects): the
  project references a *folder*, so any `.swift` file added on disk appears in the
  target automatically with no `.pbxproj` edit. This matters a lot here — it means
  source files can be authored on a non-Mac machine and picked up on the Mac
  without project-file surgery or merge conflicts in `project.pbxproj`.

**Info.plist usage strings** — add only when the phase needs them, because iOS
rejects a build that requests a permission it never uses:

- Phase 3: `NSCameraUsageDescription` — *"Mealory uses the camera to photograph your meals."*
- Phase 5: `NSLocationWhenInUseUsageDescription` — *"Mealory uses your location to suggest the restaurant you're at."*
- Not needed: `NSPhotoLibraryUsageDescription`. SwiftUI's `PhotosPicker` runs
  out-of-process and requires no permission at all — a genuine privacy win, and a
  reason to prefer it over the older library picker.

---

## 2. Minimum iOS deployment target

**Recommendation: iOS 26.0.**

Reasoning:

- **SwiftData maturity.** SwiftData in iOS 17 had enough correctness bugs
  (relationship faults, predicate crashes, migration failures) that shipping on it
  costs real days. iOS 18 fixed most; 26 is where it is genuinely boring. Boring is
  what we want from the persistence layer.
- **Foundation Models framework.** iOS 26 exposes Apple's on-device LLM with guided
  generation. For this app that is close to a perfect fit for the *Understand* step:
  free, private, offline, no API key, no backend — exactly the four properties the
  spec asks for in §10 and §11. Dropping to iOS 18 removes this option entirely and
  pushes us toward a cloud provider.
- This is a personal app. The usual reason to support older iOS — market reach —
  does not apply. You control the only device that matters.

**Risk if you later want App Store distribution:** an iOS 26 floor in 2026 excludes
a meaningful share of active iPhones. Revisit only if distribution becomes a goal;
the cost of lowering the floor later is confined to the analyzer layer, which is
already behind a protocol.

**One thing to verify on the Mac before Phase 4** (not Phase 1–3, so it does not
block us): whether the current Foundation Models SDK accepts **image** input, or
text only. I am not certain, and it changes the analyzer pipeline:

- *If images are supported* → single call: image → structured `FoodAnalysis`.
- *If text only* → two stages: Vision `ClassifyImageRequest` produces labels
  on-device, then the LLM turns `["noodle soup", "pork", "egg"] + "7:20pm" +
  "Ichiran Ramen"` into `{food: "Tonkotsu Ramen", cuisine: "Japanese", mealType:
  "dinner"}`.

The design in §9 works either way, so this uncertainty is cheap to carry.

---

## 3. SwiftUI architecture

**Choice: MV (Model–View) with a thin repository layer for mutations.**

SwiftData is designed to be consumed directly from views. `@Query` gives automatic,
efficient, animated view updates driven by the store itself. Wrapping it in a
`@Published var experiences: [FoodExperience]` inside a view model means
re-implementing change tracking that already works, and it is a well-known source
of stale-list bugs in SwiftData apps. So:

- **Reads** happen in views via `@Query`, with sort and predicate declared inline.
- **Writes** go through a repository (§5). Views never call
  `modelContext.insert/delete` directly. This is what makes "creation", "editing"
  and "persistence" testable per spec §16, and it is where invariants live
  (`updatedAt`, key normalisation, restaurant find-or-create).
- **`@Observable` state objects** appear only where there is genuine transient
  state that outlives a single view body. In Phases 1–3 there is exactly one:
  `CaptureModel` (§8), which owns a small state machine. That is a view model
  earning its place rather than being applied by policy.

**Tension with the spec worth naming:** §13 asks for a `Repositories/` folder, which
in its strict form means views never touch the store and all reads flow through the
repository too. I am deliberately doing the hybrid — `@Query` for list reads,
repository for everything else — because the strict form throws away SwiftData's
best feature. If you would rather have the strict boundary, say so; the cost is
manual refresh plumbing on every screen.

**Concurrency shape:** views are `@MainActor` (SwiftUI already is). The
`ModelContainer` lives on the main actor for Phases 1–3 — the data volumes involved
(§4) do not justify a background `ModelActor`. Services that do real work off the
main thread (analysis, place lookup, image encoding) are `actor`s or use
`Task.detached`, and they exchange **value types only** — never `@Model` objects,
which are not `Sendable` and must not cross actor boundaries.

---

## 4. SwiftData schema

### 4.1 Sizing — the number that justifies "don't normalise"

Three meals a day for ten years is **~11,000 records**. Aggregating 11k value-type
structs in memory is single-digit milliseconds. Every normalisation argument below
is decided against by this number: we do not need join tables, stored counters, or
indexed lookup entities to make Insights fast. If the dataset were 10 million rows
the answers would invert.

### 4.2 Entities: two, not four

The spec lists `FoodExperience`, `Restaurant`, `Food`, `Tag`. I recommend modelling
**only the first two**, and here is the reasoning for each omission.

**`Restaurant` — keep as an entity.** It earns it: it has real-world identity, it is
revisited, it is corrected once and should stay corrected, it carries its own
metadata (address, coordinate), and "my favourite restaurants" is a first-class
product feature. A to-one relationship from experience to restaurant is the right
model.

**`Food` — do not model it (yet).** A "Food" in this app is a name plus a category
plus a cuisine. Promoting it to an entity immediately forces a dedupe problem:
*"Tonkotsu Ramen"*, *"tonkotsu ramen"*, *"Ramen"* and *"豚骨ラーメン"* are the same
food to a human and four rows to a database. Solving that well is a genuine project;
solving it badly produces a junk drawer of near-duplicate rows that makes Insights
*worse*, not better.

What we actually need from `Food` is grouping — "show me all my ramen meals",
"average rating for ramen". That is achievable with a normalised string:

```
foodName    = "Tonkotsu Ramen"     // what the user sees, preserved exactly
foodNameKey = "tonkotsu ramen"     // lowercased, trimmed, diacritic-folded, whitespace-collapsed
```

Group by `foodNameKey`. Zero extra entities, no dedupe UI, no migration.

*Accepted cost:* correcting one meal's cuisine does not propagate to other meals of
the same food. I think that is acceptable and arguably more truthful — the same dish
at two restaurants really can differ. *Promotion path:* if Phase 6/7 shows we need
canonical food records, adding a `Food` entity plus a backfill that groups by
`foodNameKey` is purely additive. We will have lost nothing by waiting.

**`Tag` — do not model it.** Store `tags: [String]` directly. Same reasoning, weaker
counter-argument: SwiftData's predicate support for `contains` on a stored array is
limited, so tag *filtering* has to happen in memory. At 11k records that is fine.
A `tagsKey: String` (`"|ramen|spicy|late night|"`) is also stored so a cheap
`contains("|ramen|")` predicate works when we do want a store-level filter.

### 4.3 Sketch

Illustrative, not final code — types and annotations are what matter here.

```swift
@Model final class FoodExperience {
    var id: UUID = UUID()
    var timestamp: Date = Date()        // when the meal happened
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    var foodName: String = ""
    var foodNameKey: String = ""        // normalised; see 4.2
    var category: String?               // "Noodles"
    var cuisine: String?                // "Japanese"
    var mealTypeRaw: String?            // MealType.rawValue

    var rating: Int?                    // 1...5; nil means "not rated", not zero
    var feedback: String?

    var priceMinorUnits: Int?           // 1250 == $12.50 — integer money, never Double
    var currencyCode: String?           // "USD"

    var latitude: Double?
    var longitude: Double?

    var photoFileName: String?          // UUID.jpg in the photo store
    var thumbnailData: Data?            // ~30 KB, inline; see §7

    var tags: [String] = []
    var tagsKey: String = ""

    var analysisStateRaw: String = "none"
    var analysisProviderID: String?     // provenance: which analyzer produced this
    var analysisConfidence: Double?
    var userEditedFieldsRaw: String = "" // which fields the human overrode

    var restaurant: Restaurant?
}

@Model final class Restaurant {
    var id: UUID = UUID()
    var name: String = ""
    var nameKey: String = ""
    var address: String?
    var latitude: Double?
    var longitude: Double?
    var cuisine: String?
    var mapItemIdentifier: String?      // for re-resolving against MapKit later

    @Relationship(deleteRule: .nullify, inverse: \FoodExperience.restaurant)
    var experiences: [FoodExperience]? = []

    // Derived, never stored — see 4.5
    var visitCount: Int { experiences?.count ?? 0 }
    var averageRating: Double? { /* mean of non-nil ratings */ }
}
```

**Trimmed when this was actually built (M1):** the sketch above listed
`analysisStateRaw`, `analysisProviderID`, `analysisConfidence` and
`userEditedFieldsRaw`. None shipped. The first three describe the output of code that
does not exist yet, so their shape is a guess; the fourth is a property of the draft
during editing, not of a saved record. They arrive as an additive migration stage in
Phase 4 — which is exactly what §4.7 exists to make cheap, and getting one real
migration under our belt at Phase 4 with a handful of test records beats discovering
migration friction at Phase 8 with years of personal data in the store.

`photoFileName` and `thumbnailData` *did* ship, unused, because their shape is already
settled by §7 and two nullable columns cost nothing.

### 4.4 CloudKit constraints, honoured now

CloudKit sync is Phase 8, but its schema rules must be obeyed **from the first
model**, because retrofitting them means a migration of live personal data:

1. Every non-optional property has a **default value**.
2. **No `@Attribute(.unique)`** anywhere — CloudKit does not support unique
   constraints. Restaurant dedupe therefore happens in code (§5), not the schema.
3. Every relationship is **optional** and has an explicit **inverse** — including
   to-many, hence `[FoodExperience]?` rather than `[FoodExperience]`.
4. No `@Attribute(.externalStorage)` in the initial schema (see §7).

This is the highest-leverage item in the whole plan: cheap now, expensive later.

### 4.5 Stored vs derived aggregates — a deviation from spec §6

Spec §6 lists `visit count` and `average rating` as `Restaurant` *fields*. I
recommend **computing them instead of storing them.**

Stored aggregates must be invalidated on every experience insert, rating edit,
restaurant reassignment and delete. Miss one path and the number is silently wrong
forever — and "silently wrong forever" is the worst failure mode for an app whose
entire value proposition is being a trustworthy long-term record. Computing from the
relationship cannot drift.

If Insights ever gets slow, denormalise then, with recomputation owned by the
repository (single write path, so it is actually enforceable).

### 4.6 Enums as raw strings

`MealType`, `AnalysisState` etc. are stored as `String` with computed enum
accessors, not as Codable enums. Two reasons: adding a case later cannot fail to
decode old records, and an unknown value coming out of an AI provider degrades to
"unrecognised" instead of throwing.

### 4.7 Versioned schema from day one

Wrap the models in a `VersionedSchema` (`SchemaV1`) and register a
`SchemaMigrationPlan` immediately, even with zero migration stages. Phases 4, 5 and
8 all add fields; having the versioning scaffold already in place turns each of
those into a small additive stage instead of a refactor.

---

## 5. Repository layer

Two repositories, each a plain `struct` holding a `ModelContext`:

```swift
@MainActor struct ExperienceRepository {
    let context: ModelContext

    func create(_ draft: ExperienceDraft) throws -> FoodExperience
    func update(_ experience: FoodExperience, with draft: ExperienceDraft) throws
    func delete(_ experience: FoodExperience) throws
    func experience(id: UUID) throws -> FoodExperience?
}

@MainActor struct RestaurantRepository {
    let context: ModelContext

    /// Dedupe by normalised name + ~50 m proximity. Replaces the unique
    /// constraint we cannot have under CloudKit (§4.4).
    func findOrCreate(name: String, coordinate: Coordinate?, address: String?) throws -> Restaurant
    func delete(_ restaurant: Restaurant) throws   // nullifies, never cascades
}
```

**`ExperienceDraft`** is a plain `Codable` value type mirroring the editable fields.
It is the single currency between the capture flow, the edit form, the AI layer and
the repository. Benefits: the capture screen holds a draft rather than a
half-constructed `@Model` (nothing is persisted until Save); the same form code
drives create and edit; and the repository's invariants —
`updatedAt`, `foodNameKey`, `tagsKey`, restaurant resolution — have exactly one
place to live.

---

## 6. Folder structure

Follows spec §13, with two additions:

```
Mealory/
├── App/                    MealoryApp, RootView, ModelContainer setup
├── Models/                 @Model types, SchemaV1, migration plan
├── Domain/                 ← ADDED. Pure value types, zero framework imports:
│                             ExperienceDraft, FoodAnalysis, FoodCandidate,
│                             PlaceCandidate, MealType, Coordinate
├── Views/
│   ├── Home/               TimelineView, TimelineRow, LogFoodButton
│   ├── Capture/            CaptureFlowView, CameraPicker, ConfirmView, RatingControl
│   ├── Detail/             ExperienceDetailView
│   ├── Form/               ← ADDED at M2. MealFormView, shared by create and edit
│   │                         so the two cannot drift apart
│   ├── Insights/           (Phase 6 — placeholder in Phase 1)
│   ├── Recommendations/    (Phase 7 — placeholder in Phase 1)
│   └── Shared/             PhotoThumbnail, StarRatingView, EmptyStateView
├── Services/
│   ├── FoodAnalyzer/       protocol + Mock, Heuristic, Vision, Remote (Phase 4)
│   ├── Location/           LocationProvider protocol + CoreLocation impl (Phase 5)
│   ├── Restaurant/         PlaceProvider protocol + MapKit impl (Phase 5)
│   └── Photo/              PhotoStore protocol + FilePhotoStore (Phase 3)
├── Repositories/           ExperienceRepository, RestaurantRepository
├── Recommendation/         pure scoring (Phase 7)
├── Insights/               ← ADDED. Pure aggregation (Phase 6); spec placed
│                             analytics logic nowhere, and it must not live in views
├── Utilities/              String normalisation, Date formatting, image resizing
└── Resources/              Assets, sample images, Info.plist
MealoryTests/            mirrors the above
```

`Domain/` is the load-bearing addition. Keeping pure value types in a folder that
imports neither SwiftUI nor SwiftData is what makes §11's test strategy possible —
it is a structural guarantee, not a convention.

---

## 7. Camera & photo architecture

### 7.1 Where the bytes live

| Option | Verdict |
|---|---|
| **A.** `@Attribute(.externalStorage) var photo: Data` | Simple, but bloats the store, and `externalStorage` + CloudKit has a rough history. |
| **B.** Keep the asset in Photos, store `PHAsset.localIdentifier` | Tempting — free iCloud Photos sync, no duplication. **Rejected:** `localIdentifier` is not stable across devices or restores, and the user can delete the photo out from under the record. For an app whose whole point is a durable ten-year archive, a dangling reference is a data-loss bug. |
| **C.** App-owned files under a UUID name ✅ | **Recommended.** Full control over lifetime, format and size. Nothing external can invalidate it. |

### 7.2 Two derivatives per meal

On capture, encode and store:

- **Display image** — long edge 2048 px, JPEG q0.8, ≈300–500 KB → written to
  Application Support, filename `<UUID>.jpg`.
- **Thumbnail** — long edge 400 px, JPEG q0.7, ≈30 KB → stored **inline** in
  `FoodExperience.thumbnailData`.

The original full-resolution capture is discarded. Two reasons this is the right
call: 11k meals × 500 KB ≈ **5.5 GB**, which is already a lot on a phone, and
originals would double it for no user-visible benefit.

The inline thumbnail is doing quiet double duty. It makes timeline scrolling
trivially fast (no file I/O in a scroll view), and at Phase 8 it means a
freshly-synced device shows a *complete-looking* journal immediately — 30 KB per
row syncs through CloudKit cheaply, while the full images stream in behind it.

### 7.3 EXIF

Read `DateTimeOriginal` and GPS from the source image **before** re-encoding, then
strip all metadata from what we store. Reading it matters for library imports
("I photographed this at lunch and I'm logging it at midnight" should record lunch).
Stripping it matters because we already store the fields we want in queryable
columns, and duplicating location inside an image file is an unnecessary privacy
surface.

### 7.4 Abstraction

```swift
protocol PhotoStore: Sendable {
    func save(_ image: FoodImage) async throws -> StoredPhoto  // (fileName, thumbnailData)
    func loadDisplayImage(fileName: String) async throws -> Data
    func delete(fileName: String) async throws
}
```

`FilePhotoStore` is the Phase 3 implementation; the protocol exists so Phase 8 can
change the backing store without touching a single call site. An
`InMemoryPhotoStore` serves tests and previews.

**Orphan handling:** deleting an experience must delete its file. Because that is
two stores in one operation it can half-fail, so `FilePhotoStore` also gets a
`removeOrphans(knownFileNames:)` sweep run at launch. Small amount of code, prevents
unbounded disk growth from crashes mid-delete.

### 7.5 Camera UI

- **Phase 3:** `UIImagePickerController` behind a `UIViewControllerRepresentable`.
  ~30 lines, gives a working system camera today. SwiftUI still has no native
  camera view, so a representable is unavoidable at some level.
- **Phase 9:** revisit with a custom `AVCaptureSession` if shutter latency hurts the
  10–15 s target. A custom session allows pre-warming while the sheet animates in,
  which is the single biggest available latency win. Not worth it before we have
  measured the real thing.
- **`PhotosPicker` alongside the camera from Phase 3.** Not a nice-to-have:
  photographing food and logging it later is the dominant real-world pattern, and
  a camera-only capture flow would quietly make the app useless for backfilling.

---

## 8. Capture flow — how the 10–15 second budget is met

The budget is an *architectural* constraint, not a polish item, and it produces one
central rule:

> **Analysis runs concurrently with the human's own input, never before it.**

A design where the user waits on a spinner and *then* fills in a form cannot hit 15
seconds. The sequence instead:

```
t=0.0  Tap "Log Food"          → camera presents
t=~4   Shutter                 → image returned
t=~4   ─┬─ Confirm sheet appears immediately: photo, star rating, Save enabled
        ├─ Task: encode + store photo
        ├─ Task: FoodAnalyzer.analyze(...)         (Phase 4)
        └─ Task: location + nearby places         (Phase 5)
t=~5   User taps 4 stars                  ← the one thing only a human knows
t=~7   Suggestions arrive, fill untouched fields only
t=~9   User corrects the food name
t=~11  Save
```

Two consequences that must be built in from Phase 3, before there is any AI to test
them against:

1. **Rating and Save are live at t=0.** Rating is the highest-value field and the
   only one no model can infer. It must never sit behind a spinner.
2. **A dirty-field set.** `CaptureModel` tracks which fields the human has touched;
   late-arriving suggestions may only populate untouched fields. Without this,
   analysis completing at t=9 silently overwrites the correction made at t=8 — a
   maddening bug, and the direct mechanism by which spec §5's *"the user must always
   be able to correct AI-generated information"* gets violated.

If the user saves before analysis returns, Phase 4 cancels the task; the user's data
wins. The `analysisState` field exists so a later phase can instead patch the saved
record, but that is not MVP.

`CaptureModel` is an `@Observable` state machine:
`idle → capturing → editing(draft, pendingSuggestions) → saving → saved`.

---

## 9. AI abstraction design

Three refinements to the protocol in spec §8. Each is small and each buys something
concrete.

```swift
// Domain/ — no UIKit, no SwiftData
struct FoodImage: Sendable {
    let jpegData: Data
    let pixelSize: CGSize
}

struct AnalysisContext: Sendable {
    let capturedAt: Date
    let coordinate: Coordinate?
    let nearbyPlaceNames: [String]
    let recentFoodNamesAtPlace: [String]
}

struct FoodCandidate: Sendable {
    let name: String
    let category: String?
    let confidence: Double
}

struct FoodAnalysis: Sendable {
    let foods: [FoodCandidate]
    let cuisine: String?
    let mealType: MealType?
    let tags: [String]
    let confidence: Double
    let providerID: String       // provenance, for debugging and for §4.3
}

protocol FoodAnalyzer: Sendable {
    func analyze(_ image: FoodImage, context: AnalysisContext) async throws -> FoodAnalysis
}
```

**Change 1 — `FoodImage` instead of `UIImage`.** `UIImage` is not `Sendable`, so
under Swift 6 it cannot cross into an actor or a detached task without a warning or
an `@unchecked` escape hatch. It also drags UIKit into the domain layer, which means
pure-logic tests need a UI-capable host. A `Data`-backed value type crosses actor
boundaries freely and constructs in a test from a fixture file.

**Change 2 — add `AnalysisContext`.** This is the most substantive suggestion in the
plan, because it changes where the product's intelligence comes from. Most of the
useful inference here is **not** in the pixels:

- `mealType` is far better predicted by the clock than by a vision model. 07:20 → breakfast. This needs no ML at all.
- `cuisine` is nearly free if the nearby place is called *"Ichiran Ramen"*.
- The strongest food-name predictor of all is **your own history at this restaurant**. If you have logged Tonkotsu Ramen here four times, that beats any general-purpose classifier — which will confidently answer *"noodle soup"*.

Which leads to a product recommendation: **treat "recent and frequent foods here" as
a first-class suggestion source displayed alongside AI suggestions**, not as a
fallback. It is cheap, it is offline, it needs no model, and it gets better the more
the app is used — which is exactly the property spec §1 asks for.

**Change 3 — `mealType` as `MealType?`, not `String?`.** A stringly-typed enum from
an AI provider is a source of silent mismatch. Parse and validate at the boundary.

**Planned implementations** (Phase 4, in this order):

| Implementation | Network | Purpose |
|---|---|---|
| `MockFoodAnalyzer` | none | Deterministic fixtures for tests and previews |
| `HeuristicAnalyzer` | none | Clock → mealType, place name → cuisine, history → food. **Ships as the permanent offline tier.** |
| `OnDeviceAnalyzer` | none | Vision `ClassifyImageRequest` (+ Foundation Models if image input exists) |
| `RemoteAnalyzer` | required | Cloud VLM; best dish-level naming |

`CompositeAnalyzer` merges them under a **hard ~3 s timeout**, degrading to whatever
returned in time. The timeout is not defensive coding; it is what keeps §8's budget
from being at the mercy of a slow network.

**Errors** — `FoodAnalyzerError.unavailable(reason:)` drives the exact
graceful-degradation copy required by spec §11. Note that `HeuristicAnalyzer` always
succeeds offline, so the true no-suggestions-at-all case is rare.

---

## 10. Location abstraction design

Phase 5, but the protocol shape is settled now so Phase 3's `AnalysisContext` does
not need reshaping later.

```swift
protocol LocationProvider: Sendable {
    var authorizationStatus: LocationAuthorization { get }
    func requestAuthorization() async -> LocationAuthorization
    /// One-shot. Never starts continuous updates.
    func currentCoordinate() async throws -> Coordinate
}

protocol PlaceProvider: Sendable {
    func nearbyRestaurants(around: Coordinate, limit: Int) async throws -> [PlaceCandidate]
    func searchRestaurants(matching query: String, near: Coordinate?) async throws -> [PlaceCandidate]
}
```

- **MapKit `MKLocalSearch`** with a POI filter (`.restaurant`, `.cafe`, `.bakery`,
  `.brewery`) is the implementation. No API key, no third-party SDK, no cost, no
  data leaving Apple's stack. Google Places has better coverage and richer metadata
  but needs a key, a billing account and sends queries to a third party — a poor
  trade against spec §10 for a marginal data improvement.
- **One-shot `requestLocation()`, never `startUpdatingLocation()`.** We need a
  coordinate at one instant; a continuous stream costs battery and is a privacy
  liability for no benefit.
- **Candidate ranking is not just distance.** A place you have logged five times
  beats a closer place you have never visited. This uses data we already have and
  produces a dramatically better first guess in dense areas.
- **Reduced-accuracy fallback.** If precise location is denied, widen the candidate
  radius and lean harder on manual search rather than failing.
- **Manual search is always one tap away**, per spec §9's insistence that correction
  be trivial. The suggestion is a convenience; the search field is the guarantee.

---

## 11. Testing strategy

**Framework: Swift Testing** (`@Test`, `#expect`). Parameterised cases and clearer
failure output than XCTest, and it is the direction the platform is going.

The strategy has one structural prerequisite, which is why it appears in an
architecture plan rather than at the end:

> **Aggregation and scoring operate on pure value types, never on `@Model` objects.**

```swift
// Insights/ and Recommendation/ — pure, synchronous, framework-free
func aggregate(_ snapshots: [ExperienceSnapshot]) -> InsightsSummary
func score(_ candidates: [ScoringInput], now: Date) -> [ScoredRecommendation]
```

Tests for the trickiest logic in the app then need **no `ModelContainer`, no
simulator boot, no async** — they are microsecond-fast pure-function tests. This is
the concrete reason spec §16's *"recommendation logic should be unit-testable
without the UI"* is satisfied by construction rather than by effort.

**Inject time explicitly.** Recency, novelty and mealType inference all depend on
"now". Passing `now: Date` as a parameter (rather than calling `Date()` inside)
turns otherwise untestable time-dependent logic into ordinary table-driven tests.
This is a small discipline with a large payoff and it must start in Phase 2.

| Layer | Approach |
|---|---|
| Repositories | In-memory `ModelContainer(isStoredInMemoryOnly: true)` — fast, isolated, no simulator state |
| Normalisation utilities | Pure tests: casing, diacritics, whitespace, emoji, CJK |
| Insights / Recommendation | Pure tests over fixture snapshots + injected `now` |
| Photo store | `InMemoryPhotoStore`; `FilePhotoStore` against a temp directory |
| Analyzer failures | `StubAnalyzer` returning `.unavailable` → assert the draft stays editable and Save still works |
| Missing location / restaurant | Explicit cases — both are `nil`-able by design, so this is just coverage |
| Views | **Not unit-tested.** SwiftUI Previews for iteration; a handful of XCUITests at Phase 9 for the capture flow only |

Spec §16's "offline behavior" is covered at the seam, not the network: a stub
analyzer that throws is indistinguishable from being offline as far as the app's
logic is concerned.

---

## 12. Dependencies

**Zero third-party runtime dependencies.** Everything needed is in the SDK:
SwiftUI, SwiftData, PhotosUI, AVFoundation, CoreLocation, MapKit, Vision,
ImageIO, Foundation Models.

No dev-time tooling either — no XcodeGen, no SwiftLint in Phases 1–3. Synchronized
folder groups (§1) remove the usual reason to reach for XcodeGen. Adding SwiftLint
later is trivial; adding it now is infrastructure before there is code to lint.

---

## 13. Technical risks

Ranked by expected cost.

| # | Risk | Impact | Mitigation |
|---|---|---|---|
| 1 | **No Mac in the current environment.** Cannot create the project, compile, run, or test. | Blocks all of Phases 1–3 | Structural, not technical. See §15. |
| 2 | **CloudKit paid-account requirement.** iCloud/CloudKit entitlements need a paid Apple Developer account ($99/yr); a free personal team cannot enable them. | Phase 8 blocked outright | Confirm account status before Phase 8. Phases 1–7 need only free personal-team signing. |
| 3 | **Photo files do not sync via SwiftData+CloudKit.** Only the store syncs; Application Support files do not. | Phase 8 rework | Already mitigated by §7.2's inline thumbnail (journal looks complete on a new device) plus the `PhotoStore` protocol. Full-image sync stays an open Phase 8 design question — flagged now, deliberately unsolved. |
| 4 | **Food recognition may underdeliver.** General vision models answer "food", "dish", "soup" — not "Tonkotsu Ramen". This is the core *product* risk: the "Understand" step is the app's main promise. | Product | §9's context + history approach, which sidesteps the vision model for the fields that matter most. A cloud VLM is markedly better if privacy is traded. |
| 5 | **API key on device** if a cloud analyzer is used. No backend means the key ships in the app. | Security | Fine for personal use (Keychain, `Secrets.xcconfig` git-ignored). A blocker for App Store distribution — that is the one requirement that would genuinely justify the backend §2 forbids. |
| 6 | **Storage growth.** ~5.5 GB at ten years. | UX | §7.2 derivative sizing; a Phase 9 "manage storage" screen if it bites. |
| 7 | **Swift 6 strict concurrency friction** with `@Model` (non-`Sendable`) and UIKit interop. | Velocity | Chosen deliberately — retrofitting concurrency is worse than paying up front. §9's value-type boundaries are the main structural mitigation. |
| 8 | **SwiftData migration pain** as Phases 4–8 add fields. | Velocity | `VersionedSchema` from day one (§4.7); keep every change additive. |
| 9 | **Camera latency** against the 10–15 s target. | UX | §8 makes the flow independent of analysis latency; §7.5 keeps a pre-warmed `AVCaptureSession` in reserve. |

---

## 14. Implementation sequence

Each milestone ends at a state that **builds, runs, and can be judged on a device**.
Sizes are rough relative effort, not calendar estimates.

### M0 — Runnable photo journal, sample data (smallest first milestone)

*This is the answer to spec §19's "smallest possible first milestone".*

- Xcode project per §1
- `App/MealoryApp.swift`, `App/RootView.swift` — `TabView`: Timeline / Insights / Discover
- `Domain/` — `MealType`, `Coordinate`, `ExperienceDraft`
- `Views/Home/TimelineView` — photo-centric list from `SampleData` (5 hardcoded entries, images in Assets)
- `Views/Detail/ExperienceDetailView` — reached by `NavigationLink`
- Prominent **Log Food** button → sheet stub ("Capture coming soon")
- `Insights` and `Recommendations` tabs → labelled placeholders

**No SwiftData. No camera. No permissions.** ~6 files, ~350 lines.

Why this shape: it validates the riskiest *cheap-to-change* thing first — whether
the timeline actually feels like a personal photo journal (§14 of the spec) rather
than a list with pictures. That is a visual judgement that needs real photos on a
real screen, it is the app's entire first impression, and it costs almost nothing to
test now versus a rework later. It also proves out project config, navigation and
the Preview loop before any of it is load-bearing.

**Done when:** it runs in the simulator, the timeline scrolls, detail pushes and
dismisses, and you can look at it and say whether the direction is right.

### M1 — Persistence (Phase 2, part 1)

`SchemaV1` + both `@Model` types + migration scaffold; `ModelContainer` in `App/`;
`ExperienceRepository`; `TimelineView` switches to `@Query`; manual-entry form for
create; seed/reset debug command. Tests: repository CRUD in-memory, normalisation.
**Done when:** an entry survives an app restart.

### M2 — Full CRUD (Phase 2, part 2)

Edit and delete, swipe actions, `ExperienceEditView` sharing the form with create;
`RestaurantRepository.findOrCreate` with dedupe; empty state. Tests: edit updates
`updatedAt`, delete nullifies rather than cascading, dedupe cases.
**Done when:** create / edit / delete all work and nothing orphans.

### M3 — Photos (Phase 3, part 1)

`PhotoStore` + `FilePhotoStore`, image resizing utilities, EXIF read-then-strip,
`PhotosPicker` import path first (no permission needed, faster to build and test),
thumbnails in the timeline. Tests: file store round-trip, derivative sizes, orphan
sweep.
**Done when:** a picked photo shows in the timeline and survives a restart.

### M4 — Camera (Phase 3, part 2)

`CameraPicker` representable, `NSCameraUsageDescription`, permission-denied path,
`CaptureModel` state machine, the concurrent-capture flow of §8 including the
dirty-field set — wired with no analyzer behind it yet.
**Done when:** photo → rate → save completes in under 15 seconds on a device.

### M5 — Phase 1–3 hardening

Accessibility labels on the timeline and rating control, Dynamic Type check,
dark mode, the `removeOrphans` launch sweep, error surfaces for a failed save.
**Done when:** ready for Phase 4 to plug in an analyzer.

---

## 15. Open questions

None of these block M0.

1. **Where does the Mac work happen?** The strong recommendation is to run this
   project from a Mac. See §13.1.
2. **Personal use only, or eventual App Store?** Changes the answers to risks 2 and
   5, and to the iOS 26 floor.
3. **Paid Apple Developer account?** Determines whether Phase 8 is reachable at all.
4. **Preferred cloud analyzer for Phase 4**, if any — or should the app stay strictly
   on-device?
