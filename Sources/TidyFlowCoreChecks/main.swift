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

    private static func check(
        _ condition: @autoclosure () -> Bool,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        guard condition() else {
            fatalError("Check failed", file: (file), line: line)
        }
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
