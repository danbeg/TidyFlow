import Foundation

public struct DocumentMoveSuggestion: Hashable, Identifiable, Sendable {
    public let documentURL: URL
    public let destinationFolder: URL
    public let confidence: Double
    public let reason: String

    public var id: String { "\(documentURL.path)->\(destinationFolder.path)" }
}

public struct DocumentSuggestionEngine: Sendable {
    public init() {}

    public func suggestions(for documentURLs: [URL], projectFolders: [URL]) -> [DocumentMoveSuggestion] {
        documentURLs.compactMap { documentURL in
            bestSuggestion(for: documentURL, projectFolders: projectFolders)
        }
    }

    private func bestSuggestion(for documentURL: URL, projectFolders: [URL]) -> DocumentMoveSuggestion? {
        let documentTokens = tokens(from: documentURL.deletingPathExtension().lastPathComponent)
        guard !documentTokens.isEmpty else { return nil }

        let scored: [(folderURL: URL, confidence: Double, overlap: Int)] = projectFolders.map { folderURL in
            let projectTokens = tokens(from: folderURL.lastPathComponent)
            let overlap = documentTokens.intersection(projectTokens).count
            let denominator = max(projectTokens.count, 1)
            let confidence = min(0.98, Double(overlap) / Double(denominator) + (overlap > 0 ? 0.35 : 0))
            return (folderURL: folderURL, confidence: confidence, overlap: overlap)
        }
        .sorted { $0.confidence > $1.confidence }

        guard let best = scored.first, best.overlap > 0 else {
            return nil
        }

        return DocumentMoveSuggestion(
            documentURL: documentURL,
            destinationFolder: best.folderURL,
            confidence: best.confidence,
            reason: "Filename terms match the existing project folder \"\(best.folderURL.lastPathComponent)\"."
        )
    }

    private func tokens(from value: String) -> Set<String> {
        let words = value
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count > 2 }
        return Set(words)
    }
}
