import SwiftUI
internal import UniformTypeIdentifiers

/// Board-scoped identity keeps dashboard ordering independent of the Spatial SectionID.
nonisolated struct DashboardSectionDrag: Codable, Transferable {
    let boardID: UUID
    let section: String

    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .dashboardSection)
    }
}

private extension UTType {
    nonisolated static let dashboardSection = UTType(exportedAs: "com.handover.dashboard-section", conformingTo: .data)
}
