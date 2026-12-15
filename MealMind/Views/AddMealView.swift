import SwiftUI
import PhotosUI
import UIKit

struct AddMealView: View {
    @EnvironmentObject var store: MealStore
    @Environment(\.dismiss) private var dismiss

    @State private var descriptionText: String = ""
    @State private var grams: Int = 250
    @State private var gramsText: String = "250"

    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var selectedImage: UIImage?
    @State private var showingCamera = false

    @State private var isAnalyzing = false
    @State private var analysisError: String?
    @State private var analysisNotes: String?

    // Editable result fields
    @State private var name: String = ""
    @State private var calories: String = ""
    @State private var protein: String = ""
    @State private var carbs: String = ""
    @State private var fat: String = ""
    @State private var mealDate: Date = Date()

    @State private var showValidationAlert = false
    @State private var validationMessage = ""

    private let gramPresets = [100, 150, 200, 250, 300, 400, 500]

    var body: some View {
        NavigationStack {
            Form {
                mealDescriptionSection
                photoSection
                portionSection
                analyzeSection
                resultSection
                dateSection
            }
            .navigationTitle("Add Meal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") { saveMeal() }
                        .fontWeight(.semibold)
                }
            }
            .onChange(of: selectedPhotoItem) { newItem in
                Task { await loadPhoto(from: newItem) }
            }
            .sheet(isPresented: $showingCamera) {
                CameraPicker(image: $selectedImage)
                    .ignoresSafeArea()
            }
            .alert("Can't save yet", isPresented: $showValidationAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(validationMessage)
            }
        }
    }

    // MARK: - Sections

    private var mealDescriptionSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                Text("What did you eat?")
                    .font(.subheadline.weight(.medium))
                TextEditor(text: $descriptionText)
                    .frame(minHeight: 90)
                    .overlay(alignment: .topLeading) {
                        if descriptionText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text("e.g. 2 eggs, toast with butter, and a banana")
                                .foregroundStyle(.tertiary)
                                .padding(.top, 8)
                                .padding(.leading, 5)
                                .allowsHitTesting(false)
                        }
                    }
            }
        } header: {
            Text("Meal")
        } footer: {
            Text("Describe your meal in plain words. The more detail, the better the AI estimate.")
        }
    }

    private var photoSection: some View {
        Section {
            if let image = selectedImage {
                HStack {
                    Spacer()
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 180, height: 180)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(alignment: .topTrailing) {
                            Button {
                                selectedImage = nil
                                selectedPhotoItem = nil
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(.white, .black.opacity(0.6))
                            }
                            .padding(6)
                        }
                    Spacer()
                }
                .padding(.vertical, 4)
            }

            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                Label(selectedImage == nil ? "Choose Photo" : "Change Photo", systemImage: "photo.on.rectangle")
            }

            Button {
                showingCamera = true
            } label: {
                Label("Take Photo", systemImage: "camera")
            }
        } header: {
            Text("Photo (optional)")
        } footer: {
            Text("Add a photo so the AI can recognize the food. You can also log with description only.")
        }
    }

    private var portionSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Weight")
                        .font(.subheadline.weight(.medium))
                    Spacer()
                    HStack(spacing: 6) {
                        TextField("g", text: $gramsText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 70)
                            .padding(.vertical, 8)
                            .padding(.horizontal, 10)
                            .background(Color(.tertiarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .onChange(of: gramsText) { newValue in
                                let filtered = newValue.filter { $0.isNumber }
                                if filtered != newValue { gramsText = filtered }
                                if let val = Int(filtered) {
                                    grams = min(max(val, 1), 3000)
                                }
                            }
                        Text("g")
                            .foregroundStyle(.secondary)
                    }
                }

                Slider(
                    value: Binding(
                        get: { Double(grams) },
                        set: { newValue in
                            grams = Int(newValue)
                            gramsText = "\(grams)"
                        }
                    ),
                    in: 10...1500,
                    step: 5
                )
                .tint(Color(red: 0.18, green: 0.66, blue: 0.42))

                HStack {
                    Text("10 g")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("1500 g")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(gramPresets, id: \.self) { preset in
                            Button {
                                grams = preset
                                gramsText = "\(preset)"
                            } label: {
                                Text("\(preset) g")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(grams == preset ? Color(red: 0.18, green: 0.66, blue: 0.42) : Color(.tertiarySystemGroupedBackground))
                                    .foregroundStyle(grams == preset ? .white : .primary)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
            .padding(.vertical, 4)
        } header: {
            Text("Portion size")
        } footer: {
            Text("Set the total weight of your portion in grams. The AI uses this to estimate nutrition.")
        }
    }

    private var analyzeSection: some View {
        Section {
            Button {
                Task { await analyzeMeal() }
            } label: {
                HStack {
                    Spacer()
                    if isAnalyzing {
                        ProgressView()
                            .padding(.trailing, 8)
                        Text("Analyzing...")
                            .fontWeight(.semibold)
                    } else {
                        Image(systemName: "sparkles")
                        Text("Analyze with AI")
                            .fontWeight(.semibold)
                    }
                    Spacer()
                }
            }
            .disabled(isAnalyzing || (descriptionText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && selectedImage == nil))

            if let error = analysisError {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }

            if let notes = analysisNotes, !notes.isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "info.circle")
                        .foregroundStyle(.secondary)
                    Text(notes)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        } footer: {
            if store.apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text("Tip: add your free Gemini API key in Settings to enable AI analysis. You can still log meals manually below.")
            }
        }
    }

    private var resultSection: some View {
        Section {
            HStack {
                Text("Name")
                Spacer()
                TextField("Meal name", text: $name)
                    .multilineTextAlignment(.trailing)
            }

            nutritionField(label: "Calories", value: $calories, unit: "kcal")
            nutritionField(label: "Protein", value: $protein, unit: "g")
            nutritionField(label: "Carbs", value: $carbs, unit: "g")
            nutritionField(label: "Fat", value: $fat, unit: "g")
        } header: {
            Text("Nutrition (editable)")
        } footer: {
            Text("Fill this in manually, or use “Analyze with AI” above to estimate it. You can always adjust before saving.")
        }
    }

    private var dateSection: some View {
        Section {
            DatePicker("Date & time", selection: $mealDate)
        } header: {
            Text("When")
        }
    }

    private func nutritionField(label: String, value: Binding<String>, unit: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            TextField("0", text: value)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 90)
            Text(unit)
                .foregroundStyle(.secondary)
                .frame(width: 36, alignment: .leading)
        }
    }

    // MARK: - Actions

    private func loadPhoto(from item: PhotosPickerItem?) async {
        guard let item = item else { return }
        do {
            if let data = try await item.loadTransferable(type: Data.self),
               let image = UIImage(data: data) {
                await MainActor.run {
                    selectedImage = image
                }
            }
        } catch {
            await MainActor.run {
                analysisError = "Couldn't load the selected photo."
            }
        }
    }

    private func analyzeMeal() async {
        let trimmed = descriptionText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty || selectedImage != nil else { return }

        isAnalyzing = true
        analysisError = nil
        analysisNotes = nil

        let description = trimmed.isEmpty ? "Food in the photo" : trimmed

        do {
            let result = try await GeminiService.shared.analyzeMeal(
                description: description,
                grams: grams,
                image: selectedImage,
                apiKey: store.apiKey
            )
            await MainActor.run {
                name = result.name
                calories = formatNumber(result.calories)
                protein = formatNumber(result.protein)
                carbs = formatNumber(result.carbs)
                fat = formatNumber(result.fat)
                analysisNotes = result.notes
                isAnalyzing = false
            }
        } catch {
            await MainActor.run {
                analysisError = error.localizedDescription
                isAnalyzing = false
                if name.isEmpty {
                    name = trimmed.isEmpty ? "Meal" : String(trimmed.prefix(40))
                }
            }
        }
    }

    private func saveMeal() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedDesc = descriptionText.trimmingCharacters(in: .whitespacesAndNewlines)

        let cal = Double(calories.replacingOccurrences(of: ",", with: ".")) ?? 0
        let pro = Double(protein.replacingOccurrences(of: ",", with: ".")) ?? 0
        let carb = Double(carbs.replacingOccurrences(of: ",", with: ".")) ?? 0
        let fatVal = Double(fat.replacingOccurrences(of: ",", with: ".")) ?? 0

        let hasAnyNutrition = cal > 0 || pro > 0 || carb > 0 || fatVal > 0
        let hasDescription = !trimmedDesc.isEmpty
        let hasPhoto = selectedImage != nil
        let hasName = !trimmedName.isEmpty

        if !hasAnyNutrition && !hasDescription && !hasPhoto && !hasName {
            validationMessage = "Add a description or photo, then analyze with AI or enter nutrition manually."
            showValidationAlert = true
            return
        }

        let finalName = trimmedName.isEmpty ? (trimmedDesc.isEmpty ? "Meal" : String(trimmedDesc.prefix(40))) : trimmedName

        var photoFilename: String? = nil
        if let image = selectedImage, let data = image.jpegData(compressionQuality: 0.75) {
            photoFilename = store.savePhoto(data: data)
        }

        let entry = MealEntry(
            name: finalName,
            details: trimmedDesc,
            grams: max(1, grams),
            calories: max(0, cal),
            protein: max(0, pro),
            carbs: max(0, carb),
            fat: max(0, fatVal),
            date: mealDate,
            photoFilename: photoFilename,
            source: analysisNotes == nil ? "manual" : "ai"
        )

        store.addMeal(entry)
        dismiss()
    }

    private func formatNumber(_ value: Double) -> String {
        if value.rounded() == value {
            return String(Int(value))
        }
        return String(format: "%.1f", value)
    }
}
