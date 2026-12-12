import SwiftUI

/// Live digital clock and localized date respecting 12h/24h preference and system timezone.
public struct ClockDateCardView: View {
    @ObservedObject var preferences: UserPreferences

    public init(preferences: UserPreferences) {
        self.preferences = preferences
    }

    public var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            GlassCard(padding: 14) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(formattedTime(context.date))
                            .font(CockpitTypography.clockHero)
                            .foregroundStyle(ColorTokens.coolWhite)
                        Text(formattedDate(context.date))
                            .font(CockpitTypography.caption)
                            .foregroundStyle(ColorTokens.subtleGrey)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(TimeZone.current.abbreviation() ?? "LOCAL")
                            .font(CockpitTypography.microLabel)
                            .foregroundStyle(ColorTokens.cyanNeon)
                        Text("FaizDev")
                            .font(CockpitTypography.microLabel)
                            .foregroundStyle(ColorTokens.subtleGrey)
                    }
                }
            }
        }
    }

    private func formattedTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = .current
        switch preferences.clockFormat {
        case .system:
            formatter.dateStyle = .none
            formatter.timeStyle = .short
        case .twelveHour:
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = "h:mm a"
        case .twentyFourHour:
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = "HH:mm"
        }
        return formatter.string(from: date)
    }

    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = .current
        formatter.dateFormat = "EEEE, d MMM yyyy"
        return formatter.string(from: date)
    }
}
