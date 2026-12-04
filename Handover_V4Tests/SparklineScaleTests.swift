@testable import Handover_V4
import Testing

struct SparklineScaleTests {
    @Test func smallWobbleStaysNearTheMiddleOfTheChart() {
        let bounds = Sparkline.verticalBounds(for: [95.8, 96.2, 96.0])
        #expect(abs(bounds.lowerBound - (96 - 2.4)) < 0.0001)
        #expect(abs(bounds.upperBound - (96 + 2.4)) < 0.0001)
    }

    @Test func clinicallyLargeChangeStillFillsTheChart() {
        let bounds = Sparkline.verticalBounds(for: [88, 97.1, 92])
        #expect(abs(bounds.lowerBound - 88) < 0.0001)
        #expect(abs(bounds.upperBound - 97.1) < 0.0001)
    }

    @Test func emptyHistoryHasAUnitRange() {
        #expect(Sparkline.verticalBounds(for: []) == 0...1)
    }
}
