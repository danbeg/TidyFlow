import SwiftUI

struct ActivityView: View {
    @ObservedObject var store: OrganizerStore

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Activity")
                .font(.largeTitle.weight(.semibold))
            Text("Every scan, move, and undo is shown here so cleanup stays auditable.")
                .foregroundStyle(.secondary)

            if store.activityItems.isEmpty {
                ContentUnavailableView("No activity yet", systemImage: "clock", description: Text("Scan a folder to start the log."))
            } else {
                List(store.activityItems, id: \.self) { item in
                    Label(item, systemImage: "checkmark.circle")
                }
            }
        }
        .padding(24)
        .navigationTitle("Activity")
    }
}
