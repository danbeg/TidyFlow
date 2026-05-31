import Foundation

public enum FileCategory: String, CaseIterable, Codable, Hashable, Identifiable, Sendable {
    case images = "Images"
    case documents = "Documents"
    case videos = "Videos"
    case audio = "Audio"
    case archives = "Compressed Archives"
    case apps = "Apps"
    case code = "Code & Scripts"
    case folders = "Folders"
    case other = "Other"

    public var id: String { rawValue }

    public var folderName: String { rawValue }

    public var symbolName: String {
        switch self {
        case .images: "photo"
        case .documents: "doc.text"
        case .videos: "film"
        case .audio: "waveform"
        case .archives: "archivebox"
        case .apps: "app.dashed"
        case .code: "curlybraces"
        case .folders: "folder"
        case .other: "tray"
        }
    }
}
