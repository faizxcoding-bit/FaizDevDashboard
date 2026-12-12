import SwiftUI

public struct LoadingStateView: View {
    let message: String

    public init(message: String = "Loading...") {
        self.message = message
    }

    public var body: some View {
        VStack(spacing: 12) {
            ProgressView()
                .tint(ColorTokens.cyanNeon)
                .scaleEffect(1.1)
            Text(message)
                .font(CockpitTypography.caption)
                .foregroundStyle(ColorTokens.subtleGrey)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
    }
}

public struct EmptyStateView: View {
    let title: String
    let message: String
    let systemImage: String
    let actionTitle: String?
    let action: (() -> Void)?

    public init(
        title: String,
        message: String,
        systemImage: String,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.message = message
        self.systemImage = systemImage
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        GlassCard {
            VStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.system(size: 34, weight: .medium))
                    .foregroundStyle(ColorTokens.cyanNeon)
                Text(title)
                    .font(CockpitTypography.cardTitle)
                    .foregroundStyle(ColorTokens.coolWhite)
                    .multilineTextAlignment(.center)
                Text(message)
                    .font(CockpitTypography.caption)
                    .foregroundStyle(ColorTokens.subtleGrey)
                    .multilineTextAlignment(.center)
                if let actionTitle, let action {
                    Button(actionTitle, action: action)
                        .buttonStyle(.borderedProminent)
                        .tint(ColorTokens.electricBlue)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
    }
}

public struct ErrorStateView: View {
    let title: String
    let message: String
    let retryTitle: String?
    let retryAction: (() -> Void)?

    public init(
        title: String = "Unavailable",
        message: String,
        retryTitle: String? = "Retry",
        retryAction: (() -> Void)? = nil
    ) {
        self.title = title
        self.message = message
        self.retryTitle = retryTitle
        self.retryAction = retryAction
    }

    public var body: some View {
        GlassCard(glowColor: ColorTokens.statusWarning.opacity(0.4)) {
            VStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(ColorTokens.statusWarning)
                Text(title)
                    .font(CockpitTypography.cardTitle)
                    .foregroundStyle(ColorTokens.coolWhite)
                    .multilineTextAlignment(.center)
                Text(message)
                    .font(CockpitTypography.caption)
                    .foregroundStyle(ColorTokens.subtleGrey)
                    .multilineTextAlignment(.center)
                if let retryTitle, let retryAction {
                    Button(retryTitle, action: retryAction)
                        .buttonStyle(.bordered)
                        .tint(ColorTokens.cyanNeon)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }
    }
}

public struct PermissionDeniedView: View {
    let title: String
    let message: String
    let systemImage: String
    let openSettingsAction: () -> Void

    public init(
        title: String,
        message: String,
        systemImage: String = "lock.shield",
        openSettingsAction: @escaping () -> Void
    ) {
        self.title = title
        self.message = message
        self.systemImage = systemImage
        self.openSettingsAction = openSettingsAction
    }

    public var body: some View {
        GlassCard(glowColor: ColorTokens.statusWarning.opacity(0.35)) {
            VStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.system(size: 32, weight: .semibold))
                    .foregroundStyle(ColorTokens.statusWarning)
                Text(title)
                    .font(CockpitTypography.cardTitle)
                    .foregroundStyle(ColorTokens.coolWhite)
                Text(message)
                    .font(CockpitTypography.caption)
                    .foregroundStyle(ColorTokens.subtleGrey)
                    .multilineTextAlignment(.center)
                Button("Open iOS Settings", action: openSettingsAction)
                    .buttonStyle(.borderedProminent)
                    .tint(ColorTokens.electricBlue)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }
    }
}
