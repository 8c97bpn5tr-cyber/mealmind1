import Foundation

struct MealEntry: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var details: String
    var grams: Int
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var date: Date = Date()
    var photoFilename: String? = nil
    var source: String = "manual" // "ai" or "manual"

    var caloriesInt: Int { Int(calories.rounded()) }
    var proteinInt: Int { Int(protein.rounded()) }
    var carbsInt: Int { Int(carbs.rounded()) }
    var fatInt: Int { Int(fat.rounded()) }

    var timeString: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    var dayString: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }
}

struct NutritionTotals: Equatable {
    var calories: Double = 0
    var protein: Double = 0
    var carbs: Double = 0
    var fat: Double = 0

    static let zero = NutritionTotals()

    mutating func add(_ meal: MealEntry) {
        calories += meal.calories
        protein += meal.protein
        carbs += meal.carbs
        fat += meal.fat
    }

    var caloriesInt: Int { Int(calories.rounded()) }
    var proteinInt: Int { Int(protein.rounded()) }
    var carbsInt: Int { Int(carbs.rounded()) }
    var fatInt: Int { Int(fat.rounded()) }
}

struct ChatMessage: Identifiable, Codable, Equatable {
    enum Role: String, Codable {
        case user
        case assistant
        case system
    }

    var id: UUID = UUID()
    var role: Role
    var text: String
    var date: Date = Date()
}
