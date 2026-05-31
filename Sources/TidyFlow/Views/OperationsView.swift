import SwiftUI
import TidyFlowCore

struct OperationsView: View {
    @ObservedObject var store: OrganizerStore
    @State private var selectedIDs: Set<String> = []
    @State private var prefix = ""
    @State private var suffix = ""
    @State private var project = ""
    @State private var includeDate = true
    @State private var tagText = ""

    private var renamePlan: [RenameProposal] {
        store.renamePreview(prefix: prefix, suffix: suffix, project: project, includeDate: includeDate)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            header

            HStack(alignment: .top, spacing: 18) {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Items")
                        .font(.headline)
                    itemList
                    HStack {
                        Button("Move Selected", systemImage: "folder") {
                            store.chooseDestinationAndMove(ids: selectedIDs)
                        }
                        .disabled(selectedIDs.isEmpty)
                        Button("Move All", systemImage: "folder.fill.badge.plus") {
                            store.chooseDestinationAndMove(ids: [])
                        }
                        .disabled(store.preview?.proposals.isEmpty ?? true)
                    }
                }
                .frame(minWidth: 430)

                VStack(alignment: .leading, spacing: 16) {
                    renameControls
                    tagControls
                }
            }

            Text(store.statusMessage)
                .foregroundStyle(.secondary)
        }
        .padding(24)
        .navigationTitle("Operations")
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Rename, move, and tag in bulk")
                .font(.largeTitle.weight(.semibold))
            Text("Use the current scan preview as the working set. Select one item for single-file actions, or leave selection empty for bulk actions.")
                .foregroundStyle(.secondary)
        }
    }

    private var itemList: some View {
        Group {
            if let proposals = store.preview?.proposals, !proposals.isEmpty {
                List(proposals, selection: $selectedIDs) { proposal in
                    Label(proposal.fileName, systemImage: proposal.category.symbolName)
                        .tag(proposal.id)
                }
                .frame(minHeight: 340)
            } else {
                ContentUnavailableView("No scanned items", systemImage: "list.bullet.rectangle", description: Text("Scan a folder in Clean before using operations."))
                    .frame(minHeight: 340)
            }
        }
    }

    private var renameControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Bulk renamer")
                .font(.headline)
            TextField("Prefix", text: $prefix)
            TextField("Project", text: $project)
            TextField("Suffix", text: $suffix)
            Toggle("Add date", isOn: $includeDate)
            Button("Apply Rename", systemImage: "textformat") {
                store.applyBulkRename(prefix: prefix, suffix: suffix, project: project, includeDate: includeDate)
            }
            .disabled(renamePlan.isEmpty)

            Divider()

            Text("Preview")
                .font(.subheadline.weight(.semibold))
            ForEach(renamePlan.prefix(5)) { proposal in
                VStack(alignment: .leading, spacing: 2) {
                    Text(proposal.originalName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(proposal.proposedName)
                        .font(.caption.weight(.medium))
                }
            }
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
    }

    private var tagControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Bulk tags")
                .font(.headline)
            TextField("Tags, comma separated", text: $tagText)
            HStack {
                Button("Add Tags", systemImage: "tag") {
                    store.addTags(tagText, ids: selectedIDs)
                }
                Button("Remove Tags", systemImage: "tag.slash") {
                    store.removeTags(tagText, ids: selectedIDs)
                }
            }
            Text(selectedIDs.isEmpty ? "No selection: applies to all previewed items." : "Applies to \(selectedIDs.count) selected item\(selectedIDs.count == 1 ? "" : "s").")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
    }
}
