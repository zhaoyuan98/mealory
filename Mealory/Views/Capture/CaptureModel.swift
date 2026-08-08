import Foundation
import Observation

/// State for one trip through the capture flow.
///
/// The point of this type is the concurrency shape described in docs/plan-phase-1-3.md §8:
/// photo encoding — and from Phase 4, analysis — runs alongside the user's own input rather
/// than in front of it. Rating and Save are live from the moment the shutter fires.
@MainActor
@Observable
final class CaptureModel {
    var draft: ExperienceDraft

    /// The freshly captured bytes, shown immediately so the confirm screen is never blank
    /// while the store is still encoding derivatives.
    var previewImageData: Data?

    var isStoringPhoto = false
    var photoErrorMessage: String?

    private var storeTask: Task<StoredPhoto, Error>?

    init(now: Date = Date(), calendar: Calendar = .current) {
        self.draft = .new(at: now, calendar: calendar)
    }

    func attach(_ captured: CapturedPhoto, using store: any PhotoStore) {
        previewImageData = captured.originalData
        photoErrorMessage = nil

        // A library photo knows when it was taken; trust that over the clock, but never
        // over something the user has already corrected.
        if let capturedAt = captured.metadata.capturedAt {
            draft.timestamp = capturedAt
            if !draft.wasEdited(.mealType) {
                draft.mealType = MealTypeHeuristic.inferredMealType(at: capturedAt)
            }
        }
        if let coordinate = captured.metadata.coordinate {
            draft.coordinate = coordinate
        }

        storeTask?.cancel()
        isStoringPhoto = true
        storeTask = Task {
            return try await store.save(captured)
        }
    }

    /// Awaited by Save. Encoding usually finishes long before the user is done typing, so
    /// this normally returns immediately — but Save must never lose a photo by racing it.
    func finishPhotoStorage() async {
        guard let storeTask else {
            return
        }
        do {
            let stored = try await storeTask.value
            draft.attach(stored)
        } catch is CancellationError {
            // Superseded by a retake, or the photo was removed. Nothing to report.
        } catch {
            photoErrorMessage = "That photo could not be saved. The meal will be kept without it."
        }
        self.storeTask = nil
        isStoringPhoto = false
    }

    func removePhoto() {
        storeTask?.cancel()
        storeTask = nil
        isStoringPhoto = false
        previewImageData = nil
        photoErrorMessage = nil
        draft.removePhoto()
    }
}
