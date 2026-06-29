// MARK: - Category.swift
// Shared model representing a timer category (e.g. "Work", "Exercise")

import Foundation
import CoreGraphics

struct Category: Identifiable, Codable, Hashable {
    var id: Int64
    var name: String
    var durationMinutes: Int
    var createdTime: Date
    var isActive: Bool
    var color: String  // HEX color string, e.g. "#2196F3"

    init(id: Int64 = 0, name: String, durationMinutes: Int, color: String = "#2196F3") {
        self.id = id
        self.name = name
        self.durationMinutes = durationMinutes
        self.createdTime = Date()
        self.isActive = false
        self.color = color
    }

    // Color as a SwiftUI Color
    var swiftUIColor: Color {
        Color(hex: color)
    }

    // Hue-based sort rank (matches Android colorRank logic)
    var sortRank: Int {
        guard let cgColor = CGColor(hex: color) else { return 3 }
        guard let rgb = cgColor.cgColor.components, rgb.count >= 3 else { return 3 }
        let hue = CGFloat(rgb[0]) * 0.299 + CGFloat(rgb[1]) * 0.587 + CGFloat(rgb[2]) * 0.114
        // Map to hue-based ordering: red(330-30)→0, green(75-165)→1, yellow(30-75)→2
        let hueDegrees = hueToDegrees(red: rgb[0], green: rgb[1], blue: rgb[2])
        if hueDegrees >= 330 || hueDegrees < 30 { return 0 }  // Red
        if hueDegrees >= 75 && hueDegrees < 165 { return 1 }  // Green
        if hueDegrees >= 30 && hueDegrees < 75 { return 2 }   // Yellow
        return 3
    }

    private func hueToDegrees(red: CGFloat, green: CGFloat, blue: CGFloat) -> CGFloat {
        let max = max(red, green, blue)
        let min = min(red, green, blue)
        let delta = max - min
        var hue: CGFloat = 0
        if delta == 0 { return 0 }
        if max == red { hue = (green - blue) / delta }
        else if max == green { hue = 2 + (blue - red) / delta }
        else { hue = 4 + (red - green) / delta }
        hue *= 60
        if hue < 0 { hue += 360 }
        return hue
    }
}

// MARK: - Color extension for HEX

extension Color {
    init?(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if hexSanitized.hasPrefix("#") {
            hexSanitized.removeFirst()
        }
        guard hexSanitized.count == 6 || hexSanitized.count == 8 else { return nil }

        var rgb: UInt64 = 0
        guard Scanner(string: hexSanitized).scanHexInt64(&rgb) else { return nil }

        let r = Double((rgb >> 16) & 0xFF) / 255.0
        let g = Double((rgb >> 8) & 0xFF) / 255.0
        let b = Double(rgb & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}

extension CGColor {
    init?(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if hexSanitized.hasPrefix("#") {
            hexSanitized.removeFirst()
        }
        guard hexSanitized.count == 6 else { return nil }

        var rgb: UInt64 = 0
        guard Scanner(string: hexSanitized).scanHexInt64(&rgb) else { return nil }

        let r = CGFloat((rgb >> 16) & 0xFF) / 255.0
        let g = CGFloat((rgb >> 8) & 0xFF) / 255.0
        let b = CGFloat(rgb & 0xFF) / 255.0
        self.init(sRGBRed: r, green: g, blue: b, alpha: 1.0)
    }
}
