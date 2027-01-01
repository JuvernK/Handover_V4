#if DEBUG
import Foundation

@MainActor
final class RoomReadySignal {
    private var hasPosted = false

    func roomAttached() {
        guard !hasPosted else { return }
        hasPosted = true
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                             CFNotificationName("com.monash.Handover-V4.roomReady" as CFString),
                                             nil, nil, true)
    }
}
#endif
