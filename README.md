# Food Memory

A personal iOS food diary. Photograph a meal, let the app work out what and where it
was, correct it, rate it — and build a long-term, private record of what you eat and
what you like.

**Capture → Understand → Remember → Analyze → Recommend**

Not a calorie tracker. No social features. No accounts. Your data stays on your
devices.

## Status

**M0 — runnable photo journal with sample data.** Navigation, timeline, detail screen
and the pure domain layer are written; persistence, camera, AI and location are not.

Authored on Windows, so **nothing here has been compiled yet.** Start with
[docs/BOOTSTRAP.md](docs/BOOTSTRAP.md).

- [docs/spec.md](docs/spec.md) — product specification
- [docs/plan-phase-1-3.md](docs/plan-phase-1-3.md) — technical plan for Phases 1–3
- [docs/BOOTSTRAP.md](docs/BOOTSTRAP.md) — generating the Xcode project and first build

## Stack

Swift 6 · SwiftUI · SwiftData · CloudKit (Phase 8) · Vision · Core Location ·
MapKit · Foundation Models

iOS 26+, iPhone, portrait. No third-party dependencies.

## Requirements

macOS with Xcode 26 or later.
