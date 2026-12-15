import SwiftUI

struct MealDetailView: View {
    @EnvironmentObject var store: MealStore
    @Environment(\.dismiss) private var dismiss

    let meal: MealEntry
    @State private var showDeleteConfirm = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let filename = meal.photoFilename, let uiImage = store.loadPhoto(filename: filename) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity)
                            .frame(height: 260)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text(meal.name)
                            .font(.title2.weight(.bold))
                        Text("\(meal.dayString) at \(meal.timeString) · \(meal.grams) g")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        if meal.source == "ai" {
                            Label("AI estimated", systemImage: "sparkles")
                                .font(.caption)
                                .foregroundStyle(Color(red: 0.18, green: 0.66, blue: 0.42))
                        }
                    }

                    HStack(spacing: 12) {
                        NutritionPill(label: "Calories", value: "\(meal.caloriesInt)", unit: "kcal", color: .green)
                        NutritionPill(label: "Protein", value: "\(meal.proteinInt)", unit: "g", color: .blue)
                    }
                    HStack(spacing: 12) {
                        NutritionPill(label: "Carbs", value: "\(meal.carbsInt)", unit: "g", color: .orange)
                        NutritionPill(label: "Fat", value: "\(meal.fatInt)", unit: "g", color: .pink)
                    }

                    if !meal.details.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("What you logged")
                                .font(.headline)
                            Text(meal.details)
                                .font(.body)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding()
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Label("Delete meal", systemImage: "trash")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .padding(.top, 8)
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Meal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog("Delete this meal?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                Button("Delete Meal", role: .destructive) {
                    store.deleteMeal(meal)
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will remove it from your log.")
            }
        }
    }
}

struct NutritionPill: View {
    let label: String
    let value: String
    let unit: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.title3.weight(.bold).monospacedDigit())
                Text(unit)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}
