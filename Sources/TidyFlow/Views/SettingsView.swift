import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: OrganizerStore

    var body: some View {
        Form {
            Section("Privacy") {
                Toggle("Enable AI Assist", isOn: $store.aiAssistEnabled)
                Picker("Model provider", selection: $store.llmProvider) {
                    Text("Local LLM").tag("Local LLM")
                    Text("OpenAI-compatible API").tag("OpenAI-compatible API")
                    Text("Other API").tag("Other API")
                }
                TextField("Local endpoint", text: $store.localLLMEndpoint)
                TextField("API model", text: $store.apiModelName)
                SecureField("API key reference", text: $store.apiKeyReference)
                Text("AI Assist is optional, approval-based, and can use local or API-backed models.")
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
