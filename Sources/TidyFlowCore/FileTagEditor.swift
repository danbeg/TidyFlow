import Foundation
import Darwin

public struct FileTagEditor {
    private let attributeName = "com.apple.metadata:_kMDItemUserTags"

    public init() {}

    public func tags(for fileURL: URL) throws -> [String] {
        let path = fileURL.path
        let size = getxattr(path, attributeName, nil, 0, 0, 0)
        guard size > 0 else {
            return []
        }

        var bytes = [UInt8](repeating: 0, count: size)
        let readSize = getxattr(path, attributeName, &bytes, size, 0, 0)
        guard readSize > 0 else {
            return []
        }

        let data = Data(bytes.prefix(readSize))
        let rawTags = try PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String] ?? []
        return rawTags.map { rawTag in
            rawTag.components(separatedBy: "\n").first ?? rawTag
        }
    }

    public func add(_ tags: [String], to fileURLs: [URL]) throws {
        try update(fileURLs) { existing in
            Array(Set(existing).union(tags)).sorted()
        }
    }

    public func remove(_ tags: [String], from fileURLs: [URL]) throws {
        try update(fileURLs) { existing in
            let removed = Set(tags)
            return existing.filter { !removed.contains($0) }
        }
    }

    private func update(_ fileURLs: [URL], transform: ([String]) -> [String]) throws {
        for fileURL in fileURLs {
            let updatedTags = transform(try tags(for: fileURL))
            if updatedTags.isEmpty {
                removexattr(fileURL.path, attributeName, 0)
                continue
            }

            let rawTags = updatedTags.map { "\($0)\n0" }
            let data = try PropertyListSerialization.data(fromPropertyList: rawTags, format: .binary, options: 0)
            try data.withUnsafeBytes { buffer in
                let result = setxattr(fileURL.path, attributeName, buffer.baseAddress, data.count, 0, 0)
                if result != 0 {
                    throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
                }
            }
        }
    }
}
