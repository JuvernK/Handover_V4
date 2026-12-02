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

    nonisolated static let coordinateSpace = "card-link-root"

    private(set) var items: [String: Item] = [:]
    private(set) var rootSizes: [String: CGSize] = [:]

    func record(_ id: String, card: String, rect: CGRect) {
        items[id] = Item(card: card, rect: rect)
    }

    func recordRoot(_ card: String, size: CGSize) {
        rootSizes[card] = size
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

private struct LinkableItem: ViewModifier {
    let id: String
    @Environment(AppModel.self) private var appModel
    @Environment(\.linkableCard) private var card

    func body(content: Content) -> some View {
        if let card {
            let isSource = appModel.linkSource == id
            content
                .contentShape(.rect)
                .onGeometryChange(for: CGRect.self) {
                    $0.frame(in: .named(CardLinkAnchors.coordinateSpace))
                } action: { rect in
                    card.anchors.record(id, card: card.name, rect: rect)
                }
                .overlay {
                    if isSource {
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(DashboardTheme.accent, lineWidth: 2)
                            .padding(-2)
                    }
                }
                .hoverEffect(.highlight, isEnabled: appModel.isLinkingItems)
                .gesture(TapGesture().onEnded { appModel.selectLinkItem(id) }, isEnabled: appModel.isLinkingItems)
                .accessibilityIdentifier("link-item-\(id)")
                .accessibilityAddTraits(isSource ? .isSelected : [])
                .accessibilityActions {
                    if appModel.isLinkingItems {
                        Button("Link") { appModel.selectLinkItem(id) }
                    }
                }
        } else {
            content
        }
    }
}
