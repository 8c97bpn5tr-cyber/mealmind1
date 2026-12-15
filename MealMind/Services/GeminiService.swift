import Foundation
import UIKit

struct MealAnalysis: Codable {
    var name: String
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var notes: String
}

enum GeminiError: LocalizedError {
    case missingAPIKey
    case invalidURL
    case badResponse(String)
    case parseError(String)
    case networkError(String)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "No Gemini API key set. Open Settings and add your free key from Google AI Studio."
        case .invalidURL:
            return "Invalid API URL."
        case .badResponse(let message):
            return message
        case .parseError(let message):
            return "Couldn't read the AI response: \(message)"
        case .networkError(let message):
            return "Network error: \(message)"
        }
    }
}

final class GeminiService {
    static let shared = GeminiService()

    // A free-tier friendly model. You can change this in code if needed.
    private let model = "gemini-3.8-flash"
    private let baseURL = "https://generativelanguage.googleapis.com/v1beta/models"

    private init() {}

    // MARK: - Meal Analysis

    func analyzeMeal(description: String, grams: Int, image: UIImage?, apiKey: String) async throws -> MealAnalysis {
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw GeminiError.missingAPIKey }

        let prompt = """
        You are a nutrition estimator. Analyze this meal and estimate nutrition for the exact portion described.

        Meal description: \(description)
        Portion size: \(grams) grams (total portion weight)

        Return ONLY a single JSON object with exactly these keys:
        {
          "name": "short meal name",
          "calories": number,
          "protein": number,
          "carbs": number,
          "fat": number,
          "notes": "one short sentence with any assumption you made"
        }

        Rules:
        - calories in kcal, protein/carbs/fat in grams.
        - Estimate for the specified portion size (\(grams) g total). If the description implies a different amount, use the \(grams) g as the total weight.
        - Use realistic estimates.
        - Return JSON only. No markdown, no backticks, no extra text.
        """

        var parts: [[String: Any]] = [["text": prompt]]

        if let image = image, let jpeg = image.jpegData(compressionQuality: 0.7) {
            let base64 = jpeg.base64EncodedString()
            parts.append([
                "inlineData": [
                    "mimeType": "image/jpeg",
                    "data": base64
                ]
            ])
        }

        let body: [String: Any] = [
            "contents": [
                [
                    "role": "user",
                    "parts": parts
                ]
            ],
            "generationConfig": [
                "responseMimeType": "application/json",
                "thinkingConfig": [
                    "thinkingLevel": "LOW"
                ]
            ]
        ]

