import Foundation

public struct FileCandidate: Hashable, Identifiable {
    public let url: URL?
    public let name: String
    public let isDirectory: Bool

    public var id: String { url?.path ?? "\(name)-\(isDirectory)" }

    public init(url: URL? = nil, name: String, isDirectory: Bool) {
        self.url = url
        self.name = name
        self.isDirectory = isDirectory
    }

    public var pathExtension: String {
        (name as NSString).pathExtension.lowercased()
    }
}
