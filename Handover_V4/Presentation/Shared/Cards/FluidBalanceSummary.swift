import SwiftUI

struct FluidBalanceSummary: View {
    let balance: FluidBalance

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                CardSectionLabel(text: "Fluid balance")
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                Text(balance.period.label)
                    .font(.system(size: 12))
                    .foregroundStyle(DashboardTheme.secondary)
            }

            HStack(alignment: .top, spacing: 12) {
                total("In", balance.intakeMl.millilitreText, color: DashboardTheme.accent)
                total("Out", balance.outputMl.millilitreText, color: DashboardTheme.foreground)
                total("Net", balance.netDisplay, color: DashboardTheme.accent)
            }

            VStack(spacing: 6) {
                bar("In", fraction: balance.fraction(of: balance.intakeMl), color: DashboardTheme.accent)
                bar("Out", fraction: balance.fraction(of: balance.outputMl), color: DashboardTheme.secondary)
            }

            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 16) { breakdown }
                VStack(alignment: .leading, spacing: 10) { breakdown }
            }

            if let urineRate = balance.urineRateDisplay {
                Label(urineRate, systemImage: "drop.fill")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(DashboardTheme.secondary)
            }
        }
    }

    @ViewBuilder
    private var breakdown: some View {
        entries("Intake", balance.intake)
        entries("Output", balance.outputs)
    }

    private func total(_ title: String, _ value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(DashboardTheme.secondary)
            Text(value)
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func bar(_ title: String, fraction: Double, color: Color) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(DashboardTheme.secondary)
                .frame(width: 28, alignment: .leading)
            meter(fraction: fraction, color: color)
        }
        .accessibilityHidden(true)
    }

    private func meter(fraction: Double, color: Color) -> some View {
        Capsule()
            .fill(.secondary.opacity(0.15))
            .frame(height: 6)
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    Capsule()
                        .fill(color)
                        .frame(width: proxy.size.width * fraction)
                }
            }
            .clipShape(Capsule())
    }

    private func entries(_ title: String, _ items: [FluidBalance.Entry]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(DashboardTheme.secondary)
                .accessibilityHidden(true)
            ForEach(items, id: \.self) { entry in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(entry.label)
                        .font(.system(size: 12))
                        .foregroundStyle(DashboardTheme.foreground)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 4)
                    Text(entry.millilitres.millilitreText)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(DashboardTheme.secondary)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(title): \(entry.label), \(entry.millilitres.millilitreText)")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension FluidBalance {
    var netDisplay: String {
        "\(netMl.formatted(.number.sign(strategy: .always(includingZero: false)))) mL"
    }

    var urineRateDisplay: String? {
        urineRateMlPerKgHr.map { "Urine \($0.formatted(.number.precision(.fractionLength(0...2)))) mL/kg/h" }
    }

    func fraction(of millilitres: Int) -> Double {
        let largest = max(intakeMl, outputMl)
        return largest > 0 ? Double(millilitres) / Double(largest) : 0
    }
}

private extension Int {
    var millilitreText: String { "\(formatted()) mL" }
}

#Preview("Fluid balance, BED-01") {
    if let balance = Patient.preview("BED-01").fluidBalance {
        FluidBalanceSummary(balance: balance)
            .frame(width: 560)
            .padding()
    }
}
