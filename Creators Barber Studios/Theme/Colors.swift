//
//  Colors.swift
//  Creators Barber Studios
//
//  Created by Garrett Donaldson on 12/20/25.
//

import SwiftUI

extension Color {
    static let appBackground = Color(hex: "#141414")
    static let appSurface = Color(hex: "#282828")
    static let appBlack = Color(hex: "#000000")
    static let appAccent = Color(hex: "#3cdcdc")
    static let appDeepBlue = Color(hex: "#141428")
    static let appGray = Color(hex: "#3c3c3c")
}

// Hex Support
extension Color {
    init(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")
        
        var rgb: UInt64 = 0
        Scanner(string: hexSanitized).scanHexInt64(&rgb)
        
        let r = Double((rgb >> 16) & 0xFF) / 255.0
        let g = Double((rgb >> 8) & 0xFF) / 255.0
        let b = Double(rgb & 0xFF) / 255.0
        
        self.init(red: r, green: g, blue: b)
    }
}
