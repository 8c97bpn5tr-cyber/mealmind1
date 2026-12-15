import SwiftUI

struct TodayView: View {
    @EnvironmentObject var store: MealStore
    @State private var showingAddMeal = false
    @State private var selectedMeal: MealEntry?

    private var todaysMeals: [MealEntry] {
        store.meals(for: Date())
    }

    private var totals: NutritionTotals {
        store.totals(for: Date())
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    summaryCard
                    macrosRow
                    mealsSection
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Today")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAddMeal = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                    }
                    .accessibilityLabel("Add meal")
                }
            }
            .sheet(isPresented: $showingAddMeal) {
                AddMealView()
                    .environmentObject(store)
            }
            .sheet(item: $selectedMeal) { meal in
                MealDetailView(meal: meal)
                    .environmentObject(store)
            }
        }
    }

    private var summaryCard: some View {
        VStack(spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(Date(), style: .date)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("Calories")
                        .font(.headline)
                }
                Spacer()
                Text("\(totals.caloriesInt) / \(store.dailyCalorieGoal)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            let progress = store.dailyCalorieGoal > 0 ? min(totals.calories / Double(store.dailyCalorieGoal), 1.5) : 0
            let clamped = min(progress, 1.0)

            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.green.opacity(0.15))
                    .frame(height: 18)
                RoundedRectangle(cornerRadius: 10)
                    .fill(progress > 1.0 ? Color.orange : Color(red: 0.18, green: 0.66, blue: 0.42))
                    .frame(width: max(0, CGFloat(clamped)) * barWidth, height: 18)
                    .animation(.easeInOut(duration: 0.3), value: clamped)
            }
            .frame(maxWidth: .infinity)
            .overlay(
                GeometryReader { geo in
                    Color.clear
                        .preference(key: BarWidthKey.self, value: geo.size.width)
                }
            )
            .onPreferenceChange(BarWidthKey.self) { barWidth = $0 }

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(totals.caloriesInt)")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                    Text("kcal eaten")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    let remaining = store.dailyCalorieGoal - totals.caloriesInt
                    Text("\(max(remaining, 0))")
                        .font(.system(size: 28, weight: .semibold, design: .rounded))
                        .foregroundStyle(remaining < 0 ? .orange : .primary)
                    Text(remaining < 0 ? "kcal over" : "kcal left")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    @State private var barWidth: CGFloat = 300

    private var macrosRow: some View {
        HStack(spacing: 12) {
            MacroCard(title: "Protein", value: totals.proteinInt, unit: "g", color: .blue, icon: "fish.fill")
            MacroCard(title: "Carbs", value: totals.carbsInt, unit: "g", color: .orange, icon: "leaf.fill")
            MacroCard(title: "Fat", value: totals.fatInt, unit: "g", color: .pink, icon: "drop.fill")
        }
    }

    private var mealsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Meals")
                    .font(.headline)
                Spacer()
                Button {
                    showingAddMeal = true
                } label: {
                    Label("Add meal", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                }
            }

            if todaysMeals.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "fork.knife.circle")
                        .font(.system(size: 44))
                        .foregroundStyle(.secondary)
                    Text("No meals logged today")
                        .font(.headline)
                    Text("Tap “Add meal” to log what you ate. You can type a description, add a photo, and let AI estimate the nutrition.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
                .padding(.horizontal)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 18))
            } else {
                VStack(spacing: 10) {
                    ForEach(todaysMeals) { meal in
                        Button {
                            selectedMeal = meal
                        } label: {
                            MealRowView(meal: meal)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

private struct BarWidthKey: PreferenceKey {
    static var defaultValue: CGFloat = 300
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

struct MacroCard: View {
    let title: String
    let value: Int
    let unit: String
    let color: Color
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundStyle(color)
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(value)")
                    .font(.title3.weight(.bold).monospacedDigit())
                Text(unit)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct MealRowView: View {
    @EnvironmentObject var store: MealStore
    let meal: MealEntry

    var body: some View {
        HStack(spacing: 12) {
            if let filename = meal.photoFilename, let uiImage = store.loadPhoto(filename: filename) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 56, height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.green.opacity(0.12))
                    Image(systemName: "fork.knife")
                        .foregroundStyle(Color(red: 0.18, green: 0.66, blue: 0.42))
                }
                .frame(width: 56, height: 56)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(meal.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text("\(meal.grams) g · \(meal.timeString)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text("\(meal.caloriesInt) kcal")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text("P \(meal.proteinInt) · C \(meal.carbsInt) · F \(meal.fatInt)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}


