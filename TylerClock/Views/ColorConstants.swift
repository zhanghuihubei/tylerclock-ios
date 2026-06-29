// MARK: - ColorConstants.swift
// 47 preset colors matching Android's color palette

import SwiftUI
import CoreGraphics

struct ColorConstants {
    static let presetColors: [String] = [
        // Row 1: Reds
        "#F44336", "#E91E63", "#9C27B0", "#673AB7",
        // Row 2: Purples
        "#3F51B5", "#2196F3", "#03A9F4", "#00BCD4",
        // Row 3: Cyans
        "#009688", "#4CAF50", "#8BC34A", "#CDDC39",
        // Row 4: Greens
        "#FFEB3B", "#FFC107", "#FF9800", "#FF5722",
        // Row 5: Oranges
        "#795548", "#607D8B", "#9E9E9E", "#424242",
        // Additional blues
        "#1976D2", "#1565C0", "#0D47A1", "#01579B",
        // Additional greens
        "#388E3C", "#2E7D32", "#1B5E20", "#00695C",
        // Additional yellows
        "#F57F17", "#FF8F00", "#EF6C00", "#E65100",
        // Additional browns/grays
        "#4E342E", "#37474F", "#263238",
        // Accent colors
        "#D32F2F", "#C2185B", "#7B1FA2", "#512DA8",
        // More blues
        "#1E88E5", "#039BE5", "#00ACC1", "#00897B",
        // More greens
        "#689F38", "#AFB42B", "#FDD835", "#FFB300",
        // Extra
        "#5D4037", "#546E7A"
    ]

    // Red hue range (for sort priority)
    static let redRange = 330..<360
    static let greenRange = 75..<165
    static let yellowRange = 30..<75
}

extension View {
    func categorySortRank(color: String?) -> Int {
        guard let color = color else { return 3 }
        guard let cgColor = CGColor(hex: color) else { return 3 }
        guard let components = cgColor.cgColor.components, components.count >= 3 else { return 3 }
        let hue = hueFromRGB(r: components[0], g: components[1], b: components[2])

        if hue >= 330 || hue < 30 { return 0 }   // Red
        if hue >= 75 && hue < 165 { return 1 }    // Green
        if hue >= 30 && hue < 75 { return 2 }     // Yellow
        return 3
    }

    private func hueFromRGB(r: CGFloat, g: CGFloat, b: CGFloat) -> CGFloat {
        let max = max(r, g, b)
        let min = min(r, g, b)
        let delta = max - min
        guard delta != 0 else { return 0 }
        var hue: CGFloat
        if max == r { hue = (g - b) / delta }
        else if max == g { hue = 2 + (b - r) / delta }
        else { hue = 4 + (r - g) / delta }
        hue *= 60
        if hue < 0 { hue += 360 }
        return hue
    }
}
