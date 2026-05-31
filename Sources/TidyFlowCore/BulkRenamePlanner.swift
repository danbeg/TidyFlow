import Foundation

public struct RenameOptions: Hashable, Sendable {
    public var prefix: String
    public var suffix: String
    public var project: String
    public var date: Date?

    public init(prefix: String = "", suffix: String = "", project: String = "", date: Date? = nil) {
        self.prefix = prefix
        self.suffix = suffix
        self.project = project
        self.date = date
    }
}

public struct RenameProposal: Hashable, Identifiable, Sendable {
    public let originalName: String
    public let proposedName: String

    public var id: String { originalName }
}

public struct BulkRenamePlanner: Sendable {
    private let dateFormatter: DateFormatter

    public init() {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        dateFormatter = formatter
    }

    public func plan(candidates: [FileCandidate], options: RenameOptions) -> [RenameProposal] {
        candidates.map { candidate in
            RenameProposal(
                originalName: candidate.name,
                proposedName: proposedName(for: candidate, options: options)
            )
        }
    }

    private func proposedName(for candidate: FileCandidate, options: RenameOptions) -> String {
        let baseName = candidate.isDirectory ? candidate.name : (candidate.name as NSString).deletingPathExtension
        let fileExtension = candidate.isDirectory ? "" : (candidate.name as NSString).pathExtension

        var parts: [String] = []
        append(options.prefix, to: &parts)
        append(options.project, to: &parts)
        if let date = options.date {
            parts.append(dateFormatter.string(from: date))
        }
        append(baseName, to: &parts)
        append(options.suffix, to: &parts)

        let renamedBase = parts.joined(separator: "-")
        if fileExtension.isEmpty {
            return renamedBase
        }
        return "\(renamedBase).\(fileExtension)"
    }

    private func append(_ value: String, to parts: inout [String]) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            parts.append(trimmed)
        }
    }
}
