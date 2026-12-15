import SwiftUI

struct HistoryView: View {
    @EnvironmentObject var store: MealStore

    private var groups: [(day: Date, meals: [MealEntry])] {
        store.groupedByDay()
    }

    var body: some View {
        NavigationStack {
            Group {
                if groups.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "calendar.badge.clock")
                            .font(.system(size: 48))
                            .foregroundStyle(.secondary)
                        Text("No history yet")
                            .font(.headline)
                        Text("Meals you log will show up here by day.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                } else {
                    List {
                        ForEach(groups, id: \.day) { group in
                            Section {
                                ForEach(group.meals) { meal in
                                    HStack(spacing: 12) {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(meal.name)
                                                .font(.subheadline.weight(.medium))
                                            Text("\(meal.grams) g · \(meal.timeString)")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        VStack(alignment: .trailing, spacing: 3) {
                                            Text("\(meal.caloriesInt) kcal")
                                                .font(.subheadline.weight(.semibold))
                                            Text("P\(meal.proteinInt) C\(meal.carbsInt) F\(meal.fatInt)")
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    .padding(.vertical, 2)
                                }
                                .onDelete { offsets in
                                    store.deleteMeals(at: offsets, in: group.meals)
                                }
                            } header: {
                                let totals = group.meals.reduce(into: NutritionTotals.zero) { $0.add($1) }
                                HStack {
                                    Text(dayLabel(group.day))
                                    Spacer()
                                    Text("\(totals.caloriesInt) kcal")
                                        .font(.caption.weight(.semibold))
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("History")
        }
    }

    private func dayLabel(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Today" }
        if calendar.isDateInYesterday(date) { return "Yesterday" }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}


