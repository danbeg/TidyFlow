import Foundation
import TidyFlowCore

@main
struct TidyFlowCoreChecks {
    static func main() throws {
        try categorizesKnownFileExtensionsAndFolders()
        try skipsManagedCategoryFolders()
        try buildsPreviewWithoutMovingFiles()
        try movesFilesAndRecordsUndoOperations()
        try renamesDestinationWhenFileAlreadyExists()
        try undoMovesFilesBackToOriginalLocation()
        try plansBulkRenameWithPrefixSuffixProjectAndDate()
        try filtersPreviewToSelectedItemsBeforeOrganizing()
        try plansAdvancedRenameWithReplacementCaseAndNumbering()
        try movesSingleAndBulkItemsToChosenFolder()
        try editsTagsForBulkItems()
        try suggestsProjectFolderForDocumentWithConfidence()
        print("TidyFlowCoreChecks passed")
    }

    private static func categorizesKnownFileExtensionsAndFolders() throws {
        let engine = SortRuleEngine.default

        check(engine.category(for: FileCandidate(name: "photo.HEIC", isDirectory: false)) == .images)
        check(engine.category(for: FileCandidate(name: "invoice.pdf", isDirectory: false)) == .documents)
        check(engine.category(for: FileCandidate(name: "archive.zip", isDirectory: false)) == .archives)
        check(engine.category(for: FileCandidate(name: "Client Project", isDirectory: true)) == .folders)
    }

    private static func skipsManagedCategoryFolders() throws {
        let engine = SortRuleEngine.default

        check(engine.shouldSkip(FileCandidate(name: "Images", isDirectory: true)))
        check(engine.shouldSkip(FileCandidate(name: "Other", isDirectory: true)))
        check(!engine.shouldSkip(FileCandidate(name: "Screenshots", isDirectory: true)))
    }

    private static func buildsPreviewWithoutMovingFiles() throws {
        let root = try TemporaryFolder()
        try root.writeFile(named: "photo.jpg", contents: "image")
        try root.writeFile(named: "notes.txt", contents: "notes")
        try root.writeFile(named: "unknown.custom", contents: "other")

        let preview = try SortPreviewBuilder(scanner: FileScanner(), engine: .default).preview(for: root.url)

        check(preview.proposals.count == 3)
        check(preview.destinationCounts[.images] == 1)
        check(preview.destinationCounts[.documents] == 1)
        check(preview.destinationCounts[.other] == 1)
        check(FileManager.default.fileExists(atPath: root.url.appending(path: "photo.jpg").path))
    }

    private static func movesFilesAndRecordsUndoOperations() throws {
        let root = try TemporaryFolder()
        try root.writeFile(named: "photo.jpg", contents: "image")

        let preview = try SortPreviewBuilder(scanner: FileScanner(), engine: .default).preview(for: root.url)
        let result = try FileMover().apply(preview)

        check(result.moved.count == 1)
        check(FileManager.default.fileExists(atPath: root.url.appending(path: "Images/photo.jpg").path))
        check(!FileManager.default.fileExists(atPath: root.url.appending(path: "photo.jpg").path))
        check(result.undoOperations.first?.originalURL.lastPathComponent == "photo.jpg")
    }

    private static func renamesDestinationWhenFileAlreadyExists() throws {
        let root = try TemporaryFolder()
        try root.writeFile(named: "photo.jpg", contents: "image")
        try root.createDirectory(named: "Images")
        try root.writeFile(named: "Images/photo.jpg", contents: "existing")

        let preview = try SortPreviewBuilder(scanner: FileScanner(), engine: .default).preview(for: root.url)
        let result = try FileMover().apply(preview)

        check(result.moved.first?.destinationURL.lastPathComponent == "photo 2.jpg")
        check(FileManager.default.fileExists(atPath: root.url.appending(path: "Images/photo 2.jpg").path))
    }

    private static func undoMovesFilesBackToOriginalLocation() throws {
        let root = try TemporaryFolder()
        try root.writeFile(named: "notes.txt", contents: "notes")

        let preview = try SortPreviewBuilder(scanner: FileScanner(), engine: .default).preview(for: root.url)
        let mover = FileMover()
        let result = try mover.apply(preview)

        try mover.undo(result.undoOperations)

        check(FileManager.default.fileExists(atPath: root.url.appending(path: "notes.txt").path))
        check(!FileManager.default.fileExists(atPath: root.url.appending(path: "Documents/notes.txt").path))
    }

