import SwiftUI

struct CardScaffold<Content: View>: View {
    let title: String
    let systemImage: String
    var badge: SBARGroup?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CardHeader(title: title, systemImage: systemImage, badge: badge)
            Divider().padding(.horizontal, 12)
            content
        }
        .dashboardCardSurface(cornerRadius: 16)
    }
}

struct ListCardScaffold<Item: Identifiable, Tile: View, Row: View>: View {
    let title: String
    let systemImage: String
    let badge: SBARGroup
    let items: [Item]
    let empty: EmptyCardState
    var tileMinimumWidth: CGFloat = 240
    @ViewBuilder let tile: (Item) -> Tile
    @ViewBuilder let row: (Item) -> Row

    var body: some View {
        CardScaffold(title: title, systemImage: systemImage, badge: badge) {
            if items.isEmpty {
                empty.padding(16)
            } else {
                CardItemList(items: items, tileMinimumWidth: tileMinimumWidth, tile: tile, row: row)
            }
        }
    }
}

struct CardItemList<Item: Identifiable, Tile: View, Row: View>: View {
    let items: [Item]
    var tileMinimumWidth: CGFloat = 240
    @ViewBuilder let tile: (Item) -> Tile
    @ViewBuilder let row: (Item) -> Row
    @Environment(\.isDashboardSurface) private var isDashboardSurface

    var body: some View {
        if isDashboardSurface {
            DashboardTileGrid(items: items, minimumWidth: tileMinimumWidth, content: tile)
                .padding(16)
        } else {
            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    row(item)
                        .linkableItem(String(describing: item.id))
                    if index < items.count - 1 {
                        Divider().padding(.horizontal, 16)
                    }
                }
            }
            .padding(.vertical, 8)
        }
    }
}

struct EmptyCardState: View {
    let systemImage: String
    let message: String
    var iconColor = DashboardTheme.secondary
    var spacing: CGFloat? = 8

    var body: some View {
        HStack(spacing: spacing) {
            Image(systemName: systemImage)
                .foregroundStyle(iconColor)
            Text(message)
                .font(.system(size: 13))
                .foregroundStyle(DashboardTheme.secondary)
            Spacer()
        }
    }
}

struct CardSectionLabel: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(DashboardTheme.secondary)
            .tracking(0.5)
    }
}

struct StatusPill: View {
    let text: String
    var systemImage: String?
    let color: Color

    var body: some View {
        HStack(spacing: 5) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .semibold))
            }
            Text(text)
                .font(.system(size: 12, weight: .semibold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(color.opacity(0.16))
        .overlay(Capsule().strokeBorder(color.opacity(0.65), lineWidth: 1))
        .clipShape(Capsule())
    }
}
