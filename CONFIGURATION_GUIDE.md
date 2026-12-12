# FaizDev Dashboard — Configuration, Capabilities & Xcode Guide

**Project Name:** FaizDev Dashboard  
**App Name:** FaizDev  
**Video Module:** FaizDev Video  
**Tagline:** Drive Smart. Live Connected.

---

## 1. Project Identifiers
- **Main App Bundle ID:** `com.faizdev.dashboard`
- **Widget & Live Activity Bundle ID:** `com.faizdev.dashboard.widgets`
- **App Group Identifier:** `group.com.faizdev.dashboard.shared`
- **Minimum iOS Deployment Target:** `iOS 17.0`

*(If you change the bundle ID to match your Apple Developer Team, update both the main target and `FaizDevWidgets` prefix, plus the App Group ID in `UserPreferences.swift`, `FaizDevWidgets.swift`, and both `.entitlements` files.)*

---

## 2. Apple Developer Capabilities Required

| Capability | Target(s) | Notes |
| :--- | :--- | :--- |
| **App Groups** (`group.com.faizdev.dashboard.shared`) | `FaizDev`, `FaizDevWidgets` | Shares live snapshot & settings between app and widgets. |
| **WeatherKit** (`com.apple.developer.weatherkit`) | `FaizDev` | Requires paid Apple Developer Program membership + WeatherKit enabled on your App ID in Developer Portal. |
| **Background Modes** (`location`) | `FaizDev` | Enabled only when user activates background trip tracking with "Always" Location permission. |
| **Live Activities** (`NSSupportsLiveActivities = YES`) | `FaizDev` | Configured in `FaizDev/Resources/Info.plist`. |
| **CarPlay** (`com.apple.developer.carplay-driving-task` / `carplay-audio`) | `FaizDev` | **Requires Apple approval.** Template provided in `FaizDev/Resources/Entitlements/FaizDev-CarPlay.entitlements.template`. Do not add to `FaizDev.entitlements` until Apple approves your App ID. |
| **CarPlay Video** | Separate approved target / entitlement | **Restricted by Apple.** `CarPlayVideoSceneDelegate` enforces parked-only checks and stays disabled unless `FAIZDEV_CARPLAY_VIDEO_ENTITLED` is `true` and Apple approves the entitlement. |

---

## 3. Permissions (`Info.plist`)
Configured in `FaizDev/Resources/Info.plist`:
- `NSLocationWhenInUseUsageDescription` — GPS speed, trip distance, WeatherKit local weather, Compass heading.
- `NSLocationAlwaysAndWhenInUseUsageDescription` — Background trip recording when opted in by user.
- `NSBluetoothAlwaysUsageDescription` — BLE ELM327 OBD-II scanning & PID `010D` vehicle speed.
- `NSMotionUsageDescription` — CoreMotion compass calibration & magnetic interference detection.
- `LSApplicationQueriesSchemes` — `spotify`, `youtube`, `youtubemusic` for app installation detection and launching.

---

## 4. External API Keys & Secure Configuration

### YouTube Data API v3 (FaizDev Video)
1. Copy `Config/Secrets.xcconfig.example` to `Config/Secrets.xcconfig` (already gitignored).
2. Add either:
   - `YOUTUBE_API_KEY = <your-google-cloud-youtube-data-api-v3-key>` (for local development), **OR**
   - `YOUTUBE_PROXY_URL = https://your-proxy.example.com/youtube/v3` (recommended for production so keys are never shipped in the binary).
3. In Xcode, attach `Config/Secrets.xcconfig` to your Debug/Release build configurations (or pass `FAIZDEV_YOUTUBE_API_KEY` via Scheme Environment Variables).

### Spotify (Optional App Remote / Web API)
- Spotify launching and search deep links work without keys.
- Live playback control and currently playing metadata from Spotify require a Spotify Developer `SPOTIFY_CLIENT_ID` and linking the official Spotify iOS SDK (`SpotifyiOS.xcframework`).

---

## 5. External Hardware Requirements
- **BLE OBD-II Adapter (ELM327 BLE)**: Standard CoreBluetooth supports BLE GATT adapters only. Classic Bluetooth SPP-only adapters cannot be accessed via `CoreBluetooth` on iOS without MFi certification.
- **Physical iPhone**: GPS, Compass magnetometer, BLE OBD-II, WeatherKit, and Live Activities require a physical iOS device for full sensor testing.

---

## 6. Opening and Building in Xcode (macOS)
1. Transfer the `FaizDevDashboard` folder to a Mac with Xcode 15.4+ (or Xcode 16).
2. Open `FaizDevDashboard.xcodeproj` directly in Xcode (or regenerate via `xcodegen generate` using `project.yml`).
3. Select the `FaizDev` target → **Signing & Capabilities** → select your Apple Developer Team.
4. Select the `FaizDevWidgets` target → **Signing & Capabilities** → select the same Team.
5. (Optional) Attach `Config/Secrets.xcconfig` in Project → Info → Configurations if using YouTube Data API v3.
6. Choose an iPhone Simulator or connected iPhone and press **Cmd + R** to build and run, or **Cmd + U** to run `FaizDevTests` and `FaizDevIntegrationTests`.
