import Foundation

public struct SortRuleEngine: Sendable {
    public let extensionMap: [FileCategory: Set<String>]
    public let managedCategories: Set<String>

    public init(extensionMap: [FileCategory: Set<String>], managedCategories: Set<String>) {
        self.extensionMap = extensionMap
        self.managedCategories = managedCategories
    }

    public static let `default` = SortRuleEngine(
        extensionMap: [
            .images: ["jpg", "jpeg", "png", "gif", "heic", "tiff", "bmp", "webp", "svg", "ico"],
            .documents: ["pdf", "doc", "docx", "txt", "rtf", "md", "odt", "pages", "xls", "xlsx", "ppt", "pptx", "csv"],
            .videos: ["mp4", "mov", "avi", "mkv", "webm", "flv", "wmv", "mpeg"],
            .audio: ["mp3", "m4a", "wav", "flac", "aac", "ogg", "wma"],
            .archives: ["zip", "tar", "gz", "rar", "7z", "dmg", "iso", "bz2", "xz"],
            .apps: ["app", "exe", "bat", "msi"],
            .code: ["sh", "py", "js", "ts", "html", "css", "json", "java", "cpp", "rb", "swift", "php", "go", "pl", "lua", "cs"]
        ],
        managedCategories: Set(FileCategory.allCases.map(\.folderName))
    )

    public func category(for candidate: FileCandidate) -> FileCategory {
        if candidate.isDirectory {
            return .folders
        }

        for category in FileCategory.allCases {
            if extensionMap[category]?.contains(candidate.pathExtension) == true {
                return category
            }
        }

        return .other
    }

    public func shouldSkip(_ candidate: FileCandidate) -> Bool {
        candidate.isDirectory && managedCategories.contains(candidate.name)
    }
}
