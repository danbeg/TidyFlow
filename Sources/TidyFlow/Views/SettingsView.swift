import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: OrganizerStore

    var body: some View {
        Form {
            Section("Privacy") {
                Toggle("Enable AI Assist", isOn: $store.aiAssistEnabled)
                Text("AI Assist is optional and suggestion-only in this build.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Automation") {
                Toggle("Require previews for automations", isOn: $store.requirePreviewBeforeAutomation)
                Stepper("Maximum files per automation: \(store.maxFilesPerAutomationRun)", value: $store.maxFilesPerAutomationRun, in: 10...500, step: 10)
            }
        }
        .padding()
        .frame(width: 520)
    }
}
