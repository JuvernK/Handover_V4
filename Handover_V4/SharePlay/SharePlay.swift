import Foundation
import GroupActivities
import CoreTransferable

struct SharePlayTogether: GroupActivity, Transferable {
    var metadata: GroupActivityMetadata = {
        var metadata = GroupActivityMetadata()
        metadata.type = .generic
        metadata.title = "ICU Handover"
        metadata.subtitle = "Present the patient handover together."
        metadata.sceneAssociationBehavior = .none
        return metadata
    }()
}
