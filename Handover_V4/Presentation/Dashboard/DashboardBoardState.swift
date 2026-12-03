import Foundation
import CoreGraphics

struct DashboardBoardState: Codable, Equatable, Sendable {
    private(set) var order = ISBARSectionID.detailSections

    @discardableResult
    mutating func moveSection(_ source: ISBARSectionID, toPositionOf destination: ISBARSectionID) -> Bool {
        guard source != destination, let fromIndex = order.firstIndex(of: source),
              let destinationIndex = order.firstIndex(of: destination) else { return false }
        order.remove(at: fromIndex)
        order.insert(source, at: min(destinationIndex, order.count))
        return true
    }

    func canMoveSection(_ section: ISBARSectionID, by offset: Int) -> Bool {
        guard offset != 0, let index = order.firstIndex(of: section) else { return false }
        return order.indices.contains(index + offset)
    }

    @discardableResult
    mutating func moveSection(_ section: ISBARSectionID, by offset: Int) -> Bool {
        guard canMoveSection(section, by: offset), let index = order.firstIndex(of: section) else { return false }
        return moveSection(section, toPositionOf: order[index + offset])
    }
}

enum DashboardBoardGeometry {
    struct Item {
        let section: ISBARSectionID
        let narrowHeight: CGFloat
        let wideHeight: CGFloat
        let isExpanded: Bool

        func span(columns: Int) -> Int {
            columns > 1 && isExpanded && narrowHeight > 560 && wideHeight < narrowHeight * 0.85 ? 2 : 1
        }
    }

    /// SwiftUI can probe with infinity or an unspecified width; neither is a placement coordinate.
    static func resolvedWidth(_ proposedWidth: CGFloat?, columns: Int, gap: CGFloat) -> CGFloat {
        let count = max(1, columns)
        let spacing = gap.isFinite ? max(0, gap) : 0
        let totalGap = spacing * CGFloat(count - 1)
        if let proposedWidth, proposedWidth.isFinite, proposedWidth > 0 {
            return max(proposedWidth, totalGap + CGFloat(count))
        }
        return 280 * CGFloat(count) + totalGap
    }

    static func frames(items: [Item], width: CGFloat, columns: Int, gap: CGFloat,
                       state: DashboardBoardState) -> [ISBARSectionID: CGRect] {
        guard columns > 0, gap.isFinite, gap >= 0 else { return [:] }
        let width = resolvedWidth(width, columns: columns, gap: gap)
        let columnWidth = (width - gap * CGFloat(columns - 1)) / CGFloat(columns)
        let ordered = state.order.compactMap { section in items.first { $0.section == section } }
        var result: [ISBARSectionID: CGRect] = [:]

        func place(_ span: Int, height: CGFloat) -> CGRect? {
            let size = CGSize(width: columnWidth * CGFloat(span) + gap * CGFloat(span - 1), height: height)
            guard size.height.isFinite, size.height >= 0 else { return nil }
            let candidates = Array(0...(columns - span)).map { column -> CGRect in
                var frame = CGRect(origin: CGPoint(x: CGFloat(column) * (columnWidth + gap), y: 0), size: size)
                while let obstacle = result.values.filter({
                    frame.minX < $0.maxX + gap && frame.maxX + gap > $0.minX &&
                    frame.minY < $0.maxY + gap && frame.maxY + gap > $0.minY
                }).min(by: { $0.maxY < $1.maxY }) {
                    frame.origin.y = obstacle.maxY + gap
                }
                return frame
            }
            return candidates.min { $0.minY == $1.minY ? $0.minX < $1.minX : $0.minY < $1.minY }
        }

        for (index, item) in ordered.enumerated() {
            let span = item.span(columns: columns)
            guard var frame = place(span, height: span == 2 ? item.wideHeight : item.narrowHeight) else {
                return [:]
            }
            let next = ordered.indices.contains(index + 1) ? ordered[index + 1] : nil
            if span == 1, columns == 2, next?.span(columns: columns) == 2,
               result.values.allSatisfy({ $0.maxY + gap <= frame.minY }) {
                frame = CGRect(x: 0, y: frame.minY, width: width, height: item.wideHeight)
            }
            result[item.section] = frame
        }
        return result
    }
}
