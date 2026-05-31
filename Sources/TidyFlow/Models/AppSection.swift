import SwiftUI

enum AppSection: String, CaseIterable, Identifiable {
    case clean = "Clean"
    case operations = "Operations"
    case advanced = "Advanced"
    case aiAssist = "AI Assist"
    case activity = "Activity"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .clean: "sparkles.rectangle.stack"
        case .operations: "filemenu.and.selection"
        case .advanced: "slider.horizontal.3"
        case .aiAssist: "brain.head.profile"
        case .activity: "clock.arrow.circlepath"
        }
    }
}
