import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: MealStore
    @State private var showAPIKey = false
    @State private var draftAPIKey: String = ""
    @State private var draftGoal: String = ""
    @State private var draftCalories: String = ""

    var body: some View {
        NavigationStack {
            Form {
                apiKeySection
                goalsSection
                aboutSection
            }
            .navigationTitle("Settings")
            .onAppear {
                draftAPIKey = store.apiKey
                draftGoal = store.userGoal
                draftCalories = String(store.dailyCalorieGoal)
            }
        }
    }

    private var apiKeySection: some View {
        Section {
            HStack {
                if showAPIKey {
                    TextField("Paste your Gemini API key", text: $draftAPIKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(.footnote.monospaced())
                } else {
                    SecureField("Paste your Gemini API key", text: $draftAPIKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Button {
                    showAPIKey.toggle()
                } label: {
                    Image(systemName: showAPIKey ? "eye.slash" : "eye")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            Button("Save API Key") {
                store.apiKey = draftAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
            }

            if !store.apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Label("API key saved on this device", systemImage: "checkmark.circle.fill")
                    .font(.footnote)
                    .foregroundStyle(.green)
            }
        } header: {
            Text("AI (Gemini)")
        } footer: {
            VStack(alignment: .leading, spacing: 6) {
                Text("MealMind uses Google's Gemini API for meal analysis and the coach. You need a free API key.")
                Text("1. Open Google AI Studio and sign in.")
                Text("2. Create an API key (free tier).")
                Text("3. Paste it here.")
                Text("Your key is stored only on your device.")
            }
        }
    }

    private var goalsSection: some View {
        Section {
            HStack {
                Text("Daily calorie goal")
                Spacer()
                TextField("2000", text: $draftCalories)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 90)
                Text("kcal")
                    .foregroundStyle(.secondary)
            }
            .onChange(of: draftCalories) { newValue in
                let filtered = newValue.filter { $0.isNumber }
                if filtered != newValue { draftCalories = filtered }
                if let val = Int(filtered), val > 0 {
                    store.dailyCalorieGoal = val
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Your goal (for the coach)")
                    .font(.subheadline)
                TextField("e.g. Lose weight slowly, eat more protein", text: $draftGoal, axis: .vertical)
                    .lineLimit(2...4)
            }
            .onChange(of: draftGoal) { newValue in
                store.userGoal = newValue
            }
        } header: {
            Text("Goals")
        } footer: {
            Text("The coach uses your goal and today's logged meals to give personalized tips.")
        }
    }

    private var aboutSection: some View {
        Section {
            Link(destination: URL(string: "https://aistudio.google.com/apikey")!) {
                Label("Get a free Gemini API key", systemImage: "key.fill")
            }

            HStack {
                Text("Version")
                Spacer()
                Text("1.0.0")
                    .foregroundStyle(.secondary)
            }

            HStack {
                Text("Storage")
                Spacer()
                Text("On-device only")
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("About")
        } footer: {
            Text("MealMind stores your meals and chat on this device. When you use AI features, your meal description/photo and chat are sent to the Gemini API using your key.")
        }
    }
}
