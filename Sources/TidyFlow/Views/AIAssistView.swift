import SwiftUI

struct AIAssistView: View {
    @ObservedObject var store: OrganizerStore

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Toggle("Enable privacy-first AI Assist", isOn: $store.aiAssistEnabled)
                .font(.title3.weight(.semibold))

            Text("AI Assist is suggestion-only. It uses local preview signals first and never moves files without approval.")
                .foregroundStyle(.secondary)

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
                    Spacer()
                    Button("Approve") {}
                        .disabled(!store.aiAssistEnabled || suggestion.category == nil)
                }
                .padding(14)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
            }

            Spacer()
        }
        .padding(24)
        .navigationTitle("AI Assist")
    }
}