    private static func plansBulkRenameWithPrefixSuffixProjectAndDate() throws {
        let items = [
            FileCandidate(name: "brief.pdf", isDirectory: false),
            FileCandidate(name: "Assets", isDirectory: true)
        ]
        let plan = BulkRenamePlanner().plan(
            candidates: items,
            options: RenameOptions(prefix: "ACME", suffix: "final", project: "Launch", date: date("2026-05-31"))
        )

        check(plan[0].proposedName == "ACME-Launch-2026-05-31-brief-final.pdf")
        check(plan[1].proposedName == "ACME-Launch-2026-05-31-Assets-final")
    }

    private static func filtersPreviewToSelectedItemsBeforeOrganizing() throws {
        let root = try TemporaryFolder()
        try root.writeFile(named: "photo.jpg", contents: "image")
        try root.writeFile(named: "notes.txt", contents: "notes")

        let preview = try SortPreviewBuilder(scanner: FileScanner(), engine: .default).preview(for: root.url)
        let selected = preview.filtered(to: Set([preview.proposals[0].id]))

        check(selected.proposals.count == 1)
        check(selected.proposals[0].id == preview.proposals[0].id)
        check(selected.skipped == preview.skipped)
    }

    private static func plansAdvancedRenameWithReplacementCaseAndNumbering() throws {
        let items = [
            FileCandidate(name: "Client Draft.pdf", isDirectory: false),
            FileCandidate(name: "Client Notes.txt", isDirectory: false)
        ]
        let plan = BulkRenamePlanner().plan(
            candidates: items,
            options: RenameOptions(
                prefix: "ACME",
                suffix: "approved",
                project: "",
                date: nil,
                findText: "Client",
                replaceText: "Launch",
                caseStyle: .kebab,
                numbering: NumberingOptions(start: 7, padding: 3, placement: .suffix)
            )
        )

        check(plan[0].proposedName == "acme-launch-draft-approved-007.pdf")
        check(plan[1].proposedName == "acme-launch-notes-approved-008.txt")
    }

    private static func movesSingleAndBulkItemsToChosenFolder() throws {
        let root = try TemporaryFolder()
        let destination = try TemporaryFolder()
        try root.writeFile(named: "one.txt", contents: "one")
        try root.writeFile(named: "two.txt", contents: "two")

        let items = [
            root.url.appending(path: "one.txt"),
            root.url.appending(path: "two.txt")
        ]

        let result = try ManualFileMover().move(items, to: destination.url)

        check(result.moved.count == 2)
        check(FileManager.default.fileExists(atPath: destination.url.appending(path: "one.txt").path))
        check(FileManager.default.fileExists(atPath: destination.url.appending(path: "two.txt").path))
    }

    private static func editsTagsForBulkItems() throws {
        let root = try TemporaryFolder()
        try root.writeFile(named: "tagged.txt", contents: "tagged")
        let fileURL = root.url.appending(path: "tagged.txt")
        let editor = FileTagEditor()

        try editor.add(["Project Alpha", "Needs Review"], to: [fileURL])
        var tags = try editor.tags(for: fileURL)
        check(tags.contains("Project Alpha"))
        check(tags.contains("Needs Review"))

        try editor.remove(["Needs Review"], from: [fileURL])
        tags = try editor.tags(for: fileURL)
        check(tags.contains("Project Alpha"))
        check(!tags.contains("Needs Review"))
    }

    private static func suggestsProjectFolderForDocumentWithConfidence() throws {
        let root = try TemporaryFolder()
        try root.writeFile(named: "Acme invoice.pdf", contents: "invoice")
        try root.createDirectory(named: "Acme Project")

        let suggestions = DocumentSuggestionEngine().suggestions(
            for: [root.url.appending(path: "Acme invoice.pdf")],
            projectFolders: [root.url.appending(path: "Acme Project", directoryHint: .isDirectory)]
        )

        check(suggestions.first?.destinationFolder.lastPathComponent == "Acme Project")
        check((suggestions.first?.confidence ?? 0) >= 0.6)
    }

    private static func check(
        _ condition: @autoclosure () -> Bool,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        guard condition() else {
            fatalError("Check failed", file: (file), line: line)
        }
    }

    private static func date(_ string: String) -> Date {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]
        return formatter.date(from: string)!
    }
}

private struct TemporaryFolder {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory
            .appending(path: "TidyFlowChecks-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    func writeFile(named name: String, contents: String) throws {
        let fileURL = url.appending(path: name)
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try contents.write(to: fileURL, atomically: true, encoding: .utf8)
    }

    func createDirectory(named name: String) throws {
        try FileManager.default.createDirectory(
            at: url.appending(path: name, directoryHint: .isDirectory),
            withIntermediateDirectories: true
        )
    }
}
