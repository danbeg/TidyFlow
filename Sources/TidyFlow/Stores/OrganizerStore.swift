import AppKit
import Foundation
import TidyFlowCore

@MainActor
final class OrganizerStore: ObservableObject {
    @Published private(set) var selectedFolderURL: URL?
    @Published private(set) var preview: SortPreview?
    @Published private(set) var lastMoveResult: MoveResult?
    @Published private(set) var activityItems: [String] = []
    @Published var statusMessage = "Choose a folder to preview a safe cleanup."
    @Published var aiAssistEnabled = false
    @Published var llmProvider = "Local LLM"
    @Published var localLLMEndpoint = "http://localhost:11434"
    @Published var apiModelName = "gpt-4.1-mini"
    @Published var apiKeyReference = ""
    @Published var requirePreviewBeforeAutomation = true
    @Published var maxFilesPerAutomationRun = 100
    @Published var automationPresets: [AutomationPreset] = [
        AutomationPreset(name: "Downloads reset", folderDescription: "Downloads", schedule: "Manual", isEnabled: false),
        AutomationPreset(name: "Desktop calm", folderDescription: "Desktop", schedule: "Friday afternoon", isEnabled: false)
    ]

    private let previewBuilder = SortPreviewBuilder(scanner: FileScanner(), engine: .default)
    private let mover = FileMover()
    private let manualMover = ManualFileMover()
    private let tagEditor = FileTagEditor()
    private let suggestionEngine = DocumentSuggestionEngine()

    var canUndo: Bool {
        lastMoveResult?.undoOperations.isEmpty == false
    }

    var suggestions: [AISuggestion] {
        guard let preview else {
            return [
                AISuggestion(
                    title: "Scan a folder first",
                    explanation: "AI Assist uses local filenames, dates, and folder context after a preview exists.",
                    confidence: 1,
                    category: nil
                )
            ]
        }

        var suggestions: [AISuggestion] = []

        if (preview.destinationCounts[.other] ?? 0) > 0 {
            suggestions.append(
                AISuggestion(
                    title: "Review uncategorized files",
                    explanation: "Some files landed in Other. TidyFlow can suggest a new rule after you confirm the pattern.",
                    confidence: 0.72,
                    category: .other
                )
            )
        }

        if (preview.destinationCounts[.documents] ?? 0) >= 3 {
            suggestions.append(
                AISuggestion(
                    title: "Create a Documents preset",
                    explanation: "This folder has several document-like files. A reusable preset could keep future cleanups consistent.",
                    confidence: 0.84,
                    category: .documents
                )
            )
        }

        if preview.proposals.contains(where: { $0.fileName.localizedCaseInsensitiveContains("screenshot") }) {
            suggestions.append(
                AISuggestion(
                    title: "Add a Screenshots category",
                    explanation: "Screenshot filenames are common enough to deserve their own destination instead of Images.",
                    confidence: 0.88,
                    category: .images
                )
            )
        }

        if suggestions.isEmpty {
            suggestions.append(
                AISuggestion(
                    title: "Classic rules look sufficient",
                    explanation: "The deterministic rules produced a clean preview. No AI-created rule is needed for this folder.",
                    confidence: 0.91,
                    category: nil
                )
            )
        }

        return suggestions
    }

    var documentMoveSuggestions: [DocumentMoveSuggestion] {
        guard let preview else { return [] }
        let documentURLs = preview.proposals
            .filter { $0.category == .documents || $0.category == .other }
            .map(\.sourceURL)
        return suggestionEngine.suggestions(for: documentURLs, projectFolders: projectFolders())
    }

    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.title = "Choose a folder to clean"
        panel.prompt = "Choose"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false

        guard panel.runModal() == .OK, let url = panel.url else {
            statusMessage = "Folder selection cancelled."
            return
        }

