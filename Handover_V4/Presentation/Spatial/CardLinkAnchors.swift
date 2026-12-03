import SwiftUI

/// Where each linkable item sits inside its room card attachment, in SwiftUI points from the attachment's
/// top-left corner. The scene controller turns these into room positions for the link lines.
/// Items keep their last rect while their card is collapsed; the controller then uses the card title instead.
@MainActor
final class CardLinkAnchors {
    struct Item {
        let card: String
        let rect: CGRect
    }

    enum Hit: Equatable {
        case title
        case item(String)
    }

    nonisolated static let coordinateSpace = "card-link-root"

    private(set) var items: [String: Item] = [:]
    private(set) var rootSizes: [String: CGSize] = [:]
    private var titles: [String: CGRect] = [:]

    func record(_ id: String, card: String, rect: CGRect) {
        items[id] = Item(card: card, rect: rect)
    }

    func recordRoot(_ card: String, size: CGSize) {
        rootSizes[card] = size
    }

    func recordTitle(_ card: String, rect: CGRect) {
        titles[card] = rect
    }

    func hit(at point: CGPoint, on card: String, isExpanded: Bool) -> Hit? {
        if titles[card]?.contains(point) == true { return .title }
        guard isExpanded, let item = item(at: point, on: card) else { return nil }
        return .item(item)
    }

    /// The item on `card` under `point`, or the nearest one within `slack` points of it.
    func item(at point: CGPoint, on card: String, slack: CGFloat = 8) -> String? {
        items.filter { $0.value.card == card && $0.value.rect.insetBy(dx: -slack, dy: -slack).contains(point) }
            .min { distance($0.value.rect, point) < distance($1.value.rect, point) }?.key
    }

    private func distance(_ rect: CGRect, _ point: CGPoint) -> CGFloat {
        let horizontal = max(rect.minX - point.x, 0, point.x - rect.maxX)
        let vertical = max(rect.minY - point.y, 0, point.y - rect.maxY)
        return horizontal * horizontal + vertical * vertical
    }
}

private struct LinkableCard {
    let name: String
    let anchors: CardLinkAnchors
}

extension EnvironmentValues {
    @Entry var cardLinkAnchors: CardLinkAnchors?
    @Entry fileprivate var linkableCard: LinkableCard?
}

extension View {
    /// Marks a Spatial room card attachment as the space its items are measured in.
    /// Without it, `linkableItem` does nothing, so shared card views stay unchanged on the Dashboard.
    func linkableCardRoot(_ card: String) -> some View {
        modifier(LinkableCardRoot(card: card))
    }

    func linkableCardTitle() -> some View {
        modifier(LinkableCardTitle())
    }

    /// An item that can be the source or target of a card link while link mode is on.
    func linkableItem(_ id: String) -> some View {
        modifier(LinkableItem(id: id))
    }
}

private struct LinkableCardRoot: ViewModifier {
    let card: String
    @Environment(\.cardLinkAnchors) private var anchors

    func body(content: Content) -> some View {
        if let anchors {
            content
                .coordinateSpace(.named(CardLinkAnchors.coordinateSpace))
                .onGeometryChange(for: CGSize.self) { $0.size } action: { anchors.recordRoot(card, size: $0) }
                .environment(\.linkableCard, LinkableCard(name: card, anchors: anchors))
        } else {
            content
        }
    }
}

private struct LinkableCardTitle: ViewModifier {
    @Environment(\.linkableCard) private var card

    func body(content: Content) -> some View {
        if let card {
            content.onGeometryChange(for: CGRect.self) {
                $0.frame(in: .named(CardLinkAnchors.coordinateSpace))
            } action: { rect in
                card.anchors.recordTitle(card.name, rect: rect)
            }
        } else {
            content
        }
    }
}

private struct LinkableItem: ViewModifier {
    let id: String
    @Environment(AppModel.self) private var appModel
    @Environment(\.linkableCard) private var card

    func body(content: Content) -> some View {
        if let card {
            let isSource = appModel.isLinkSource(id)
            let isRemoteOnly = appModel.isRemoteLinkSource(id) && appModel.linkSource != id
            let canSelect = appModel.canSelectLinkItem(id)
            content
                .frame(maxWidth: appModel.isLinkingItems ? .infinity : nil,
                       minHeight: appModel.isLinkingItems ? 36 : nil, alignment: .leading)
                .onGeometryChange(for: CGRect.self) {
                    $0.frame(in: .named(CardLinkAnchors.coordinateSpace))
                } action: { rect in
                    card.anchors.record(id, card: card.name, rect: rect)
                }
                .overlay {
                    if isSource {
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(DashboardTheme.accent,
                                          style: StrokeStyle(lineWidth: 2, dash: isRemoteOnly ? [6, 4] : []))
                            .padding(-2)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
                .contentShape(.hoverEffect, RoundedRectangle(cornerRadius: 8))
                .hoverEffect(.highlight, isEnabled: canSelect)
                .accessibilityIdentifier("link-item-\(id)")
                .accessibilityAddTraits(isSource ? .isSelected : [])
                .accessibilityActions {
                    if canSelect {
                        Button("Link") { appModel.selectLinkItem(id) }
                    }
                }
        } else {
            content
        }
    }
}
