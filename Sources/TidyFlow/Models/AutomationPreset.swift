import Foundation

struct AutomationPreset: Identifiable, Hashable {
    let id = UUID()
    var name: String
    var folderDescription: String
    var schedule: String
    var isEnabled: Bool
}
