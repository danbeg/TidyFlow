import SwiftUI

struct AdvancedAutomationView: View {
    @ObservedObject var store: OrganizerStore

    var body: some View {
        Form {
            Section("Automation safety") {
                Toggle("Require preview before automated moves", isOn: $store.requirePreviewBeforeAutomation)
                Stepper("Maximum files per run: \(store.maxFilesPerAutomationRun)", value: $store.maxFilesPerAutomationRun, in: 10...500, step: 10)
            }

            Section("Presets") {
                ForEach($store.automationPresets) { $preset in
                    HStack {
                        Toggle("", isOn: $preset.isEnabled)
                            .labelsHidden()
                        VStack(alignment: .leading) {
                            Text(preset.name)
                                .font(.headline)
                            Text("\(preset.folderDescription) • \(preset.schedule)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Label(preset.isEnabled ? "Enabled" : "Manual", systemImage: preset.isEnabled ? "checkmark.circle" : "pause.circle")
                            .foregroundStyle(preset.isEnabled ? .green : .secondary)
                    }
                }
            }

            Section("Rule builder") {
                LabeledContent("Default rule source", value: "File type, extension, folder state")
                LabeledContent("Protected folders", value: "Existing category folders are skipped")
                LabeledContent("Conflict behavior", value: "Rename safely with a numbered suffix")
            }
        }
        .formStyle(.grouped)
        .padding(24)
        .navigationTitle("Advanced")
    }
}
