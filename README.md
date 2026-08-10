# Mealory

A personal iOS food diary. Photograph a meal, let the app work out what and where it was,
correct whatever it got wrong, rate it — and build a long-term private record of what you
eat and what you actually like.

**Capture → Understand → Remember → Analyze → Recommend**

The app gets more useful the more meals it holds. That is the whole design goal.

---

## What it is

A private database of your own food experiences: what you ate, when, where, at which
restaurant, what kind of food it was, how much you liked it, what you said about it — and,
built on top of that, what you tend to like and what you should try next.

## What it deliberately is not

Not a calorie tracker. Not a nutrition app. No social feed, no accounts, no sign-in, no
server, no analytics, no third-party SDKs. Your meals, photos and locations stay on your
own devices, with iCloud as the only sync path.

---

## Status

Written but **never compiled** — every line was authored on a Windows machine with no
Xcode available. Expect first-build errors; see
[docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) §6.

CI builds and tests on a GitHub-hosted macOS runner, so compile errors can be collected
without a Mac: trigger **Build and test** from the Actions tab and read the run summary.

| Phase | Scope | State |
|---|---|---|
| 1 | Xcode project, SwiftUI navigation, placeholder screens | ✅ written |
| 2 | SwiftData models, persistence, create / edit / delete | ✅ written |
| 3 | Camera and photo capture, photo storage | ✅ written |
| 4 | AI analysis behind `FoodAnalyzer` | ⬜ next |
| 5 | Location and restaurant suggestions | ⬜ |
| 6 | Insights | ⬜ stub screen only |
| 7 | Recommendations | ⬜ stub screen only |
| 8 | CloudKit sync | ⬜ schema already compliant |
| 9 | Polish, accessibility, performance | ⬜ |

48 app source files, 10 test files, ~3,950 lines of Swift, 123 test cases.

### What works today

Open the app, tap the camera button, take a photo (or pick one from your library, or skip
the photo entirely), rate it, correct the details, save. It appears in a photo-led journal
grouped by day. Tap through for the full record; edit or delete it, photo included.
Everything survives a restart.

Nothing is mandatory — a meal with no name, no rating, no restaurant and no photo is a
valid record.

---

## Screens

| Screen | State |
|---|---|
| **Journal** | Photo-led timeline grouped by day, newest first |
| **Capture** | Camera on open, confirm form, rating live from the first frame |
| **Detail** | Full-size photo, every field, edit and delete |
| **Insights** | Placeholder — Phase 6 |
| **Discover** | Placeholder — Phase 7 |

---

## Architecture

Full reasoning in [docs/plan-phase-1-3.md](docs/plan-phase-1-3.md). The decisions that
shape everything else:

**MV, not MVVM.** Views read through SwiftData's `@Query` because it already does change
tracking well. Wrapping that in view models re-implements it badly.

**One write path.** Every insert, mutation and delete goes through
`ExperienceRepository` or `RestaurantRepository`. Key normalisation, `updatedAt`, tag
de-duplication and restaurant resolution therefore exist in exactly one place. Views never
touch the context directly.

**Logic runs on value types, never on `@Model` objects.** `ExperienceSnapshot` and
`ExperienceDraft` live in `Domain/`, which imports neither SwiftUI nor SwiftData. That is
what makes aggregation and recommendation scoring testable with no container, no simulator
and no async — a structural guarantee rather than a discipline.

**Everything replaceable is behind a protocol.** `FoodAnalyzer`, `PhotoStore`, and
(Phase 5) `LocationProvider` and `PlaceProvider`. Nothing outside `Services/` knows which
implementation is in play.

**Two entities, not four.** `FoodExperience` and `Restaurant` only. A `Food` entity would
demand a dedupe problem be solved — "Tonkotsu Ramen", "tonkotsu ramen", "Ramen" and
"豚骨ラーメン" are one food to a human and four rows to a database — so grouping uses a
normalised `foodNameKey` string instead. Tags are a `[String]`. At roughly 11,000 records
for ten years of eating, in-memory grouping is a few milliseconds; normalising buys
nothing and costs a lot.

**Restaurant aggregates are computed, not stored.** A denormalised visit counter must be
invalidated on every insert, rating edit, reassignment and delete; one missed path leaves
it silently wrong forever, which is the worst possible failure for an app whose value is
being a trustworthy record.

**CloudKit's rules are already obeyed**, five phases before sync exists: defaults on every
non-optional property, no `@Attribute(.unique)` anywhere, every relationship optional with
an inverse. Retrofitting those later would mean migrating live personal data.

### Data model

