// Flow: OrbitGeometry -> OrbitPath -> carousel positions + ring drag projection.
import Foundation
import simd

/// Closed curve through authored control points, sampled independently of the clinical card count.
struct OrbitPath {
    let points: [SIMD3<Float>]
    let cardCount: Int

    func point(at position: Double) -> SIMD3<Float> {
        guard !points.isEmpty, position.isFinite, cardCount > 0 else { return .zero }
        let count = points.count
        let parameter = position.truncatingRemainder(dividingBy: Double(cardCount)) * Double(count) / Double(cardCount)
        let wrapped = parameter < 0 ? parameter + Double(count) : parameter
        let index = Int(floor(wrapped)) % count
        let fraction = Float(wrapped - floor(wrapped))
        let previousPoint = points[(index + count - 1) % count]
        let startPoint = points[index]
        let endPoint = points[(index + 1) % count]
        let nextPoint = points[(index + 2) % count]
        let constantTerm = startPoint * 2
        let linearTerm = (endPoint - previousPoint) * fraction
        let quadraticStart: SIMD3<Float> = previousPoint * 2 - startPoint * 5
        let quadraticEnd: SIMD3<Float> = endPoint * 4 - nextPoint
        let quadraticTerm = (quadraticStart + quadraticEnd) * (fraction * fraction)
        let cubicStart: SIMD3<Float> = startPoint * 3 - previousPoint
        let cubicEnd: SIMD3<Float> = nextPoint - endPoint * 3
        let cubicTerm = (cubicStart + cubicEnd) * (fraction * fraction * fraction)
        return (constantTerm + linearTerm + quadraticTerm + cubicTerm) * 0.5
    }

    /// Project a scene-space gesture onto the same curve used by the visible ring.
    func position(nearest location: SIMD3<Float>) -> Double {
        let samples = 180
        var bestDistance = Float.infinity
        var bestPosition = 0.0
        for index in 0..<samples {
            let startPosition = Double(index) * Double(cardCount) / Double(samples)
            let endPosition = Double(index + 1) * Double(cardCount) / Double(samples)
            let start = point(at: startPosition)
            let direction = point(at: endPosition) - start
            let lengthSquared = simd_length_squared(direction)
            guard lengthSquared > 0.000001 else { continue }
            let fraction = max(0, min(1, simd_dot(location - start, direction) / lengthSquared))
            let distance = simd_length_squared(location - (start + fraction * direction))
            if distance < bestDistance {
                bestDistance = distance
                bestPosition = startPosition + Double(fraction) * (endPosition - startPosition)
            }
        }
        return bestPosition
    }
}

/// Unwraps drag movement across the closing seam and ignores small pinch jitter.
struct OrbitRingDrag {
    private var previousPosition: Double?
    private var startPosition = 0.0
    private var movement = 0.0
    private(set) var isDragging = false

    mutating func update(pathPosition: Double, position: Double) -> Double? {
        guard pathPosition.isFinite, position.isFinite else { return nil }
        guard let previousPosition else {
            self.previousPosition = pathPosition
            startPosition = position
            return nil
        }
        let count = Double(ClinicalCard.allCases.count)
        var delta = pathPosition - previousPosition
        delta -= (delta / count).rounded() * count
        movement += delta
        self.previousPosition = pathPosition
        guard isDragging || abs(movement) > 0.07 else { return nil }
        isDragging = true
        return startPosition - movement
    }
}
