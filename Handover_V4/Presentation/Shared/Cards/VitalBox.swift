import SwiftUI

struct VitalBox: View {
    let vital: VitalSign

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(vital.label)
                    .font(.caption)
                    .foregroundStyle(DashboardTheme.secondary)
                Spacer()
                trendArrow
            }

            HStack(alignment: .lastTextBaseline, spacing: 3) {
                Text(vital.value)
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .foregroundStyle(vital.status.color)
                Text(vital.unit)
                    .font(.caption2)
                    .foregroundStyle(DashboardTheme.secondary)
            }

            Sparkline(data: vital.history, lineColor: vital.status.color)
                .frame(height: 36)
                .padding(.vertical, 2)

            HStack(spacing: 4) {
                Text(vital.rangeDisplay)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(DashboardTheme.secondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(statusBackground)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(statusBorderColor, lineWidth: 0.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var trendArrow: some View {
        Image(systemName: vital.trend.symbolName)
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(vital.trend.neutralTint)
    }

    private var statusBackground: Color {
        switch vital.status {
        case .normal:   return DashboardTheme.normal.opacity(0.08)
        case .warning:  return DashboardTheme.warning.opacity(0.10)
        case .critical: return DashboardTheme.critical.opacity(0.12)
        }
    }

    private var statusBorderColor: Color {
        switch vital.status {
        case .normal:   return DashboardTheme.normal.opacity(0.25)
        case .warning:  return DashboardTheme.warning.opacity(0.35)
        case .critical: return DashboardTheme.critical.opacity(0.40)
        }
    }
}

struct Sparkline: View {
    let data: [Double]
    let lineColor: Color

    var body: some View {
        GeometryReader { proxy in
            sparklinePath(in: proxy.size)
                .stroke(lineColor, style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
        }
    }

    private func sparklinePath(in size: CGSize) -> Path {
        Path { path in
            guard data.count > 1 else { return }

            let bounds = Sparkline.verticalBounds(for: data)
            let minVal = bounds.lowerBound
            let range = max(bounds.upperBound - bounds.lowerBound, 0.0001)

            let xStep = size.width / CGFloat(data.count - 1)
            let usableHeight = size.height - 2

            for (index, value) in data.enumerated() {
                let horizontalPosition = CGFloat(index) * xStep
                let normalized = (value - minVal) / range
                let verticalPosition = usableHeight - CGFloat(normalized) * usableHeight + 1

                if index == 0 {
                    path.move(to: CGPoint(x: horizontalPosition, y: verticalPosition))
                } else {
                    path.addLine(to: CGPoint(x: horizontalPosition, y: verticalPosition))
                }
            }
        }
    }
}

extension Sparkline {
    static let minimumSpanFraction = 0.05

    static func verticalBounds(for data: [Double]) -> ClosedRange<Double> {
        guard let low = data.min(), let high = data.max() else { return 0...1 }
        let middle = (low + high) / 2
        let minimumSpan = abs(middle) * minimumSpanFraction
        let halfSpan = max(high - low, minimumSpan) / 2
        return (middle - halfSpan)...(middle + halfSpan)
    }
}

#if DEBUG
private func previewVital(_ status: VitalStatus) -> VitalSign {
    let vital = Patient.preview("BED-01").vitals[0]
    return VitalSign(id: vital.id, label: vital.label, value: vital.value, unit: vital.unit, status: status,
                     timestamp: vital.timestamp, history: vital.history, trend: vital.trend)
}
#endif

#Preview("Single VitalBox") {
    VitalBox(vital: previewVital(.normal))
        .frame(width: 160)
        .padding()
}

#Preview("All statuses") {
    HStack(spacing: 12) {
        ForEach([VitalStatus.normal, .warning, .critical], id: \.self) { status in
            VitalBox(vital: previewVital(status))
        }
    }
    .frame(width: 540)
    .padding()
}
