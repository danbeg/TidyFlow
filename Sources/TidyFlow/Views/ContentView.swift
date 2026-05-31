import SwiftUI

struct ContentView: View {
    @ObservedObject var store: OrganizerStore
    @SceneStorage("selectedSection") private var selectedSectionRawValue = AppSection.clean.rawValue

    private var selectedSection: Binding<AppSection> {
        Binding(
            get: { AppSection(rawValue: selectedSectionRawValue) ?? .clean },
            set: { selectedSectionRawValue = $0.rawValue }
        )
    }

    var body: some View {
        NavigationSplitView {
            SidebarView(selectedSection: selectedSection)
        } detail: {
            DetailRouterView(section: selectedSection.wrappedValue, store: store)
        }
    }
}