        let text = try await sendRequest(body: body, apiKey: key)
        return try parseMealAnalysis(from: text)
    }

    // MARK: - Coach

    func coachReply(
        messages: [ChatMessage],
        todaysMeals: [MealEntry],
        dailyGoal: Int,
        userGoal: String,
        apiKey: String
    ) async throws -> String {
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw GeminiError.missingAPIKey }

        let totals = todaysMeals.reduce(into: NutritionTotals.zero) { $0.add($1) }
        let mealList: String
        if todaysMeals.isEmpty {
            mealList = "No meals logged today yet."
        } else {
            mealList = todaysMeals.map { meal in
                "- \(meal.name) (\(meal.grams)g): \(meal.caloriesInt) kcal, P \(meal.proteinInt)g, C \(meal.carbsInt)g, F \(meal.fatInt)g"
            }.joined(separator: "\n")
        }

        let systemPrompt = """
        You are MealMind Coach, a friendly, practical nutrition coach inside a meal-tracking app.
        The user's goal: \(userGoal)
        Daily calorie goal: \(dailyGoal) kcal.

        Today's logged meals:
        \(mealList)

        Today's totals: \(totals.caloriesInt) kcal, Protein \(totals.proteinInt)g, Carbs \(totals.carbsInt)g, Fat \(totals.fatInt)g.

        Give helpful, specific, non-judgmental advice. Use the logged meals and totals when relevant.
        Keep replies concise and easy to read on a phone. Use short paragraphs or bullets when helpful.
        If the user asks for a daily summary, summarize what they ate and what remains vs the goal.
        Do not give medical diagnoses. For medical concerns, suggest a qualified professional.
        """

        // Map chat messages to Gemini contents. Keep last 20 for context.
        var contents: [[String: Any]] = []
        // Add system instruction as first user+model exchange is not needed; use system_instruction.
        let recent = Array(messages.suffix(20))
        for msg in recent {
            let role = msg.role == .user ? "user" : "model"
            contents.append([
                "role": role,
                "parts": [["text": msg.text]]
            ])
        }

        // Ensure there's at least one user message
        if contents.isEmpty {
            contents.append([
                "role": "user",
                "parts": [["text": "Give me a quick summary of my day so far and one tip."]]
            ])
        }

        let body: [String: Any] = [
            "systemInstruction": [
                "parts": [["text": systemPrompt]]
            ],
            "contents": contents,
            "generationConfig": [
                "maxOutputTokens": 4096,
                "thinkingConfig": [
                    "thinkingLevel": "LOW"
                ]
            ]
        ]

        return try await sendRequest(body: body, apiKey: key)
    }

    // MARK: - Network

    private func sendRequest(body: [String: Any], apiKey: String) async throws -> String {
        guard let url = URL(string: "\(baseURL)/\(model):generateContent?key=\(apiKey)") else {
            throw GeminiError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.timeoutInterval = 60

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw GeminiError.networkError(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw GeminiError.badResponse("No HTTP response.")
        }

        guard (200...299).contains(http.statusCode) else {
            let message = parseAPIError(data: data, statusCode: http.statusCode)
            throw GeminiError.badResponse(message)
        }

        guard
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            let candidates = json["candidates"] as? [[String: Any]],
            let first = candidates.first,
            let content = first["content"] as? [String: Any],
            let parts = content["parts"] as? [[String: Any]]
        else {
            throw GeminiError.badResponse("Unexpected response from Gemini.")
        }

        let text = parts.compactMap { $0["text"] as? String }.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty {
            throw GeminiError.badResponse("Gemini returned an empty response.")
        }
        return text
    }

    private func parseAPIError(data: Data, statusCode: Int) -> String {
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let error = json["error"] as? [String: Any],
           let message = error["message"] as? String {
            return "Gemini error (\(statusCode)): \(message)"
        }
        let raw = String(data: data, encoding: .utf8) ?? ""
        if raw.isEmpty {
            return "Gemini error (\(statusCode))."
        }
        return "Gemini error (\(statusCode)): \(raw.prefix(300))"
    }

    private func parseMealAnalysis(from text: String) throws -> MealAnalysis {
        // Strip markdown fences if the model included them
        var cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("```") {
            cleaned = cleaned
                .replacingOccurrences(of: "```json", with: "")
                .replacingOccurrences(of: "```", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }

        guard let data = cleaned.data(using: .utf8) else {
            throw GeminiError.parseError("Response was not valid text.")
        }

        // Try direct decode
        if let analysis = try? JSONDecoder().decode(MealAnalysis.self, from: data) {
            return analysis.normalized()
        }

        // Try to extract JSON object from surrounding text
        if let start = cleaned.firstIndex(of: "{"),
           let end = cleaned.lastIndex(of: "}"),
           start < end {
            let slice = String(cleaned[start...end])
            if let sliceData = slice.data(using: .utf8),
               let analysis = try? JSONDecoder().decode(MealAnalysis.self, from: sliceData) {
                return analysis.normalized()
            }
        }

        throw GeminiError.parseError("Could not parse nutrition JSON. Raw: \(cleaned.prefix(200))")
    }
}

private extension MealAnalysis {
    func normalized() -> MealAnalysis {
        MealAnalysis(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Meal" : name,
            calories: max(0, calories),
            protein: max(0, protein),
            carbs: max(0, carbs),
            fat: max(0, fat),
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }
}
