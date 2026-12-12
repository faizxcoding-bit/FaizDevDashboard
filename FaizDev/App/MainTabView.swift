import SwiftUI

/// Midnight Neon Glass floating capsule six-tab navigation bar and root view container.
public struct MainTabView: View {
    @EnvironmentObject private var coordinator: AppCoordinator
    @Namespace private var tabHighlightNamespace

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

            floatingGlassNavigationBar
        }
        .cockpitBackground()
        .sheet(isPresented: $coordinator.showCompassModal) {
            NavigationStack {
                CompassView()
            }
        }
    }

    private var floatingGlassNavigationBar: some View {
        HStack(spacing: 4) {
            ForEach(AppTab.allCases) { tab in
                let isSelected = coordinator.selectedTab == tab
                Button {
                    withAnimation(.spring(response: 0.30, dampingFraction: 0.80)) {
                        coordinator.selectedTab = tab
                    }
                } label: {
                    VStack(spacing: 3) {
                        ZStack {
                            if isSelected {
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [ColorTokens.electricBlue.opacity(0.35), ColorTokens.cyanNeon.opacity(0.18)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .overlay(
                                        Capsule()
                                            .strokeBorder(ColorTokens.cyanNeon.opacity(0.55), lineWidth: 0.9)
                                    )
                                    .matchedGeometryEffect(id: "activeTabPill", in: tabHighlightNamespace)
                            }
                            Image(systemName: tab.systemImage)
                                .font(.system(size: 16, weight: isSelected ? .bold : .medium))
                                .foregroundStyle(isSelected ? ColorTokens.cyanNeon : ColorTokens.secondaryText)
                                .shadow(color: isSelected ? ColorTokens.electricBlue.opacity(0.75) : .clear, radius: 6)
                                .padding(.vertical, 5)
                                .padding(.horizontal, 10)
                        }
                        .frame(height: 28)

                        Text(tab.title)
                            .font(.system(size: 10, weight: isSelected ? .bold : .medium, design: .rounded))
                            .foregroundStyle(isSelected ? ColorTokens.iceWhite : ColorTokens.secondaryText)
                            .lineLimit(1)

                        Capsule()
                            .fill(isSelected ? ColorTokens.cyanNeon : Color.clear)
                            .frame(width: 14, height: 2.2)
                            .shadow(color: isSelected ? ColorTokens.cyanNeon.opacity(0.8) : .clear, radius: 4)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.title)
                .accessibilityAddTraits(isSelected ? [.isSelected] : [])
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            ZStack {
                Capsule()
                    .fill(.ultraThinMaterial)
                Capsule()
                    .fill(ColorTokens.glassFloatingFill)
            }
        )
        .overlay(
            Capsule()
                .strokeBorder(GlassLevel.floating.borderGradient, lineWidth: 1)
        )
        .shadow(color: ColorTokens.midnightBlack.opacity(0.7), radius: 18, x: 0, y: 8)
        .shadow(color: ColorTokens.electricBlue.opacity(0.16), radius: 10, x: 0, y: 2)
        .padding(.horizontal, 12)
        .padding(.top, 4)
        .padding(.bottom, 6)
    }
}
