import SwiftUI

enum DashboardTheme {
    static let accent = Color("DashboardAccent")
    static let critical = Color("DashboardCritical")
    static let warning = Color("DashboardWarning")
    static let normal = Color("DashboardNormal")
    static let foreground = Color("DashboardForeground")
    static let secondary = Color("DashboardSecondary")
    static let tertiary = Color("DashboardTertiary")
    static let glass = Color("DashboardGlass")
    static let glassRaised = Color("DashboardGlassRaised")
    static let stroke = Color("DashboardStroke")
    static let hairline = Color("DashboardHairline")
    static let panelBase = Color("DashboardPanelBase")
    static let poolStart = Color("DashboardPoolStart")
    static let poolEnd = Color("DashboardPoolEnd")
    static let accentSoft = accent.opacity(0.18)
}

extension EnvironmentValues {
    @Entry var isDashboardSurface = false
}

extension View {
    func dashboardPanel(cornerRadius: CGFloat) -> some View {
        modifier(DashboardPanelWash(cornerRadius: cornerRadius))
    }

    func dashboardCardSurface(cornerRadius: CGFloat) -> some View {
        modifier(DashboardCardSurface(cornerRadius: cornerRadius))
    }
}

private struct DashboardPanelWash: ViewModifier {
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(DashboardTheme.panelBase)
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius)
                            .fill(LinearGradient(
                                colors: [DashboardTheme.poolStart,
                                         DashboardTheme.poolEnd],
                                startPoint: .topLeading, endPoint: .bottomTrailing
                            ))
                    }
            }
            .glassBackgroundEffect(in: .rect(cornerRadius: cornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(DashboardTheme.stroke, lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }
}

private struct DashboardCardSurface: ViewModifier {
    @Environment(\.isDashboardSurface) private var isDashboardSurface
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        if isDashboardSurface {
            content
                .background(DashboardTheme.glass, in: .rect(cornerRadius: cornerRadius))
                .overlay {
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .strokeBorder(DashboardTheme.hairline, lineWidth: 1)
                        .allowsHitTesting(false)
                }
        } else {
            content.modifier(DashboardPanelWash(cornerRadius: cornerRadius))
        }
    }
}
