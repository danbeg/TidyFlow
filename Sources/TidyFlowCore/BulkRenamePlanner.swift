import Foundation

public struct RenameOptions: Hashable, Sendable {
    public var prefix: String
    public var suffix: String
    public var project: String
    public var date: Date?
    public var findText: String
    public var replaceText: String
    public var caseStyle: RenameCaseStyle
    public var numbering: NumberingOptions?

    public init(
        prefix: String = "",
        suffix: String = "",
        project: String = "",
        date: Date? = nil,
        findText: String = "",
        replaceText: String = "",
        caseStyle: RenameCaseStyle = .preserve,
        numbering: NumberingOptions? = nil
    ) {
        self.prefix = prefix
        self.suffix = suffix
        self.project = project
        self.date = date
        self.findText = findText
        self.replaceText = replaceText
        self.caseStyle = caseStyle
        self.numbering = numbering
    }
}

public enum RenameCaseStyle: String, CaseIterable, Hashable, Sendable, Identifiable {
    case preserve = "Preserve"
    case lower = "lowercase"
    case upper = "UPPERCASE"
    case title = "Title Case"
    case kebab = "kebab-case"
    case snake = "snake_case"

    public var id: String { rawValue }
}

public enum NumberPlacement: String, CaseIterable, Hashable, Sendable, Identifiable {
    case prefix = "Prefix"
    case suffix = "Suffix"

    public var id: String { rawValue }
}

public struct NumberingOptions: Hashable, Sendable {
    public var start: Int
    public var padding: Int
    public var placement: NumberPlacement

    public init(start: Int = 1, padding: Int = 3, placement: NumberPlacement = .suffix) {
        self.start = start
        self.padding = padding
        self.placement = placement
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
        candidates.enumerated().map { index, candidate in
            RenameProposal(
                originalName: candidate.name,
                proposedName: proposedName(for: candidate, index: index, options: options)
            )
        }
    }

    private func proposedName(for candidate: FileCandidate, index: Int, options: RenameOptions) -> String {
        var baseName = candidate.isDirectory ? candidate.name : (candidate.name as NSString).deletingPathExtension
        let fileExtension = candidate.isDirectory ? "" : (candidate.name as NSString).pathExtension
        if !options.findText.isEmpty {
            baseName = baseName.replacingOccurrences(of: options.findText, with: options.replaceText)
        }

        var parts: [String] = []
        append(options.prefix, to: &parts)
        if let numbering = options.numbering, numbering.placement == .prefix {
            parts.append(number(index: index, numbering: numbering))
        }
        append(options.project, to: &parts)
        if let date = options.date {
            parts.append(dateFormatter.string(from: date))
        }
        append(baseName, to: &parts)
        append(options.suffix, to: &parts)
        if let numbering = options.numbering, numbering.placement == .suffix {
            parts.append(number(index: index, numbering: numbering))
        }

        let renamedBase = applyCaseStyle(parts.joined(separator: "-"), style: options.caseStyle)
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

    private func number(index: Int, numbering: NumberingOptions) -> String {
        let value = numbering.start + index
        return String(format: "%0\(numbering.padding)d", value)
    }

    private func applyCaseStyle(_ value: String, style: RenameCaseStyle) -> String {
        switch style {
        case .preserve:
            return value
        case .lower:
            return value.lowercased()
        case .upper:
            return value.uppercased()
        case .title:
            return value
                .replacingOccurrences(of: "-", with: " ")
                .localizedCapitalized
                .replacingOccurrences(of: " ", with: "-")
        case .kebab:
            return tokenized(value).joined(separator: "-")
        case .snake:
            return tokenized(value).joined(separator: "_")
        }
    }

    private func tokenized(_ value: String) -> [String] {
        value
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
    }
}
