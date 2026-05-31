import SwiftUI

struct SidebarView: View {
    @Binding var selectedSection: AppSection

    var body: some View {
        List(AppSection.allCases, selection: $selectedSection) { section in
            Label(section.rawValue, systemImage: section.symbolName)
                .tag(section)
        }
        .listStyle(.sidebar)
        .navigationTitle("TidyFlow")
    }
}
