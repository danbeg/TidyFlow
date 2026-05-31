import SwiftUI
import TidyFlowCore

struct CleanView: View {
    @ObservedObject var store: OrganizerStore
    @State private var selectedIDs: Set<String> = []

    private var proposals: [MoveProposal] {
        store.preview?.proposals ?? []
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            header

            HStack(spacing: 10) {
                Button("Downloads", systemImage: "arrow.down.circle") {
                    store.useDownloadsFolder()
                }
                Button("Desktop", systemImage: "desktopcomputer") {
                    store.useDesktopFolder()
                }
                Button("Choose Folder", systemImage: "folder.badge.plus") {
                    store.chooseFolder()
                }
                Spacer()
                Button("Scan", systemImage: "arrow.clockwise") {
                    store.scanSelectedFolder()
                }
                .disabled(store.selectedFolderURL == nil)
                Button("Organize Selected", systemImage: "checkmark.circle.fill") {
                    store.organizePreview(selectedIDs: selectedIDs)
                    selectedIDs.removeAll()
                }
                .buttonStyle(.borderedProminent)
                .disabled(selectedIDs.isEmpty)
            }

            summary

            selectionToolbar

            SelectablePreviewList(proposals: proposals, selectedIDs: $selectedIDs)

            HStack {
                Text(store.statusMessage)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Undo Last Cleanup", systemImage: "arrow.uturn.backward") {
                    store.undoLastCleanup()
                }
                .disabled(!store.canUndo)
            }
        }
        .padding(24)
        .navigationTitle("Clean")
        .onChange(of: store.preview?.proposals.map(\.id) ?? []) { _, ids in
            selectedIDs = Set(ids)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Clean this folder safely")
                .font(.largeTitle.weight(.semibold))
            Text("Preview every move before TidyFlow changes anything.")
                .foregroundStyle(.secondary)
            if let selectedFolderURL = store.selectedFolderURL {
                Text(selectedFolderURL.path)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
        }
    }

    private var summary: some View {
        HStack(spacing: 12) {
            MetricTile(title: "Selected", value: "\(selectedIDs.count)", symbolName: "checklist")
            MetricTile(title: "Ready to move", value: "\(store.preview?.totalCount ?? 0)", symbolName: "tray.and.arrow.down")
            MetricTile(title: "Categories", value: "\(store.preview?.destinationCounts.count ?? 0)", symbolName: "folder")
            MetricTile(title: "Skipped safe folders", value: "\(store.preview?.skipped.count ?? 0)", symbolName: "shield")
        }
    }

    private var selectionToolbar: some View {
        HStack(spacing: 10) {
            Text("Choose what gets organized")
                .font(.headline)
            Spacer()
            Button("Select All") {
                selectedIDs = Set(proposals.map(\.id))
            }
            .disabled(proposals.isEmpty)
            Button("Select None") {
                selectedIDs.removeAll()
            }
            .disabled(selectedIDs.isEmpty)
            Button("Invert") {
                let all = Set(proposals.map(\.id))
                selectedIDs = all.subtracting(selectedIDs)
            }
            .disabled(proposals.isEmpty)
        }
    }
}

private struct SelectablePreviewList: View {
    let proposals: [MoveProposal]
    @Binding var selectedIDs: Set<String>

    var body: some View {
        Group {
            if proposals.isEmpty {
                ContentUnavailableView(
                    "No preview yet",
                    systemImage: "folder.badge.questionmark",
                    description: Text("Choose a folder to select exactly which files should be organized.")
                )
            } else {
                List(proposals) { proposal in
                    Toggle(isOn: binding(for: proposal.id)) {
                        HStack(spacing: 12) {
                            Image(systemName: proposal.category.symbolName)
                                .frame(width: 24)
                                .foregroundStyle(.blue)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(proposal.fileName)
                                Text("\(proposal.category.folderName) → \(proposal.destinationFolderURL.path)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }
                        }
                    }
                    .toggleStyle(.checkbox)
                }
            }
        }
        .frame(minHeight: 320)
    }

    private func binding(for id: String) -> Binding<Bool> {
        Binding {
            selectedIDs.contains(id)
        } set: { isSelected in
            if isSelected {
                selectedIDs.insert(id)
            } else {
                selectedIDs.remove(id)
            }
        }
    }
}

private struct MetricTile: View {
    let title: String
    let value: String
    let symbolName: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbolName)
                .font(.title2)
                .foregroundStyle(.blue)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.title2.weight(.semibold))
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
    }
}
