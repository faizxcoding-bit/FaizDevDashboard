import SwiftUI

/// Midnight Blue automotive cockpit color tokens for FaizDev Dashboard.
public enum ColorTokens {
    // MARK: - Core Backgrounds
    public static let midnightNavy = Color(red: 0.024, green: 0.043, blue: 0.094)       // #060B18
    public static let deepBlue = Color(red: 0.043, green: 0.086, blue: 0.173)           // #0B162C
    public static let surfaceNavy = Color(red: 0.067, green: 0.125, blue: 0.251)        // #112040
    public static let elevatedSurface = Color(red: 0.086, green: 0.161, blue: 0.314)    // #162950

    // MARK: - Accents & Neon
    public static let electricBlue = Color(red: 0.145, green: 0.388, blue: 0.922)       // #2563EB
    public static let brightBlue = Color(red: 0.231, green: 0.510, blue: 0.965)         // #3B82F6
    public static let cyanNeon = Color(red: 0.000, green: 0.898, blue: 1.000)           // #00E5FF

    // MARK: - Typography & Neutrals
    public static let coolWhite = Color(red: 0.941, green: 0.965, blue: 1.000)          // #F0F6FF
    public static let subtleGrey = Color(red: 0.541, green: 0.608, blue: 0.722)         // #8A9BB8
    public static let mutedSlate = Color(red: 0.337, green: 0.408, blue: 0.533)         // #566888

    // MARK: - Semantic Status
    public static let statusOptimal = Color(red: 0.133, green: 0.773, blue: 0.569)      // #22C591
    public static let statusWarning = Color(red: 0.961, green: 0.620, blue: 0.043)      // #F59E0B
    public static let statusCritical = Color(red: 0.937, green: 0.267, blue: 0.267)     // #EF4444

    // MARK: - Borders & Glass
    public static let glassBorderTop = Color.white.opacity(0.18)
    public static let glassBorderBottom = cyanNeon.opacity(0.14)
    public static let glassFill = Color(red: 0.075, green: 0.137, blue: 0.275).opacity(0.68)
}
