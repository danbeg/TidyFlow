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
    @Published var requirePreviewBeforeAutomation = true
    @Published var maxFilesPerAutomationRun = 100
    @Published var automationPresets: [AutomationPreset] = [
        AutomationPreset(name: "Downloads reset", folderDescription: "Downloads", schedule: "Manual", isEnabled: false),
        AutomationPreset(name: "Desktop calm", folderDescription: "Desktop", schedule: "Friday afternoon", isEnabled: false)
    ]

    private let previewBuilder = SortPreviewBuilder(scanner: FileScanner(), engine: .default)
    private let mover = FileMover()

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

    func organizePreview() {
        guard let preview else {
            statusMessage = "Scan a folder before organizing."
            return
        }

        do {
            let result = try mover.apply(preview)
            lastMoveResult = result
            activityItems.insert("Moved \(result.moved.count) item\(result.moved.count == 1 ? "" : "s") in \(preview.folderURL.lastPathComponent).", at: 0)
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
}
