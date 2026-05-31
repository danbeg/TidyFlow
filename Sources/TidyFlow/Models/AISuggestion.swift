import Foundation
import TidyFlowCore

struct AISuggestion: Identifiable, Hashable {
    let id = UUID()
    var title: String
    var explanation: String
    var confidence: Double
    var category: FileCategory?
}
