import SwiftUI

extension VitalStatus {
    var color: Color {
        switch self {
        case .normal: DashboardTheme.normal
        case .warning: DashboardTheme.warning
        case .critical: DashboardTheme.critical
        }
    }
}

extension Trend {
    var symbolName: String {
        switch self {
        case .upward: "arrow.up"
        case .down: "arrow.down"
        case .stable: "arrow.right"
        }
    }

    var neutralTint: Color {
        self == .stable ? DashboardTheme.tertiary : DashboardTheme.secondary
    }

    var spokenDescription: String {
        switch self {
        case .upward: "Rising"
        case .down: "Falling"
        case .stable: "Stable"
        }
    }
}

extension AcuityLevel {
    var displayText: String {
        switch self {
        case .stable: "Stable acuity"
        case .critical: "Critical acuity"
        }
    }

    var iconName: String {
        switch self {
        case .stable: "checkmark.shield.fill"
        case .critical: "exclamationmark.triangle.fill"
        }
    }

    var statusColor: Color {
        switch self {
        case .stable: DashboardTheme.normal
        case .critical: DashboardTheme.critical
        }
    }
}

extension Trajectory {
    var displayText: String {
        switch self {
        case .improving: "Improving"
        case .stable: "Stable"
        case .worsening: "Worsening"
        }
    }

    var iconName: String {
        switch self {
        case .improving: "arrow.down.right.circle.fill"
        case .stable: "equal.circle.fill"
        case .worsening: "arrow.up.right.circle.fill"
        }
    }

    var statusColor: Color {
        switch self {
        case .improving: DashboardTheme.normal
        case .stable: DashboardTheme.secondary
        case .worsening: DashboardTheme.warning
        }
    }
}
