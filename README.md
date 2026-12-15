# MealMind (iOS) — AI-powered meal tracker

MealMind is a native iPhone app (SwiftUI) that lets you log meals, estimate nutrition with AI, and chat with an AI coach. It’s designed to be built into an **unsigned `.ipa`** for free using GitHub Actions (no Mac required), then installed on your iPhone with **Sideloadly** (Windows) or AltStore.

## What it does
- **Log meals by description** (e.g. “2 eggs, toast with butter, and a banana”)
- **Log meals by photo** (camera or photo library) + optional description
- **Weight selector in grams** (slider + presets + manual input) so the AI estimates for the portion you actually ate
- **AI nutrition estimate** (calories, protein, carbs, fat) via **Google Gemini** (free API key)
- **Manual editing** — you can adjust any value before saving
- **Meal log + history** saved on-device (it remembers your meals)
- **AI Coach** chat that sees today’s logged meals and gives summaries/tips/suggestions
- **Daily calorie goal** and a personal goal used by the coach

## Free setup (the path you asked for)
This is the $0 path:

1. **AI coding/chat:** free (ChatGPT/Claude/Gemini web or app)
2. **Repo hosting:** GitHub free
3. **Build IPA:** GitHub Actions on a **public** repo (free macOS runner minutes)
4. **Install IPA:** Sideloadly on Windows + a free Apple ID (app must be refreshed every 7 days)

> Note: GitHub Actions macOS minutes are free for public repos. For private repos, macOS minutes use your free-tier allowance at a 10× multiplier and run out quickly.

---

## 1) Get a free Gemini API key (for the AI features)
1. Go to https://aistudio.google.com/apikey
2. Sign in with a Google account
3. Create an API key (free tier)
4. In the app: **Settings → paste the key → Save API Key**

The key is stored on your device only. When you use AI features, your meal text/photo and chat messages are sent to Gemini through your key.

---

## 2) Put this project on GitHub (from your Windows laptop tomorrow)
### Option A — easiest (GitHub website)
1. Create a new **public** repo on GitHub (e.g. `mealmind`).
2. Upload all the files from this folder to the repo (make sure the `.github/workflows/build-ipa.yml` file is included).

### Option B — Git (Windows PowerShell)
From inside this project folder:

```powershell
git init
git branch -M main
git add .
git commit -m "Initial MealMind app"
git remote add origin https://github.com/YOUR_USERNAME/mealmind.git
git push -u origin main
```

---

## 3) Build the unsigned IPA (free, no Mac)
Once the repo is on GitHub:

1. Open your repo on GitHub
2. Go to **Actions**
3. Click **Build unsigned iOS IPA**
4. Click **Run workflow**
5. Wait for the build to finish (a few minutes)
6. Open the completed run → **Artifacts** → download **`MealMind-unsigned-ipa`**
7. Unzip it to get `MealMind-unsigned.ipa`

You can also trigger this from the **GitHub mobile app** on your iPhone (Actions tab), but you’ll still need a computer to install the IPA on the phone.

---

## 4) Install the IPA on your iPhone 12 mini (Windows)
Use **Sideloadly** (free):

1. On Windows, install the non–Microsoft-Store versions of **iTunes** and **iCloud** (the ones Sideloadly recommends), then install **Sideloadly**.
2. Plug your iPhone 12 mini into the PC with a USB cable and tap **Trust** on the phone.
3. Open Sideloadly, drag `MealMind-unsigned.ipa` into it.
4. Enter your Apple ID when asked (this is used to sign the app for your device).
5. Click **Start** to install.
6. On the iPhone: **Settings → General → VPN & Device Management** → trust your developer profile. If iOS asks, enable **Developer Mode**.

### Free Apple ID limits
- The app expires after **7 days** (reinstall/refresh with Sideloadly to keep using it).
- Free Apple IDs are limited to a small number of app IDs at a time.
- A paid Apple Developer account ($99/year) removes the 7-day limit, but it’s not required.

---

## 5) Use the app
1. Open **Settings** in MealMind and paste your free Gemini API key.
2. Tap **Today → +** to add a meal.
3. Type what you ate, optionally add a photo, set the **grams** (weight) of your portion.
4. Tap **Analyze with AI** to estimate calories/protein/carbs/fat.
5. Adjust anything if needed, then tap **Save**.
6. Open the **Coach** tab for a daily summary, tips, or meal suggestions.

> AI estimates are approximate. You can always edit the numbers before saving.

---

## Project structure
```
MealMind/
  project.yml                      # XcodeGen project spec
  .github/workflows/build-ipa.yml  # GitHub Actions build (unsigned IPA)
  MealMind/
    MealMindApp.swift
    ContentView.swift
    Models/Meal.swift
    Store/MealStore.swift
    Services/GeminiService.swift
    Views/
      TodayView.swift
      AddMealView.swift
      MealDetailView.swift
      HistoryView.swift
      CoachView.swift
      SettingsView.swift
    Components/CameraPicker.swift
    Assets.xcassets/
```

## Customize
- **Bundle ID:** change `com.mealmind.app` in `project.yml` and in the workflow.
- **App name:** change `CFBundleDisplayName` in `project.yml`.
- **Default calorie goal:** change `dailyCalorieGoal` default in `MealStore.swift`.
- **Gemini model:** change `model` in `Services/GeminiService.swift` (default: `gemini-2.5-flash-lite`).

## Notes
- The built IPA is **unsigned**. It must be signed by Sideloadly/AltStore before it will install.
- Your meals and chat history are stored locally on the device.
- This project uses XcodeGen on the GitHub Actions runner to generate the `.xcodeproj` during the build.
