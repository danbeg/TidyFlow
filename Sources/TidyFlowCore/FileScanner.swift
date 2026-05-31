import Foundation

public struct FileScanner {
    private let fileManager: FileManager

    public init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    public func candidates(in folderURL: URL) throws -> [FileCandidate] {
        let urls = try fileManager.contentsOfDirectory(
            at: folderURL,
            includingPropertiesForKeys: [.isDirectoryKey, .isHiddenKey],
            options: [.skipsHiddenFiles]
        )

        return try urls
            .filter { url in
                let values = try url.resourceValues(forKeys: [.isHiddenKey])
                return values.isHidden != true
            }
            .map { url in
                let values = try url.resourceValues(forKeys: [.isDirectoryKey])
                return FileCandidate(
                    url: url,
                    name: url.lastPathComponent,
                    isDirectory: values.isDirectory == true
                )
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}