        selectedFolderURL = url
        scan(folderURL: url)
    }

    func useDownloadsFolder() {
        scan(folderURL: FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0])
    }

    func useDesktopFolder() {
        scan(folderURL: FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask)[0])
    }

    func scanSelectedFolder() {
        guard let selectedFolderURL else {
            statusMessage = "Choose a folder before scanning."
            return
        }
        scan(folderURL: selectedFolderURL)
    }

    func organizePreview(selectedIDs: Set<String> = []) {
        guard let preview else {
            statusMessage = "Scan a folder before organizing."
            return
        }
        let workingPreview = preview.filtered(to: selectedIDs)
        guard !workingPreview.proposals.isEmpty else {
            statusMessage = "Select at least one file or choose Select All before organizing."
            return
        }

        do {
            let result = try mover.apply(workingPreview)
            lastMoveResult = result
            activityItems.insert("Moved \(result.moved.count) selected item\(result.moved.count == 1 ? "" : "s") in \(preview.folderURL.lastPathComponent).", at: 0)
            statusMessage = "Cleanup complete. You can undo the last run if needed."
            self.preview = nil
            scan(folderURL: preview.folderURL)
        } catch {
            statusMessage = "Cleanup failed: \(error.localizedDescription)"
        }
    }

    func undoLastCleanup() {
        guard let lastMoveResult else {
            statusMessage = "There is no cleanup to undo."
            return
        }

        do {
            try mover.undo(lastMoveResult.undoOperations)
            activityItems.insert("Undid \(lastMoveResult.undoOperations.count) move\(lastMoveResult.undoOperations.count == 1 ? "" : "s").", at: 0)
            statusMessage = "Last cleanup was undone."
            self.lastMoveResult = nil
            scanSelectedFolder()
        } catch {
            statusMessage = "Undo failed: \(error.localizedDescription)"
        }
    }

    func renamePreview(
        ids: Set<String> = [],
        prefix: String,
        suffix: String,
        project: String,
        includeDate: Bool,
        findText: String = "",
        replaceText: String = "",
        caseStyle: RenameCaseStyle = .preserve,
        numbering: NumberingOptions? = nil
    ) -> [RenameProposal] {
        guard let preview else { return [] }
        let candidates = preview.proposals
            .filter { ids.isEmpty || ids.contains($0.id) }
            .map {
            FileCandidate(
                url: $0.sourceURL,
                name: $0.sourceURL.lastPathComponent,
                isDirectory: fileIsDirectory($0.sourceURL)
            )
        }
        return BulkRenamePlanner().plan(
            candidates: candidates,
            options: RenameOptions(
                prefix: prefix,
                suffix: suffix,
                project: project,
                date: includeDate ? Date() : nil,
                findText: findText,
                replaceText: replaceText,
                caseStyle: caseStyle,
                numbering: numbering
            )
        )
    }

    func applyBulkRename(
        ids: Set<String> = [],
        prefix: String,
        suffix: String,
        project: String,
        includeDate: Bool,
        findText: String = "",
        replaceText: String = "",
        caseStyle: RenameCaseStyle = .preserve,
        numbering: NumberingOptions? = nil
    ) {
        guard let preview else {
            statusMessage = "Scan a folder before renaming."
            return
        }

        let selectedProposals = preview.proposals.filter { ids.isEmpty || ids.contains($0.id) }
        let proposals = renamePreview(
            ids: ids,
            prefix: prefix,
            suffix: suffix,
            project: project,
            includeDate: includeDate,
            findText: findText,
            replaceText: replaceText,
            caseStyle: caseStyle,
            numbering: numbering
        )
        guard !selectedProposals.isEmpty else {
            statusMessage = "Select at least one item before renaming."
            return
        }
        do {
            for (moveProposal, renameProposal) in zip(selectedProposals, proposals) {
                let destinationURL = moveProposal.sourceURL.deletingLastPathComponent().appending(path: renameProposal.proposedName)
                guard destinationURL != moveProposal.sourceURL else { continue }
                try FileManager.default.moveItem(at: moveProposal.sourceURL, to: destinationURL)
            }
            activityItems.insert("Renamed \(proposals.count) item\(proposals.count == 1 ? "" : "s").", at: 0)
            statusMessage = "Bulk rename complete."
            scan(folderURL: preview.folderURL)
        } catch {
            statusMessage = "Rename failed: \(error.localizedDescription)"
        }
    }

    func moveItems(withIDs ids: Set<String>, to destinationFolderURL: URL) {
        guard let preview else {
            statusMessage = "Scan a folder before moving files."
            return
        }

        let sourceURLs = preview.proposals
            .filter { ids.isEmpty || ids.contains($0.id) }
            .map(\.sourceURL)

        do {
            let result = try manualMover.move(sourceURLs, to: destinationFolderURL)
            lastMoveResult = result
            activityItems.insert("Moved \(result.moved.count) item\(result.moved.count == 1 ? "" : "s") to \(destinationFolderURL.lastPathComponent).", at: 0)
            statusMessage = "Move complete."
            scan(folderURL: preview.folderURL)
        } catch {
            statusMessage = "Move failed: \(error.localizedDescription)"
        }
    }

    func chooseDestinationAndMove(ids: Set<String>) {
        let panel = NSOpenPanel()
        panel.title = ids.isEmpty ? "Move all previewed items to folder" : "Move selected items to folder"
        panel.prompt = "Move"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else {
            statusMessage = "Move cancelled."
            return
        }
        moveItems(withIDs: ids, to: url)
    }

    func addTags(_ tagText: String, ids: Set<String>) {
        editTags(tagText, ids: ids, mode: .add)
    }

    func removeTags(_ tagText: String, ids: Set<String>) {
        editTags(tagText, ids: ids, mode: .remove)
    }

    func approveDocumentSuggestion(_ suggestion: DocumentMoveSuggestion) {
        do {
            let result = try manualMover.move([suggestion.documentURL], to: suggestion.destinationFolder)
            lastMoveResult = result
            activityItems.insert(
                "AI suggestion approved: moved \(suggestion.documentURL.lastPathComponent) to \(suggestion.destinationFolder.lastPathComponent) at \(Int(suggestion.confidence * 100))% confidence.",
                at: 0
            )
            statusMessage = "AI suggestion approved and moved."
            scanSelectedFolder()
        } catch {
            statusMessage = "AI move failed: \(error.localizedDescription)"
        }
    }

    private func scan(folderURL: URL) {
        do {
            selectedFolderURL = folderURL
            preview = try previewBuilder.preview(for: folderURL)
            statusMessage = "Preview ready for \(folderURL.lastPathComponent)."
            activityItems.insert("Scanned \(folderURL.lastPathComponent).", at: 0)
        } catch {
            preview = nil
            statusMessage = "Scan failed: \(error.localizedDescription)"
        }
    }

    private enum TagEditMode {
        case add
        case remove
    }

    private func editTags(_ tagText: String, ids: Set<String>, mode: TagEditMode) {
        guard let preview else {
            statusMessage = "Scan a folder before editing tags."
            return
        }
        let tags = tagText
            .split(separator: ",")
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !tags.isEmpty else {
            statusMessage = "Enter at least one tag."
            return
        }
        let urls = preview.proposals
            .filter { ids.isEmpty || ids.contains($0.id) }
            .map(\.sourceURL)

        do {
            switch mode {
            case .add:
                try tagEditor.add(tags, to: urls)
                activityItems.insert("Added tags to \(urls.count) item\(urls.count == 1 ? "" : "s").", at: 0)
            case .remove:
                try tagEditor.remove(tags, from: urls)
                activityItems.insert("Removed tags from \(urls.count) item\(urls.count == 1 ? "" : "s").", at: 0)
            }
            statusMessage = "Tag update complete."
        } catch {
            statusMessage = "Tag update failed: \(error.localizedDescription)"
        }
    }

    private func projectFolders() -> [URL] {
        guard let selectedFolderURL else { return [] }
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: selectedFolderURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        )) ?? []

        return urls.filter { url in
            let isDirectory = (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true
            return isDirectory && !SortRuleEngine.default.managedCategories.contains(url.lastPathComponent)
        }
    }

    private func fileIsDirectory(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true
    }
}
