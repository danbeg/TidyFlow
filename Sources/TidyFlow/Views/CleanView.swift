import SwiftUI
import TidyFlowCore

struct CleanView: View {
    @ObservedObject var store: OrganizerStore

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
                Button("Organize", systemImage: "checkmark.circle.fill") {
                    store.organizePreview()
                }
                .buttonStyle(.borderedProminent)
                .disabled(store.preview?.proposals.isEmpty ?? true)
            }

            summary

            PreviewTable(preview: store.preview)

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
            MetricTile(title: "Ready to move", value: "\(store.preview?.totalCount ?? 0)", symbolName: "tray.and.arrow.down")
            MetricTile(title: "Categories", value: "\(store.preview?.destinationCounts.count ?? 0)", symbolName: "folder")
            MetricTile(title: "Skipped safe folders", value: "\(store.preview?.skipped.count ?? 0)", symbolName: "shield")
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
