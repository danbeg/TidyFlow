import Foundation

public struct CompletedMove: Hashable, Identifiable {
    public let originalURL: URL
    public let destinationURL: URL
    public let category: FileCategory

    public var id: String { "\(originalURL.path)->\(destinationURL.path)" }
}

public struct UndoOperation: Hashable {
    public let originalURL: URL
    public let movedURL: URL
}

public struct MoveResult: Hashable {
    public let moved: [CompletedMove]
    public let undoOperations: [UndoOperation]
}

public struct FileMover {
    private let fileManager: FileManager

    public init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    public func apply(_ preview: SortPreview) throws -> MoveResult {
        var moved: [CompletedMove] = []
        var undoOperations: [UndoOperation] = []

        for proposal in preview.proposals {
            try fileManager.createDirectory(
                at: proposal.destinationFolderURL,
                withIntermediateDirectories: true
            )

            let destinationURL = availableDestinationURL(
                in: proposal.destinationFolderURL,
                fileName: proposal.sourceURL.lastPathComponent
            )
            try fileManager.moveItem(at: proposal.sourceURL, to: destinationURL)

            moved.append(
                CompletedMove(
                    originalURL: proposal.sourceURL,
                    destinationURL: destinationURL,
                    category: proposal.category
                )
            )
            undoOperations.append(UndoOperation(originalURL: proposal.sourceURL, movedURL: destinationURL))
        }

        return MoveResult(moved: moved, undoOperations: undoOperations)
    }

    public func undo(_ operations: [UndoOperation]) throws {
        for operation in operations.reversed() {
            guard fileManager.fileExists(atPath: operation.movedURL.path) else {
                continue
            }

            if fileManager.fileExists(atPath: operation.originalURL.path) {
                try fileManager.removeItem(at: operation.movedURL)
            } else {
                try fileManager.moveItem(at: operation.movedURL, to: operation.originalURL)
            }
        }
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
            let candidateName: String
            if fileExtension.isEmpty {
                candidateName = "\(baseName) \(index)"
            } else {
                candidateName = "\(baseName) \(index).\(fileExtension)"
            }

            let candidateURL = folderURL.appending(path: candidateName)
            if !fileManager.fileExists(atPath: candidateURL.path) {
                return candidateURL
            }
            index += 1
        }
    }
}
