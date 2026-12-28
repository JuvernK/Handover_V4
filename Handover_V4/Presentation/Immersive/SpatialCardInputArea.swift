import CoreGraphics
import RealityKit

struct SpatialCardInputArea: Equatable {
    let boxes: [BoundingBox]

    init(bounds: BoundingBox, title: CGRect?) {
        guard let title, !title.isEmpty else {
            boxes = [bounds]
            return
        }
        let titleBox = Self.box(for: title, in: bounds)
        let belowTitle = CGRect(x: 0, y: title.maxY, width: 1, height: 1 - title.maxY)
        let isCollapsed = belowTitle.height < 0.001
        boxes = isCollapsed ? [titleBox] : [titleBox, Self.box(for: belowTitle, in: bounds)]
    }

    private static func box(for rect: CGRect, in bounds: BoundingBox) -> BoundingBox {
        let left = bounds.min.x + Float(rect.minX) * bounds.extents.x
        let right = bounds.min.x + Float(rect.maxX) * bounds.extents.x
        let top = bounds.max.y - Float(rect.minY) * bounds.extents.y
        let bottom = bounds.max.y - Float(rect.maxY) * bounds.extents.y
        return BoundingBox(min: [left, bottom, bounds.min.z], max: [right, top, bounds.max.z])
    }
}
