# Mealory — Personal Food Memory (iOS App)

> Original specification as authored by the project owner. Wording preserved; the
> only edits are list/heading formatting normalised into Markdown, and the app name
> changed from "Food Memory" to "Mealory".

You are a senior iOS engineer and product architect. Help me build a native iOS app called Mealory.

## 1. Product Vision

Build a personal food diary that lets me record everything I eat primarily by taking a photo.

The core product loop is:

**Capture → Understand → Remember → Analyze → Recommend**

The app is NOT primarily a calorie tracker or nutrition app.

Its purpose is to become a long-term personal database of my food experiences:

- What I ate
- When I ate it
- Where I ate it
- Which restaurant
- What type/cuisine it was
- How much I liked it
- What I said about it
- What foods/restaurants I tend to like
- What I should try next

The app should become more useful as more meals are recorded.

## 2. Target Platform

Build a native iOS application.

Use:

- Swift
- SwiftUI
- SwiftData
- CloudKit where appropriate
- Apple's Photos/Camera APIs
- Core Location
- Vision/Core ML where appropriate
- Swift concurrency (async/await)

Do NOT build a web app, Android app, or React Native app.

Do NOT introduce a custom backend unless there is a concrete requirement that cannot reasonably be handled on-device/iCloud.

## 3. Development Philosophy

Prioritize:

- Simplicity
- Fast user interaction
- Maintainability
- Privacy
- Offline-first behavior
- Native Apple APIs
- Incremental development

Avoid premature optimization and unnecessary infrastructure.

Do NOT implement advanced features simply because they are possible.

The first objective is a working, pleasant MVP.

## 4. Core User Flow

The primary interaction should be extremely fast.

Ideal flow:

1. Open app
2. Tap "Log Food"
3. Take a photo
4. App analyzes the image
5. App automatically determines as much information as reasonably possible
6. User confirms/corrects the information
7. User optionally adds rating and feedback
8. Save

The entire process should ideally take less than 10–15 seconds.

Do NOT make the user manually fill out a large form.

## 5. Information to Record

Each food experience should support:

**Automatically captured**

- Photo
- Date
- Time
- GPS location, with permission
- Nearby restaurant/place candidate
- Food name
- Food category
- Cuisine
- Meal type
- AI-generated tags

**User-provided or editable**

- Rating: 1–5 stars
- Written feedback
- Restaurant correction
- Food-name correction
- Category correction
- Tags
- Price, if desired

The user must always be able to correct AI-generated information.

AI suggestions must never be treated as unquestionable truth.

## 6. Core Data Model

Start with a clean SwiftData model.

At minimum, design:

**FoodExperience** — represents one occasion when the user ate something. Possible fields:

- id
- timestamp
- photo reference
- food name
- category
- cuisine
- meal type
- rating
- feedback
- latitude
- longitude
- restaurant reference
- tags
- createdAt
- updatedAt

**Restaurant** — possible fields:

- id
- name
- address
- latitude
- longitude
- cuisine
- visit count
- average rating

**Food** — possible fields:

- id
- name
- category
- cuisine
- tags

**Tag**

Use a normalized approach only if it provides a clear benefit. Otherwise keep the first implementation simple.

Before writing the models, evaluate the relationships and explain any assumptions.

Do not over-normalize the database.

## 7. MVP Screens

Implement only these initial screens.

### A. Home / Timeline

Show recent food experiences chronologically.

Each entry should display:

- Food photo
- Food name
- Restaurant
- Date/time
- Rating

The timeline should be visually attractive and photo-centric.

### B. Capture

Provide a prominent "Log Food" action.

After taking a photo:

- Show the image
- Start analysis
- Display AI suggestions
- Allow editing
- Allow rating
- Allow feedback
- Save

### C. Food Experience Detail

Show all information associated with one meal:

- Large photo
- Food
- Restaurant
- Date/time
- Location
- Cuisine/category
- Rating
- Feedback
- Tags

Allow editing.

### D. Memory / Insights

Provide basic summaries such as:

- Number of meals recorded
- Favorite cuisines
- Favorite foods
- Favorite restaurants
- Highest-rated meals
- Average rating
- Most frequently visited restaurants

Initially use simple deterministic aggregation.

Do not build machine learning for analytics.

### E. Recommendations

Create a basic recommendation system using the user's historical data.

Initially use a transparent scoring algorithm rather than machine learning.

Consider:

- Personal ratings
- Cuisine preference
- Food preference
- Restaurant ratings
- Recency
- Location
- Frequency
- Novelty

The recommendation system should explain WHY something is recommended.

Example:

> "You rated your last 4 ramen meals 4.5★ or higher, and you haven't had ramen in 24 days."

## 8. AI Architecture

Do not train a custom food recognition model for the MVP.

Create an abstraction such as:

```swift
protocol FoodAnalyzer {
    func analyze(image: UIImage) async throws -> FoodAnalysis
}
```

And a structured result:

```swift
struct FoodAnalysis {
    let foods: [FoodCandidate]
    let cuisine: String?
    let mealType: String?
    let tags: [String]
    let confidence: Double
}
```

Keep the AI provider behind an abstraction so it can be replaced later.

For example:

```
Camera → Image → FoodAnalyzer → FoodAnalysis → User Confirmation → SwiftData
```

