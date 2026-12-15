import Foundation
import SwiftUI
import UIKit

@MainActor
final class MealStore: ObservableObject {
    @Published var meals: [MealEntry] = [] {
        didSet { saveMeals() }
    }
    @Published var dailyCalorieGoal: Int {
        didSet { UserDefaults.standard.set(dailyCalorieGoal, forKey: Keys.calorieGoal) }
    }
    @Published var apiKey: String {
        didSet { UserDefaults.standard.set(apiKey, forKey: Keys.apiKey) }
    }
    @Published var userGoal: String {
        didSet { UserDefaults.standard.set(userGoal, forKey: Keys.userGoal) }
    }
    @Published var coachMessages: [ChatMessage] = [] {
        didSet { saveChat() }
    }

    private enum Keys {
        static let calorieGoal = "dailyCalorieGoal"
        static let apiKey = "geminiApiKey"
        static let userGoal = "userGoal"
    }

    private let fileManager = FileManager.default

    private var mealsURL: URL {
        documentsDirectory.appendingPathComponent("meals.json")
    }

    private var chatURL: URL {
        documentsDirectory.appendingPathComponent("coach_chat.json")
    }

    private var photosDirectory: URL {
        documentsDirectory.appendingPathComponent("MealPhotos", isDirectory: true)
    }

    private var documentsDirectory: URL {
        fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    init() {
        let savedGoal = UserDefaults.standard.integer(forKey: Keys.calorieGoal)
        self.dailyCalorieGoal = savedGoal == 0 ? 2000 : savedGoal
        self.apiKey = UserDefaults.standard.string(forKey: Keys.apiKey) ?? ""
        self.userGoal = UserDefaults.standard.string(forKey: Keys.userGoal) ?? "Eat balanced, healthy meals"
        createPhotosDirectoryIfNeeded()
        loadMeals()
        loadChat()
    }

    // MARK: - Meals

    func addMeal(_ meal: MealEntry) {
        meals.insert(meal, at: 0)
    }

    func updateMeal(_ meal: MealEntry) {
        if let index = meals.firstIndex(where: { $0.id == meal.id }) {
            meals[index] = meal
        }
    }

    func deleteMeal(_ meal: MealEntry) {
        if let filename = meal.photoFilename {
            deletePhoto(filename: filename)
        }
        meals.removeAll { $0.id == meal.id }
    }

    func deleteMeals(at offsets: IndexSet, in dayMeals: [MealEntry]) {
        let toDelete = offsets.map { dayMeals[$0] }
        for meal in toDelete {
            deleteMeal(meal)
        }
    }

    func meals(for day: Date) -> [MealEntry] {
        let calendar = Calendar.current
        return meals
            .filter { calendar.isDate($0.date, inSameDayAs: day) }
            .sorted { $0.date > $1.date }
    }

    func totals(for day: Date) -> NutritionTotals {
        meals(for: day).reduce(into: NutritionTotals.zero) { partial, meal in
            partial.add(meal)
        }
    }

    func groupedByDay() -> [(day: Date, meals: [MealEntry])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: meals) { meal in
            calendar.startOfDay(for: meal.date)
        }
        return grouped
            .map { (day: $0.key, meals: $0.value.sorted { $0.date > $1.date }) }
            .sorted { $0.day > $1.day }
    }

    // MARK: - Photos

    func savePhoto(data: Data) -> String? {
        createPhotosDirectoryIfNeeded()
        let filename = UUID().uuidString + ".jpg"
        let url = photosDirectory.appendingPathComponent(filename)
        do {
            try data.write(to: url, options: .atomic)
            return filename
        } catch {
            print("Failed to save photo: \(error)")
            return nil
        }
    }

    func loadPhoto(filename: String) -> UIImage? {
        let url = photosDirectory.appendingPathComponent(filename)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    func photoURL(filename: String) -> URL {
        photosDirectory.appendingPathComponent(filename)
    }

    func deletePhoto(filename: String) {
        let url = photosDirectory.appendingPathComponent(filename)
        try? fileManager.removeItem(at: url)
    }

    // MARK: - Chat

    func addChatMessage(_ message: ChatMessage) {
        coachMessages.append(message)
    }

    func clearChat() {
        coachMessages = []
    }

    // MARK: - Persistence

    private func createPhotosDirectoryIfNeeded() {
        if !fileManager.fileExists(atPath: photosDirectory.path) {
            try? fileManager.createDirectory(at: photosDirectory, withIntermediateDirectories: true)
        }
    }

    private func loadMeals() {
        guard fileManager.fileExists(atPath: mealsURL.path) else { return }
        do {
            let data = try Data(contentsOf: mealsURL)
            let decoded = try JSONDecoder().decode([MealEntry].self, from: data)
            meals = decoded
        } catch {
            print("Failed to load meals: \(error)")
            meals = []
        }
    }

    private func saveMeals() {
        do {
            let data = try JSONEncoder().encode(meals)
            try data.write(to: mealsURL, options: .atomic)
        } catch {
            print("Failed to save meals: \(error)")
        }
    }

    private func loadChat() {
        guard fileManager.fileExists(atPath: chatURL.path) else { return }
        do {
            let data = try Data(contentsOf: chatURL)
            let decoded = try JSONDecoder().decode([ChatMessage].self, from: data)
            coachMessages = decoded
        } catch {
            print("Failed to load chat: \(error)")
            coachMessages = []
        }
    }

    private func saveChat() {
        // Keep chat history bounded
        let trimmed = Array(coachMessages.suffix(100))
        do {
            let data = try JSONEncoder().encode(trimmed)
            try data.write(to: chatURL, options: .atomic)
        } catch {
            print("Failed to save chat: \(error)")
        }
    }
}
