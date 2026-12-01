import SwiftUI

extension GradientPreset {
    var colors: [Color] {
        switch self {
        case .aurora:
            return [
                Color(red: 0.04, green: 0.08, blue: 0.16),
                Color(red: 0.06, green: 0.28, blue: 0.36),
                Color(red: 0.30, green: 0.12, blue: 0.38)
            ]
        case .sunset:
            return [
                Color(red: 0.12, green: 0.06, blue: 0.18),
                Color(red: 0.55, green: 0.20, blue: 0.25),
                Color(red: 0.90, green: 0.50, blue: 0.25)
            ]
        case .mono:
            return [
                Color(red: 0.08, green: 0.08, blue: 0.10),
                Color(red: 0.18, green: 0.18, blue: 0.22),
                Color(red: 0.10, green: 0.10, blue: 0.12)
            ]
        case .neon:
            return [
                Color(red: 0.02, green: 0.02, blue: 0.06),
                Color(red: 0.25, green: 0.02, blue: 0.35),
                Color(red: 0.00, green: 0.30, blue: 0.35)
            ]
        }
    }
}
