# Building & Installing FaizDev Dashboard Without a Mac (Windows Guide)

Because Apple's iOS SDK and `xcodebuild` only run on macOS, you can compile, test, and package **FaizDev Dashboard** using free cloud macOS runners directly from Windows.

---

## Option A — GitHub Actions (Build, Run Tests & Download `.ipa`)

1. Create a **new GitHub repository** (e.g., `FaizDevDashboard`).
2. Upload the contents of `C:\Users\faizx\.gemini\antigravity\scratch\FaizDevDashboard` to the repository (`main` branch).
   - `.gitignore` already excludes `Config/Secrets.xcconfig` and build outputs.
3. *(Optional)* To enable YouTube Data API v3 in the build without committing your key:
   - Go to **GitHub Repo → Settings → Secrets and variables → Actions → New repository secret**.
   - Add `YOUTUBE_API_KEY` (or `YOUTUBE_PROXY_URL`).
4. Go to the **Actions** tab → **FaizDev Dashboard iOS CI**.
   - Every push to `main` (or manual **Run workflow**) automatically:
     1. Boots a `macos-15` runner with Xcode.
     2. Runs `FaizDevTests` and `FaizDevIntegrationTests` on the iOS Simulator.
     3. Builds an unsigned iOS `.ipa` artifact (`FaizDev-unsigned-ipa`).
5. Download `FaizDev-unsigned-ipa` from the finished workflow run's **Artifacts** section onto your Windows PC.

### Installing the Unsigned `.ipa` on Your iPhone from Windows
- Use **Sideloadly** or **AltStore** on Windows with your iPhone connected via USB:
  - **Free Apple ID (7-day sideload):** Works for testing UI, GPS Speedometer, Compass, OBD-II BLE, Media launching, and FaizDev Video. *(Note: WeatherKit, Widgets/App Groups, and CarPlay require a paid Apple Developer account.)*
  - **Paid Apple Developer Account:** Supports App Groups, Widgets, Live Activities, and WeatherKit once signed with your App ID.

---

## Option B — Codemagic (Signed TestFlight Release Without a Mac)

1. Connect your GitHub repository to **Codemagic** (uses [codemagic.yaml](file:///C:/Users/faizx/.gemini/antigravity/scratch/FaizDevDashboard/codemagic.yaml)).
2. Choose either:
   - `ios-unsigned-and-tests`: Runs all tests and exports `FaizDev-unsigned.ipa` with zero Apple Developer credentials.
   - `ios-release-testflight`: Link your App Store Connect API key in Codemagic to automatically sign `com.faizdev.dashboard` + `com.faizdev.dashboard.widgets` and publish directly to **TestFlight**—installable on your iPhone with zero Mac required.
