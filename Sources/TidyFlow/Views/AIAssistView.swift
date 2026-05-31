import SwiftUI
import TidyFlowCore

struct AIAssistView: View {
    @ObservedObject var store: OrganizerStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Toggle("Enable privacy-first AI Assist", isOn: $store.aiAssistEnabled)
                    .font(.title3.weight(.semibold))

                Text("AI Assist can use a local LLM endpoint or another API provider. Document moves remain approval-based: review the recommendation, confidence, and destination before anything moves.")
                    .foregroundStyle(.secondary)

                providerSettings

                suggestionCards

                documentMoveCards
            }
            .padding(24)
        }
        .navigationTitle("AI Assist")
    }

    private var providerSettings: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Model provider")
                .font(.headline)
            Picker("Provider", selection: $store.llmProvider) {
                Text("Local LLM").tag("Local LLM")
                Text("OpenAI-compatible API").tag("OpenAI-compatible API")
                Text("Other API").tag("Other API")
            }
            .pickerStyle(.segmented)

            if store.llmProvider == "Local LLM" {
                TextField("Local endpoint", text: $store.localLLMEndpoint)
            } else {
                TextField("Model", text: $store.apiModelName)
                SecureField("API key reference", text: $store.apiKeyReference)
            }
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
    }

    private var suggestionCards: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Rule suggestions")
                .font(.headline)
            ForEach(store.suggestions) { suggestion in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: suggestion.category?.symbolName ?? "lightbulb")
                        .font(.title2)
                        .foregroundStyle(store.aiAssistEnabled ? .purple : .secondary)
                        .frame(width: 30)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(suggestion.title)
                            .font(.headline)
                        Text(suggestion.explanation)
                            .foregroundStyle(.secondary)
                        ProgressView(value: suggestion.confidence)
                            .frame(maxWidth: 220)
                    }
                }
            }
        }
    }

    private var documentMoveCards: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Document project moves")
                .font(.headline)

            if store.documentMoveSuggestions.isEmpty {
                ContentUnavailableView(
                    "No project move suggestions",
                    systemImage: "doc.text.magnifyingglass",
                    description: Text("Scan a folder with documents and existing project folders to see recommendations.")
                )
            } else {
                ForEach(store.documentMoveSuggestions) { suggestion in
                    DocumentSuggestionRow(suggestion: suggestion, isEnabled: store.aiAssistEnabled) {
                        store.approveDocumentSuggestion(suggestion)
                    }
                }
            }
        }
    }
}

private struct DocumentSuggestionRow: View {
    let suggestion: DocumentMoveSuggestion
    let isEnabled: Bool
    let approve: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.title2)
                .foregroundStyle(isEnabled ? .purple : .secondary)
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 6) {
                Text(suggestion.documentURL.lastPathComponent)
                    .font(.headline)
                Text("Move to \(suggestion.destinationFolder.lastPathComponent)")
                Text(suggestion.reason)
                    .foregroundStyle(.secondary)
                HStack {
                    ProgressView(value: suggestion.confidence)
                        .frame(maxWidth: 180)
                    Text("\(Int(suggestion.confidence * 100))%")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button("Approve Move", action: approve)
                .disabled(!isEnabled)
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
    }
}
