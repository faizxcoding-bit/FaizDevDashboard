import SwiftUI

/// Premium six-tab Midnight Blue bottom navigation bar and root view container.
public struct MainTabView: View {
    @EnvironmentObject private var coordinator: AppCoordinator

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            ZStack {
                switch coordinator.selectedTab {
                case .home:
                    HomeDashboardView()
                        .transition(.opacity)
                case .drive:
                    DriveView()
                        .transition(.opacity)
                case .weather:
                    WeatherView()
                        .transition(.opacity)
                case .media:
                    MediaView()
                        .transition(.opacity)
                case .video:
                    VideoHomeView()
                        .transition(.opacity)
                case .settings:
                    SettingsView()
                        .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(.easeInOut(duration: 0.2), value: coordinator.selectedTab)

            bottomNavigationBar
        }
        .cockpitBackground()
        .sheet(isPresented: $coordinator.showCompassModal) {
            NavigationStack {
                CompassView()
            }
        }
    }

    private var bottomNavigationBar: some View {
        HStack(spacing: 4) {
            ForEach(AppTab.allCases) { tab in
                let isSelected = coordinator.selectedTab == tab
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                        coordinator.selectedTab = tab
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.systemImage)
                            .font(.system(size: 18, weight: isSelected ? .bold : .medium))
                            .foregroundStyle(isSelected ? ColorTokens.cyanNeon : ColorTokens.subtleGrey)
                            .scaleEffect(isSelected ? 1.08 : 1.0)
                        Text(tab.title)
                            .font(.system(size: 10, weight: isSelected ? .bold : .medium, design: .rounded))
                            .foregroundStyle(isSelected ? ColorTokens.coolWhite : ColorTokens.subtleGrey)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(isSelected ? ColorTokens.electricBlue.opacity(0.24) : Color.clear)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(isSelected ? ColorTokens.cyanNeon.opacity(0.45) : Color.clear, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.title)
                .accessibilityAddTraits(isSelected ? [.isSelected] : [])
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .background(
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(ColorTokens.midnightNavy.opacity(0.84))
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(Color.white.opacity(0.1))
                        .frame(height: 0.8)
                }
                .ignoresSafeArea(edges: .bottom)
        )
    }
}
