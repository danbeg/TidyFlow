import AppKit
import SwiftUI

@main
struct TidyFlowApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = OrganizerStore()

    var body: some Scene {
        WindowGroup("TidyFlow") {
            ContentView(store: store)
                .frame(minWidth: 1080, minHeight: 700)
        }
        .commands {
            CommandGroup(after: .newItem) {
                Button("Scan Selected Folder") {
                    store.scanSelectedFolder()
                }
                .keyboardShortcut("r", modifiers: [.command])
                .disabled(store.selectedFolderURL == nil)

                Button("Organize Preview") {
                    store.organizePreview()
                }
                .keyboardShortcut(.return, modifiers: [.command])
                .disabled(store.preview?.proposals.isEmpty ?? true)

                Button("Undo Last Cleanup") {
                    store.undoLastCleanup()
                }
                .keyboardShortcut("z", modifiers: [.command, .shift])
                .disabled(!store.canUndo)
            }
        }

        Settings {
            SettingsView(store: store)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }
}
