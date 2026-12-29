// SPDX-License-Identifier: GPL-3.0-only
//
// AppTheme.swift
// Metronome
//
// Port of upstream com.bobek.metronome.ui.theme.Color, Theme, and dimens.xml.

import SwiftUI
import MetronomeCore

public struct AppColorScheme {
    public let isDark: Bool
    public let primary: Color
    public let onPrimary: Color
    public let primaryContainer: Color
    public let onPrimaryContainer: Color
    public let secondary: Color
    public let onSecondary: Color
    public let secondaryContainer: Color
    public let onSecondaryContainer: Color
    public let tertiary: Color
    public let onTertiary: Color
    public let tertiaryContainer: Color
    public let onTertiaryContainer: Color
    public let background: Color
    public let onBackground: Color
    public let surface: Color
    public let onSurface: Color
    public let surfaceVariant: Color
    public let onSurfaceVariant: Color
    public let outline: Color
    public let outlineVariant: Color
    public let surfaceContainerLow: Color
    public let surfaceContainer: Color
    public let surfaceContainerHigh: Color

    /// Light scheme matching upstream `Color.kt` `lightScheme`.
    public static let light = AppColorScheme(
        isDark: false,
        primary: Color(hex: 0x006B5F),
        onPrimary: Color(hex: 0xFFFFFF),
        primaryContainer: Color(hex: 0x9EF2E3),
        onPrimaryContainer: Color(hex: 0x005047),
        secondary: Color(hex: 0x4A635E),
        onSecondary: Color(hex: 0xFFFFFF),
        secondaryContainer: Color(hex: 0xCCE8E2),
        onSecondaryContainer: Color(hex: 0x334B47),
        tertiary: Color(hex: 0x456179),
        onTertiary: Color(hex: 0xFFFFFF),
        tertiaryContainer: Color(hex: 0xCBE6FF),
        onTertiaryContainer: Color(hex: 0x2D4A60),
        background: Color(hex: 0xF4FBF8),
        onBackground: Color(hex: 0x171D1B),
        surface: Color(hex: 0xF4FBF8),
        onSurface: Color(hex: 0x171D1B),
        surfaceVariant: Color(hex: 0xDAE5E1),
        onSurfaceVariant: Color(hex: 0x3F4946),
        outline: Color(hex: 0x6F7976),
        outlineVariant: Color(hex: 0xBEC9C5),
        surfaceContainerLow: Color(hex: 0xEFF5F2),
        surfaceContainer: Color(hex: 0xE9EFEC),
        surfaceContainerHigh: Color(hex: 0xE3EAE7)
    )

    /// Dark scheme matching upstream `Color.kt` `darkScheme`.
    public static let dark = AppColorScheme(
        isDark: true,
        primary: Color(hex: 0x82D5C7),
        onPrimary: Color(hex: 0x003731),
        primaryContainer: Color(hex: 0x005047),
        onPrimaryContainer: Color(hex: 0x9EF2E3),
        secondary: Color(hex: 0xB1CCC6),
        onSecondary: Color(hex: 0x1C3530),
        secondaryContainer: Color(hex: 0x334B47),
        onSecondaryContainer: Color(hex: 0xCCE8E2),
        tertiary: Color(hex: 0xACCAE5),
        onTertiary: Color(hex: 0x143349),
        tertiaryContainer: Color(hex: 0x2D4A60),
        onTertiaryContainer: Color(hex: 0xCBE6FF),
        background: Color(hex: 0x0E1513),
        onBackground: Color(hex: 0xDDE4E1),
        surface: Color(hex: 0x0E1513),
        onSurface: Color(hex: 0xDDE4E1),
        surfaceVariant: Color(hex: 0x3F4946),
        onSurfaceVariant: Color(hex: 0xBEC9C5),
        outline: Color(hex: 0x899390),
        outlineVariant: Color(hex: 0x3F4946),
        surfaceContainerLow: Color(hex: 0x171D1B),
        surfaceContainer: Color(hex: 0x1A211F),
        surfaceContainerHigh: Color(hex: 0x252B2A)
    )

    public static func scheme(for darkMode: Bool) -> AppColorScheme {
        darkMode ? .dark : .light
    }
}

public extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

public struct AppThemeProperties {
    public let colorScheme: AppColorScheme
    public let rootLayoutPadding: CGFloat
    public let generalSpacing: CGFloat
    public let tickVisualizationSize: CGFloat
    public let buttonWidth: CGFloat
    public let buttonHeight: CGFloat
    public let buttonCornerRadius: CGFloat
    public let buttonIconSize: CGFloat

    public init(horizontalSizeClassIsRegular: Bool, colorScheme: AppColorScheme) {
        self.colorScheme = colorScheme
        if horizontalSizeClassIsRegular {
            self.rootLayoutPadding = 32
            self.generalSpacing = 8
            self.tickVisualizationSize = 48
            self.buttonWidth = 184
            self.buttonHeight = 136
            self.buttonCornerRadius = 28
            self.buttonIconSize = 40
        } else {
            self.rootLayoutPadding = 16
            self.generalSpacing = 8
            self.tickVisualizationSize = 40
            self.buttonWidth = 128
            self.buttonHeight = 96
            self.buttonCornerRadius = 28
            self.buttonIconSize = 32
        }
    }
}
