import SwiftUI

struct RailButtonStyle: ButtonStyle {
    var foreground: Color = DashboardTheme.secondary
    var fill: Color = DashboardTheme.glassRaised

    private let shape = RoundedRectangle(cornerRadius: 18)

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(foreground)
            .frame(width: 60, height: 60)
            .background(fill, in: shape)
            .overlay { shape.strokeBorder(DashboardTheme.stroke, lineWidth: 1) }
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(.interaction, shape)
            .contentShape(.hoverEffect, shape)
            .hoverEffect(.highlight)
    }
}
