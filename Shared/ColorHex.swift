import SwiftUI
import UIKit

extension UIColor {
    /// True for `#RGB`, `#RRGGBB`, `#RRGGBBAA` (with or without `#`).
    static func isValidHex(_ hex: String) -> Bool {
        let s = hex.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "#", with: "")
        return [3, 6, 8].contains(s.count) && s.allSatisfy(\.isHexDigit)
    }

    /// Accepts "#RRGGBB", "RRGGBB" or "#RRGGBBAA". Invalid input falls back to opaque black.
    convenience init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "#", with: "")
        if !Self.isValidHex("#" + s) {
            self.init(red: 0, green: 0, blue: 0, alpha: 1)
            return
        }
        if s.count == 3 { s = s.map { "\($0)\($0)" }.joined() }
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        let r, g, b, a: CGFloat
        if s.count == 8 {
            r = CGFloat((v >> 24) & 0xFF) / 255; g = CGFloat((v >> 16) & 0xFF) / 255
            b = CGFloat((v >> 8) & 0xFF) / 255; a = CGFloat(v & 0xFF) / 255
        } else {
            r = CGFloat((v >> 16) & 0xFF) / 255; g = CGFloat((v >> 8) & 0xFF) / 255
            b = CGFloat(v & 0xFF) / 255; a = 1
        }
        self.init(red: r, green: g, blue: b, alpha: a)
    }

    var hexString: String {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X", Int((r * 255).rounded()), Int((g * 255).rounded()), Int((b * 255).rounded()))
    }

    var hsb: (h: CGFloat, s: CGFloat, b: CGFloat) {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        return (h, s, b)
    }

    /// WCAG relative luminance.
    var luminance: CGFloat {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        func lin(_ c: CGFloat) -> CGFloat { c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
    }

    func mixed(with other: UIColor, _ t: CGFloat) -> UIColor {
        var a1: (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0), a2: (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        getRed(&a1.0, green: &a1.1, blue: &a1.2, alpha: &a1.3)
        other.getRed(&a2.0, green: &a2.1, blue: &a2.2, alpha: &a2.3)
        return UIColor(red: a1.0 + (a2.0 - a1.0) * t, green: a1.1 + (a2.1 - a1.1) * t,
                       blue: a1.2 + (a2.2 - a1.2) * t, alpha: a1.3 + (a2.3 - a1.3) * t)
    }
}

extension Color {
    init(hex: String) { self.init(uiColor: UIColor(hex: hex)) }
    var hexString: String { UIColor(self).hexString }
}

/// WCAG contrast ratio between two hex colors (1...21).
func contrastRatio(_ a: String, _ b: String) -> Double {
    let l1 = Double(UIColor(hex: a).luminance), l2 = Double(UIColor(hex: b).luminance)
    let (hi, lo) = (max(l1, l2), min(l1, l2))
    return (hi + 0.05) / (lo + 0.05)
}
