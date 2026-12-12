import SwiftUI

/// Midnight Neon Glass global color palette for FaizDev Dashboard.
public enum ColorTokens {
    // MARK: - Core Midnight Surfaces
    public static let midnightBlack = Color(red: 0.020, green: 0.035, blue: 0.078)     // #050914
    public static let midnightNavy = Color(red: 0.031, green: 0.078, blue: 0.149)      // #081426
    public static let deepBlue = Color(red: 0.043, green: 0.118, blue: 0.231)          // #0B1E3B
    public static let surfaceNavy = Color(red: 0.055, green: 0.141, blue: 0.278)       // #0E2447
    public static let elevatedSurface = Color(red: 0.075, green: 0.176, blue: 0.345)   // #132D58

    // MARK: - Neon Blue & Cyan Illumination
    public static let electricBlue = Color(red: 0.031, green: 0.482, blue: 1.000)      // #087BFF
    public static let neonBlue = Color(red: 0.090, green: 0.420, blue: 1.000)          // #176BFF
    public static let cyanNeon = Color(red: 0.000, green: 0.851, blue: 1.000)          // #00D9FF
    public static let brightBlue = electricBlue

    // MARK: - Typography & Contrast
    public static let iceWhite = Color(red: 0.918, green: 0.965, blue: 1.000)          // #EAF6FF
    public static let secondaryText = Color(red: 0.561, green: 0.663, blue: 0.784)     // #8FA9C8
    public static let coolWhite = iceWhite
    public static let subtleGrey = secondaryText
    public static let mutedSlate = Color(red: 0.345, green: 0.435, blue: 0.565)        // #586F90

    // MARK: - Semantic Status (Restrained)
    public static let statusOptimal = Color(red: 0.000, green: 0.851, blue: 1.000)     // Cyan-aligned active state
    public static let statusConnected = Color(red: 0.133, green: 0.827, blue: 0.659)   // #22D3A8
    public static let statusWarning = Color(red: 0.945, green: 0.647, blue: 0.180)     // Muted Amber
    public static let statusCritical = Color(red: 0.918, green: 0.310, blue: 0.345)    // Muted Crimson

    // MARK: - Glass Layers & Edge Highlights
    public static let glassPrimaryFill = midnightNavy.opacity(0.76)
    public static let glassSecondaryFill = midnightBlack.opacity(0.58)
    public static let glassFloatingFill = midnightBlack.opacity(0.84)
    public static let glassNeonFill = deepBlue.opacity(0.82)

    public static let glassHighlightTop = iceWhite.opacity(0.22)
    public static let glassBorderSubtle = electricBlue.opacity(0.28)
    public static let glassBorderBottom = cyanNeon.opacity(0.16)
    public static let glassFill = glassPrimaryFill
}
