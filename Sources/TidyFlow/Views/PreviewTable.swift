import SwiftUI
import TidyFlowCore

struct PreviewTable: View {
    let preview: SortPreview?

    var body: some View {
        Group {
            if let preview, !preview.proposals.isEmpty {
                Table(preview.proposals) {
                    TableColumn("File") { proposal in
                        Label(proposal.fileName, systemImage: proposal.category.symbolName)
                    }
                    TableColumn("Category") { proposal in
                        Text(proposal.category.folderName)
                    }
                    TableColumn("Destination") { proposal in
                        Text(proposal.destinationFolderURL.path)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                }
            } else {
                ContentUnavailableView(
                    "No preview yet",
                    systemImage: "folder.badge.questionmark",
                    description: Text("Choose a folder to see exactly where each file would go.")
                )
            }
        }
        .frame(minHeight: 320)
    }
}
