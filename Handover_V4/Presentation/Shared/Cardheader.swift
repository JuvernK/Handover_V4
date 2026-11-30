import SwiftUI

struct CardHeader: View {
    let title: String
    var systemImage: String?
    var badge: SBARGroup?

    @Environment(\.isDashboardSurface) private var isDashboardSurface

    var body: some View {
        HStack(spacing: 8) {
            if let badge, !isDashboardSurface {
                SBARBadgeView(group: badge)
            } else {
                Image(systemName: "line.3.horizontal")
                    .hoverEffect(.lift)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.secondary.opacity(0.5))
                    .accessibilityHidden(true)
            }

            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(DashboardTheme.secondary)
            }

            Text(title)
                .font(.headline)
                .foregroundStyle(DashboardTheme.foreground)

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

#Preview {
    VStack(spacing: 16) {
        CardHeader(title: "Vitals", systemImage: "heart.fill")
        CardHeader(title: "Active infusions", systemImage: "drop.fill")
        CardHeader(title: "Treatment plan")
    }
    .padding()
}
