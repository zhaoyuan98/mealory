import SwiftUI

/// One form for both create and edit — the same fields, the same validation, and no
/// second place for the two to drift apart.
///
/// Rating comes first because it is the only thing no model can infer, and from M4 it
/// must be usable before analysis has returned anything.
struct MealFormView: View {
    enum Mode {
        case create
        case edit

        var title: String {
            switch self {
            case .create: return "New Meal"
            case .edit: return "Edit Meal"
            }
        }
    }

    let mode: Mode
    @Binding var draft: ExperienceDraft
    let onSave: () -> Void
    let onCancel: () -> Void
    /// Absent when there is nowhere to put a photo — the form is usable without one.
    var photoSlot: PhotoSlot?

    @State private var priceText: String = ""
    @State private var tagsText: String = ""

    var body: some View {
        NavigationStack {
            Form {
                photoSection
                ratingSection
                whatSection
                whereSection
                whenSection
                notesSection
            }
            .navigationTitle(mode.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel", action: onCancel)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        commitTextFields()
                        onSave()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                priceText = PriceFormatting.userInput(fromMinorUnits: draft.priceMinorUnits)
                tagsText = TagsText.userInput(fromTags: draft.tags)
            }
        }
    }

    @ViewBuilder
    private var photoSection: some View {
        if let photoSlot {
            Section {
                PhotoSlotView(slot: photoSlot)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }
        }
    }

    /// First, because it is the only field no model can ever infer — and from M4 it has to
    /// be tappable before analysis has returned anything at all.
    private var ratingSection: some View {
        Section {
            StarRatingPicker(rating: $draft.rating)
                .padding(.vertical, 4)
        } header: {
            Text("How was it?")
        }
    }

    private var whatSection: some View {
        Section("What") {
            TextField("Food name", text: $draft.foodName)
                .onChange(of: draft.foodName) {
                    draft.markEdited(.foodName)
                }

            TextField("Cuisine", text: optionalBinding(for: \.cuisine))
                .onChange(of: draft.cuisine) {
                    draft.markEdited(.cuisine)
                }

            TextField("Category", text: optionalBinding(for: \.category))
                .onChange(of: draft.category) {
                    draft.markEdited(.category)
                }

            Picker("Meal", selection: $draft.mealType) {
                Text("Not set").tag(MealType?.none)
                ForEach(MealType.allCases, id: \.self) { mealType in
                    Text(mealType.displayName).tag(MealType?.some(mealType))
                }
            }
            .onChange(of: draft.mealType) {
                draft.markEdited(.mealType)
            }
        }
    }

    private var whereSection: some View {
        Section("Where") {
            TextField("Restaurant", text: $draft.restaurantName)
                .onChange(of: draft.restaurantName) {
                    draft.markEdited(.restaurantName)
                }
            // Automatic nearby-place suggestions arrive in Phase 5. Until then this
            // field is the whole restaurant story, which is why it stays plain text.
        }
    }

    private var whenSection: some View {
        Section("When") {
            DatePicker("Eaten", selection: $draft.timestamp)
        }
    }

    private var notesSection: some View {
        Section("Notes") {
            TextField("Tags, comma separated", text: $tagsText)
                .onChange(of: tagsText) {
                    draft.tags = TagsText.tags(fromUserInput: tagsText)
                    draft.markEdited(.tags)
                }

            TextField("Price", text: $priceText)
                .keyboardType(.decimalPad)
                .onChange(of: priceText) {
                    draft.priceMinorUnits = PriceFormatting.minorUnits(fromUserInput: priceText)
                }

            TextField("What did you think?", text: $draft.feedback, axis: .vertical)
                .lineLimit(3...8)
        }
    }

    /// Applies whatever is still sitting in the text fields, in case Save is tapped
    /// before `onChange` has fired for the field being edited.
    private func commitTextFields() {
        draft.tags = TagsText.tags(fromUserInput: tagsText)
        draft.priceMinorUnits = PriceFormatting.minorUnits(fromUserInput: priceText)
    }

    /// `TextField` needs a non-optional String; the draft stores nil for "absent".
    private func optionalBinding(
        for keyPath: WritableKeyPath<ExperienceDraft, String?>
    ) -> Binding<String> {
        return Binding(
            get: {
                return draft[keyPath: keyPath] ?? ""
            },
            set: { newValue in
                let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.isEmpty {
                    draft[keyPath: keyPath] = nil
                } else {
                    draft[keyPath: keyPath] = newValue
                }
            }
        )
    }
}

#Preview {
    @Previewable @State var draft = ExperienceDraft.new(at: Date())
    return MealFormView(mode: .create, draft: $draft, onSave: {}, onCancel: {})
}