```
FoodExperience                          Restaurant
  timestamp, createdAt, updatedAt         name, nameKey
  foodName, foodNameKey                   address, latitude, longitude
  category, cuisine, mealTypeRaw          cuisine, mapItemIdentifier
  rating (1–5, nil = unrated)             experiences  ──┐  nullify, never cascade
  feedback                                visitCount     │  (computed)
  priceMinorUnits, currencyCode           averageRating   │  (computed)
  latitude, longitude                                    │
  photoFileName, thumbnailData                           │
  tags, tagsKey                                          │
  restaurant  ───────────────────────────────────────────┘
```

Money is integer minor units, never `Double`. Enums are stored as raw strings so an
unrecognised value degrades to `nil` instead of failing to decode.

### Photos

Two derivatives per meal, original discarded: a 2048px display JPEG as an app-owned file
under Application Support, plus a ~400px thumbnail kept **inline in the record**. The
inline thumbnail means the timeline scrolls with no file I/O, and at Phase 8 a
freshly-synced device shows a complete-looking journal immediately while full images stream
in behind it.

Re-encoding through ImageIO without copying properties strips all EXIF as a side effect, so
capture time and GPS are read from the source first and never written back into the stored
file.

Deleting a record intentionally leaves its photo file behind for a launch-time sweep.
Record and file are two separate stores; a combined delete can half-fail and leave either a
dangling reference or a lost photo.

---

## Project layout

```
Mealory/
├── App/                  MealoryApp, RootView, ModelContainer setup
├── Models/               @Model types, SchemaV1, migration plan
├── Domain/               pure value types — no SwiftUI, no SwiftData
├── Views/
│   ├── Home/             journal timeline, cards, log-food button, debug menu
│   ├── Capture/          camera bridge, capture state machine, photo source picker
│   ├── Form/             one form shared by create and edit
│   ├── Detail/           full meal record
│   ├── Insights/         Phase 6 placeholder
│   ├── Recommendations/  Phase 7 placeholder
│   └── Shared/           photo views, star rating
├── Services/Photo/       PhotoStore protocol, file + in-memory stores, EXIF, ImageIO
├── Repositories/         the only write path into the store
├── Utilities/            normalisation, meal-type heuristic, price, tags, geo, dates
└── Resources/            asset catalog, sample and preview data
MealoryTests/             mirrors the above
docs/                     spec, technical plan, development guide
project.yml               XcodeGen spec — bootstrap for the Xcode project
```

---

## Stack

Swift 6 (language mode on) · SwiftUI · SwiftData · Swift Testing · PhotosUI ·
ImageIO · CloudKit (Phase 8) · Vision and Foundation Models (Phase 4) ·
Core Location and MapKit (Phase 5)

**Zero third-party runtime dependencies**, by design. XcodeGen is a one-time bootstrap
tool, not a dependency.

iOS 26+, iPhone only, portrait only.

---

## Requirements

- macOS with **Xcode 26** or later
- A device or simulator running **iOS 26+**
- Free Apple personal team is enough through Phase 7; **CloudKit at Phase 8 needs a paid
  Apple Developer account**

## Quick start

```sh
brew install xcodegen
xcodegen generate
open Mealory.xcodeproj
```

Then `⌘U` to run the tests, `⌘R` to run the app. Full walkthrough, troubleshooting and
day-to-day workflow: **[docs/DEVELOPMENT.md](docs/DEVELOPMENT.md)**.

---

## Testing

Swift Testing, 123 cases. The layers worth testing are testable without a UI or a store by
construction:

| Area | What is covered |
|---|---|
| Repositories | CRUD, derived keys, blank→nil, rating validation, `updatedAt`, delete semantics |
| Restaurant dedupe | Name variants, 60 m proximity, chain branches kept apart, coordinate backfill |
| Photo store | Derivative sizes, EXIF actually stripped, orphan sweep, missing files |
| EXIF | Date format, GPS hemisphere references, out-of-range and Null Island rejection |
| Capture flow | Photo metadata adoption, retake, removal, save-races-encode |
| Suggestion merge | User edits never overwritten — including a deliberately cleared field |
| Utilities | Normalisation incl. CJK and full-width, meal-type boundaries, price locales, tags |

Views are not unit-tested. SwiftUI Previews cover iteration; a few UI tests for the capture
flow belong to Phase 9.

---

## Documentation

| Document | Purpose |
|---|---|
| [docs/spec.md](docs/spec.md) | The product specification, as originally written |
| [docs/plan-phase-1-3.md](docs/plan-phase-1-3.md) | Technical plan and decision rationale for Phases 1–3 |
| [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) | Setting up, running, testing and developing on macOS |

## Conventions

- Commit messages are plain capitalised imperative sentences, no type or ticket prefixes
- No third-party runtime dependencies without a concrete reason
- New logic that could be a pure function over value types should be one
- Comments explain *why*; the code already says what
