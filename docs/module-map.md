# Module map

| To change | Start with |
| --- | --- |
| App entry, windows, or handover state | [App scenes](../Handover_V4/HandoverV4App.swift), [window routing](../Handover_V4/Presentation/Controls/HandoverWindow.swift), [AppModel](../Handover_V4/AppModel.swift) |
| Dashboard or shared clinical cards | [Dashboard](../Handover_V4/Presentation/Dashboard/DashboardView.swift), [its place in the room](../Handover_V4/Presentation/Immersive/RoomDashboardController.swift), [shared cards](../Handover_V4/Presentation/Shared/Cards/) |
| ICU room, card placement, or Spatial links | [Room controller](../Handover_V4/Presentation/Immersive/ImmersiveSceneController.swift), [Spatial cards and links](../Handover_V4/Presentation/Spatial/), [tappable machines](../Handover_V4/Presentation/Immersive/EquipmentInputController.swift), [room assets](../Packages/RealityKitContent/Sources/RealityKitContent/RealityKitContent.rkassets/) |
| Orbit navigation | [Orbit controller](../Handover_V4/Presentation/Orbit/OrbitController.swift) |
| SharePlay sessions or state merging | [Session controller](../Handover_V4/SharePlay/SessionController.swift), [snapshot replica](../Handover_V4/SharePlay/SharedHandoverReplica.swift) |
| Patient data or its schema | [Patient data](../Handover_V4/Data/PatientData.json), [patient model](../Handover_V4/Models/Patient.swift) |
| Validation | [Model and replica tests](../Handover_V4Tests/), [UI tests](../Handover_V4UITests/), [pending headset checks](headset-checks.md) |