The rest of the application should NOT depend directly on a specific AI provider.

## 9. Restaurant Detection

When location permission is available:

1. Get the current location.
2. Find nearby restaurants/places.
3. Suggest the most likely restaurant.
4. Let the user confirm or reject it.

Do not require perfect automatic restaurant detection.

The important requirement is that correcting the restaurant should be extremely easy.

Design the architecture so a restaurant/place provider can be replaced later.

## 10. Privacy

Food history, photos, location and restaurant history are personal data.

Use a privacy-first architecture.

Prefer:

- Local storage
- iCloud/CloudKit synchronization
- On-device processing when practical

Do not create a centralized backend or account system for the MVP unless necessary.

Clearly separate:

- private user data
- temporary AI-processing data
- application metadata

Do not retain AI-uploaded images unnecessarily.

## 11. Offline-First Requirement

The user must be able to:

- view existing meals
- create a meal
- edit a meal
- browse history

without an internet connection whenever possible.

AI analysis can fail gracefully when offline.

For example:

> "Food recognition is unavailable right now. You can enter the food manually."

Do not make the app unusable because an external AI service is unavailable.

## 12. Recommendation Strategy

For MVP, implement a simple explainable scoring system.

For example:

```
score = personalPreference
      + cuisinePreference
      + restaurantPreference
      + recency
      + locationRelevance
      + novelty
```

Do not build collaborative filtering.

Do not build neural-network recommendations.

Do not collect data from other users.

The first recommendation engine should learn exclusively from the user's own history.

Design the recommendation layer so it can later be replaced with a more sophisticated algorithm.

## 13. Project Architecture

Choose a simple architecture appropriate for SwiftUI.

A reasonable starting point is:

```
Mealory/
├── App/
├── Models/
├── Views/
│   ├── Home/
│   ├── Capture/
│   ├── Detail/
│   ├── Insights/
│   └── Recommendations/
├── Services/
│   ├── FoodAnalyzer/
│   ├── Location/
│   ├── Restaurant/
│   └── Photo/
├── Repositories/
├── Recommendation/
├── Utilities/
└── Resources/
```

Do not introduce unnecessary frameworks.

Prefer Apple's native APIs.

## 14. UI/UX Principles

The app should feel:

- Simple
- Fast
- Photo-centric
- Personal
- Modern
- Native to iOS

The camera/log-food action should be the most prominent action.

Avoid:

- complicated dashboards
- excessive settings
- too many buttons
- mandatory data entry
- calorie-focused UI
- social features

The user's food history should visually resemble a personal photo journal.

## 15. Development Process

Do NOT attempt to implement the entire application in one step.

Work incrementally.

- **Phase 1** — Create the Xcode project and basic SwiftUI navigation. Implement Home, Capture, Detail, Insights, Recommendations. Use placeholder data initially.
- **Phase 2** — Implement SwiftData models and persistence. The user should be able to create a food experience, edit it, delete it, view it in the timeline. No AI yet.
- **Phase 3** — Implement camera/photo capture. Save photos reliably and associate them with FoodExperience.
- **Phase 4** — Implement AI analysis behind the FoodAnalyzer protocol. Use mock data first, then integrate the real AI provider.
- **Phase 5** — Implement location and restaurant suggestions.
- **Phase 6** — Implement Insights.
- **Phase 7** — Implement recommendations.
- **Phase 8** — Implement CloudKit synchronization only after local persistence is stable.
- **Phase 9** — Polish UX, error handling, accessibility and performance.

## 16. Testing Strategy

Write tests for important business logic.

Especially test:

- FoodExperience creation
- editing
- persistence
- recommendation scoring
- aggregation
- rating calculations
- handling missing location
- handling missing restaurant
- AI failures
- offline behavior

Recommendation logic should be unit-testable without the UI.

## 17. Important Constraints

Do NOT:

- build a backend prematurely
- build authentication initially
- build Android
- build a web application
- train a custom AI model
- implement calorie tracking
- implement social networking
- implement restaurant delivery
- implement payments
- implement subscriptions
- over-engineer the database
- introduce unnecessary third-party frameworks

## 18. How I Want You to Work With Me

You are my technical partner, not just a code generator.

Before making major architectural decisions:

1. Explain the decision briefly.
2. Explain alternatives when they materially matter.
3. Recommend the simplest reasonable option.
4. Identify risks.
5. Then implement.

When requirements are ambiguous, make a reasonable assumption and explicitly state it rather than blocking progress with unnecessary questions.

Do not generate hundreds of lines of code before establishing the architecture.

Build the application in small, runnable increments.

After each significant implementation:

- summarize what changed
- explain how to run/test it
- identify the next logical step
- mention any important technical debt

## 19. First Task

Do NOT implement the entire application yet.

First, create a technical implementation plan for Phase 1–3.

The plan should include:

- Recommended Xcode project configuration
- Minimum iOS deployment target recommendation
- SwiftUI architecture
- SwiftData schema
- Folder structure
- Navigation structure
- Camera/photo architecture
- AI abstraction design
- Location abstraction design
- Testing strategy
- Dependencies, if any
- Potential technical risks
- A concrete implementation sequence

Then propose the smallest possible first milestone that results in a runnable iOS application.

After I approve the plan, implement the project incrementally.

Optimize for a finished, maintainable MVP rather than maximum features.
