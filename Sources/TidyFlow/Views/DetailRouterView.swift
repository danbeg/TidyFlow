import SwiftUI

struct DetailRouterView: View {
    let section: AppSection
    @ObservedObject var store: OrganizerStore

    var body: some View {
        switch section {
        case .clean:
            CleanView(store: store)
        case .operations:
            OperationsView(store: store)
        case .advanced:
            AdvancedAutomationView(store: store)
        case .aiAssist:
            AIAssistView(store: store)
        case .activity:
            ActivityView(store: store)
        }
    }
}
