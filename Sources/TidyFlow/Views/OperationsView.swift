import SwiftUI
import TidyFlowCore

struct OperationsView: View {
    @ObservedObject var store: OrganizerStore
    @State private var selectedIDs: Set<String> = []
    @State private var selectedTool = OperationTool.rename
    @State private var prefix = ""
    @State private var suffix = ""
    @State private var project = ""
    @State private var includeDate = true
    @State private var findText = ""
    @State private var replaceText = ""
    @State private var caseStyle = RenameCaseStyle.preserve
    @State private var useNumbering = false
    @State private var numberStart = 1
    @State private var numberPadding = 3
    @State private var numberPlacement = NumberPlacement.suffix
    @State private var tagText = ""

    private var proposals: [MoveProposal] {
        store.preview?.proposals ?? []
    }

    private var effectiveIDs: Set<String> {
        selectedIDs.isEmpty ? Set(proposals.map(\.id)) : selectedIDs
    }

    private var numbering: NumberingOptions? {
        useNumbering ? NumberingOptions(start: numberStart, padding: numberPadding, placement: numberPlacement) : nil
    }

    private var renamePlan: [RenameProposal] {
        store.renamePreview(
            ids: effectiveIDs,
            prefix: prefix,
            suffix: suffix,
            project: project,
            includeDate: includeDate,
            findText: findText,
            replaceText: replaceText,
            caseStyle: caseStyle,
            numbering: numbering
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            header
            selectionBar

            HStack(alignment: .top, spacing: 18) {
                itemList
                    .frame(minWidth: 390)

                VStack(alignment: .leading, spacing: 14) {
                    Picker("Tool", selection: $selectedTool) {
                        ForEach(OperationTool.allCases) { tool in
                            Label(tool.rawValue, systemImage: tool.symbolName).tag(tool)
                        }
                    }
                    .pickerStyle(.segmented)

                    switch selectedTool {
                    case .rename:
                        renamePanel
                    case .move:
                        movePanel
                    case .tags:
                        tagPanel
                    }
                }
            }

            Text(store.statusMessage)
                .foregroundStyle(.secondary)
        }
        .padding(24)
        .navigationTitle("Operations")
        .onChange(of: proposals.map(\.id)) { _, ids in
            selectedIDs = Set(ids)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Bulk operations")
                .font(.largeTitle.weight(.semibold))
            Text("Select all, some, or one file. Rename, move, and tag tools all use the same selected working set.")
                .foregroundStyle(.secondary)
        }
    }

    private var selectionBar: some View {
        HStack(spacing: 10) {
            Label("\(selectedIDs.count) of \(proposals.count) selected", systemImage: "checklist")
                .font(.headline)
            Spacer()
            Button("Select All") { selectedIDs = Set(proposals.map(\.id)) }
                .disabled(proposals.isEmpty)
            Button("None") { selectedIDs.removeAll() }
                .disabled(selectedIDs.isEmpty)
            Button("Invert") {
                selectedIDs = Set(proposals.map(\.id)).subtracting(selectedIDs)
            }
            .disabled(proposals.isEmpty)
        }
    }

    private var itemList: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Working set")
                .font(.headline)
            if proposals.isEmpty {
                ContentUnavailableView("No scanned items", systemImage: "list.bullet.rectangle", description: Text("Scan a folder in Clean before using operations."))
                    .frame(minHeight: 420)
            } else {
                List(proposals) { proposal in
                    Toggle(isOn: binding(for: proposal.id)) {
                        Label(proposal.fileName, systemImage: proposal.category.symbolName)
                    }
                    .toggleStyle(.checkbox)
                }
                .frame(minHeight: 420)
            }
        }
    }

    private var renamePanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Rename builder")
                .font(.headline)

            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 10) {
                GridRow {
                    TextField("Prefix", text: $prefix)
                    TextField("Project", text: $project)
                }
                GridRow {
                    TextField("Suffix", text: $suffix)
                    Toggle("Date", isOn: $includeDate)
                }
                GridRow {
                    TextField("Find text", text: $findText)
                    TextField("Replace with", text: $replaceText)
                }
            }

            Picker("Case", selection: $caseStyle) {
                ForEach(RenameCaseStyle.allCases) { style in
                    Text(style.rawValue).tag(style)
                }
            }

            HStack {
                Toggle("Number", isOn: $useNumbering)
                Stepper("Start \(numberStart)", value: $numberStart, in: 0...9999)
                Stepper("Pad \(numberPadding)", value: $numberPadding, in: 1...8)
                Picker("Placement", selection: $numberPlacement) {
                    ForEach(NumberPlacement.allCases) { placement in
                        Text(placement.rawValue).tag(placement)
                    }
                }
                .frame(width: 130)
            }

            Button("Apply Rename to Selection", systemImage: "textformat") {
                store.applyBulkRename(
                    ids: effectiveIDs,
                    prefix: prefix,
                    suffix: suffix,
                    project: project,
                    includeDate: includeDate,
                    findText: findText,
                    replaceText: replaceText,
                    caseStyle: caseStyle,
                    numbering: numbering
                )
            }
            .buttonStyle(.borderedProminent)
            .disabled(effectiveIDs.isEmpty || renamePlan.isEmpty)

            Divider()

            Text("Live preview")
                .font(.subheadline.weight(.semibold))
            List(renamePlan.prefix(10)) { proposal in
                VStack(alignment: .leading, spacing: 2) {
                    Text(proposal.originalName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(proposal.proposedName)
                        .font(.caption.weight(.medium))
                }
            }
            .frame(minHeight: 180)
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
    }

    private var movePanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Move")
                .font(.headline)
            Text("Move one selected item, several selected items, or all scanned items into any folder. Name conflicts are handled with numbered copies.")
                .foregroundStyle(.secondary)
            Button("Choose Destination and Move", systemImage: "folder.fill.badge.plus") {
                store.chooseDestinationAndMove(ids: effectiveIDs)
            }
            .buttonStyle(.borderedProminent)
            .disabled(effectiveIDs.isEmpty)
            Text(selectedIDs.isEmpty ? "No manual selection: this will move all scanned items." : "This will move \(selectedIDs.count) selected item\(selectedIDs.count == 1 ? "" : "s").")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
    }

    private var tagPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Finder tags")
                .font(.headline)
            TextField("Tags, comma separated", text: $tagText)
            HStack {
                Button("Add Tags", systemImage: "tag") {
                    store.addTags(tagText, ids: effectiveIDs)
                }
                Button("Remove Tags", systemImage: "tag.slash") {
                    store.removeTags(tagText, ids: effectiveIDs)
                }
            }
            .disabled(effectiveIDs.isEmpty)
            Text(selectedIDs.isEmpty ? "No manual selection: applies to all scanned items." : "Applies to \(selectedIDs.count) selected item\(selectedIDs.count == 1 ? "" : "s").")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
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

private enum OperationTool: String, CaseIterable, Identifiable {
    case rename = "Rename"
    case move = "Move"
    case tags = "Tags"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .rename: "textformat"
        case .move: "folder"
        case .tags: "tag"
        }
    }
}
