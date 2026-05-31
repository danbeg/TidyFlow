import Foundation

public struct ManualFileMover {
    private let fileManager: FileManager

    public init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    public func move(_ sourceURLs: [URL], to destinationFolderURL: URL) throws -> MoveResult {
        try fileManager.createDirectory(at: destinationFolderURL, withIntermediateDirectories: true)

        var moved: [CompletedMove] = []
        var undoOperations: [UndoOperation] = []

        for sourceURL in sourceURLs {
            let destinationURL = availableDestinationURL(
                in: destinationFolderURL,
                fileName: sourceURL.lastPathComponent
            )
            try fileManager.moveItem(at: sourceURL, to: destinationURL)
            moved.append(CompletedMove(originalURL: sourceURL, destinationURL: destinationURL, category: .other))
            undoOperations.append(UndoOperation(originalURL: sourceURL, movedURL: destinationURL))
        }

        return MoveResult(moved: moved, undoOperations: undoOperations)
    }

    private func availableDestinationURL(in folderURL: URL, fileName: String) -> URL {
        let original = folderURL.appending(path: fileName)
        guard fileManager.fileExists(atPath: original.path) else {
            return original
        }

        let baseName = (fileName as NSString).deletingPathExtension
        let fileExtension = (fileName as NSString).pathExtension
        var index = 2

        while true {
            let candidateName = fileExtension.isEmpty ? "\(baseName) \(index)" : "\(baseName) \(index).\(fileExtension)"
            let candidateURL = folderURL.appending(path: candidateName)
            if !fileManager.fileExists(atPath: candidateURL.path) {
                return candidateURL
            }
            index += 1
        }
    }
}
