import Foundation

public struct MoveProposal: Hashable, Identifiable {
    public let sourceURL: URL
    public let category: FileCategory
    public let destinationFolderURL: URL

    public var id: String { sourceURL.path }
    public var fileName: String { sourceURL.lastPathComponent }

    public init(sourceURL: URL, category: FileCategory, destinationFolderURL: URL) {
        self.sourceURL = sourceURL
        self.category = category
        self.destinationFolderURL = destinationFolderURL
    }
}

public struct SortPreview: Hashable {
    public let folderURL: URL
    public let proposals: [MoveProposal]
    public let skipped: [FileCandidate]

    public init(folderURL: URL, proposals: [MoveProposal], skipped: [FileCandidate]) {
        self.folderURL = folderURL
        self.proposals = proposals
        self.skipped = skipped
    }

    public var destinationCounts: [FileCategory: Int] {
        Dictionary(grouping: proposals, by: \.category).mapValues(\.count)
    }

    public var totalCount: Int { proposals.count }

    public func filtered(to selectedIDs: Set<String>) -> SortPreview {
        guard !selectedIDs.isEmpty else { return self }
        return SortPreview(
            folderURL: folderURL,
            proposals: proposals.filter { selectedIDs.contains($0.id) },
            skipped: skipped
        )
    }
}

public struct SortPreviewBuilder {
    private let scanner: FileScanner
    private let engine: SortRuleEngine

    public init(scanner: FileScanner, engine: SortRuleEngine) {
        self.scanner = scanner
        self.engine = engine
    }

    public func preview(for folderURL: URL) throws -> SortPreview {
        var proposals: [MoveProposal] = []
        var skipped: [FileCandidate] = []

        for candidate in try scanner.candidates(in: folderURL) {
            if engine.shouldSkip(candidate) {
                skipped.append(candidate)
                continue
            }

            guard let sourceURL = candidate.url else {
                skipped.append(candidate)
                continue
            }

            let category = engine.category(for: candidate)
            proposals.append(
                MoveProposal(
                    sourceURL: sourceURL,
                    category: category,
                    destinationFolderURL: folderURL.appending(path: category.folderName, directoryHint: .isDirectory)
                )
            )
        }

        return SortPreview(folderURL: folderURL, proposals: proposals, skipped: skipped)
    }
}
