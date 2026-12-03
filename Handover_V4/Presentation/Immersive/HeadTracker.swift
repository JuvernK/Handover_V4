import ARKit
import QuartzCore

/// Reads the viewer's head position, which `BillboardComponent` uses to turn the cards but never exposes.
@MainActor
final class HeadTracker {
    private let session = ARKitSession()
    private let worldTracking = WorldTrackingProvider()

    func run() async {
        guard WorldTrackingProvider.isSupported else { return }
        do {
            try await session.run([worldTracking])
        } catch {
            print("⚠️ World tracking unavailable: \(error.localizedDescription)")
        }
    }

    func stop() {
        session.stop()
    }

    var position: SIMD3<Float>? {
        guard worldTracking.state == .running,
              let anchor = worldTracking.queryDeviceAnchor(atTimestamp: CACurrentMediaTime()) else { return nil }
        let translation = anchor.originFromAnchorTransform.columns.3
        return SIMD3(translation.x, translation.y, translation.z)
    }
}
