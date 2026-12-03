import RealityKit
import UIKit

/// Draws each card link as a dashed line with an arrowhead at its target, in room coordinates.
@MainActor
final class CardLinkRenderer {
    struct Endpoints: Equatable {
        let start: SIMD3<Float>
        let end: SIMD3<Float>
    }

    let root = Entity()
    private var lines: [CardLink: Entity] = [:]
    private var drawn: [CardLink: Endpoints] = [:]
    private let dashMesh = MeshResource.generateCylinder(height: 1, radius: 0.0025)
    private let arrowMesh = MeshResource.generateCone(height: 0.03, radius: 0.012)
    private let material: UnlitMaterial = {
        var material = UnlitMaterial(color: .systemTeal)
        material.blending = .transparent(opacity: 0.8)
        return material
    }()
    private let dashLength: Float = 0.03
    private let gapLength: Float = 0.02
    private let arrowLength: Float = 0.03
    /// Endpoints that move less than this keep their current dashes.
    private let tolerance: Float = 0.001

    func show(_ endpoints: [CardLink: Endpoints]) {
        for link in lines.keys where endpoints[link] == nil {
            lines.removeValue(forKey: link)?.removeFromParent()
            drawn[link] = nil
        }
        for (link, points) in endpoints {
            if let previous = drawn[link],
               simd_distance(previous.start, points.start) < tolerance,
               simd_distance(previous.end, points.end) < tolerance { continue }
            let line = lines[link] ?? {
                let entity = Entity()
                root.addChild(entity)
                lines[link] = entity
                return entity
            }()
            layout(line, from: points.start, to: points.end)
            drawn[link] = points
        }
    }

    func clear() {
        root.children.removeAll()
        lines.removeAll()
        drawn.removeAll()
    }

    private func layout(_ line: Entity, from start: SIMD3<Float>, to end: SIMD3<Float>) {
        let length = simd_distance(start, end)
        guard length > 0.0001 else {
            line.children.removeAll()
            return
        }
        let direction = (end - start) / length
        let headLength = min(arrowLength, length / 3)
        let dashed = length - headLength
        let dashCount = Int((dashed / (dashLength + gapLength)).rounded(.up))
        let pieces = dashCount + 1
        while line.children.count < pieces {
            line.addChild(ModelEntity(mesh: dashMesh, materials: [material]))
        }
        while line.children.count > pieces {
            line.children[line.children.count - 1].removeFromParent()
        }
        let along = simd_quatf(from: [0, 1, 0], to: direction)
        for index in 0..<dashCount {
            guard let dash = line.children[index] as? ModelEntity else { continue }
            let dashStart = Float(index) * (dashLength + gapLength)
            let dashEnd = min(dashStart + dashLength, dashed)
            dash.model?.mesh = dashMesh
            dash.position = start + direction * (dashStart + dashEnd) / 2
            dash.orientation = along
            dash.scale = [1, max(dashEnd - dashStart, 0.001), 1]
        }
        if let arrow = line.children[dashCount] as? ModelEntity {
            arrow.model?.mesh = arrowMesh
            arrow.position = end - direction * (headLength / 2)
            arrow.orientation = along
            arrow.scale = SIMD3(repeating: headLength / arrowLength)
        }
    }
}
