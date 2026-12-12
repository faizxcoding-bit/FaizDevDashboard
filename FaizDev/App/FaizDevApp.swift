import SwiftUI
import SwiftData

@main
public struct FaizDevApp: App {
    @StateObject private var coordinator = AppCoordinator.shared
    @Environment(\.scenePhase) private var scenePhase
    @State private var showingSplash = true

    public init() {}

    public var body: some Scene {
        WindowGroup {
            ZStack {
                MainTabView()
                    .environmentObject(coordinator)
                    .environmentObject(coordinator.preferences)
                    .environmentObject(coordinator.permissionManager)
                    .environmentObject(coordinator.locationCoordinator)
                    .environmentObject(coordinator.obd2Service)
                    .environmentObject(coordinator.speedManager)
                    .environmentObject(coordinator.tripManager)
                    .environmentObject(coordinator.compassManager)
                    .environmentObject(coordinator.weatherManager)
                    .environmentObject(coordinator.mediaCoordinator)
                    .environmentObject(coordinator.youtubeService)
                    .environmentObject(coordinator.videoHistoryManager)
                    .environmentObject(coordinator.playlistManager)
                    .modelContainer(coordinator.modelContainer)

                if showingSplash {
                    SplashView()
                        .transition(.opacity)
                        .zIndex(1)
                }
            }
            .task {
                coordinator.startActiveServices()
                try? await Task.sleep(for: .milliseconds(900))
                withAnimation(.easeOut(duration: 0.35)) {
                    showingSplash = false
                }
            }
            .onChange(of: scenePhase) { _, newPhase in
                switch newPhase {
                case .active:
                    coordinator.startActiveServices()
                case .background:
                    coordinator.handleSceneDidEnterBackground()
                default:
                    break
                }
            }
        }
    }
}
