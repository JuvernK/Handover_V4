// Flow: Patient records -> LabsCard -> DashboardTheme + SwiftUI presentation.
//
//  LabsCard.swift
//  Handover_V4
//
//  Created by Juvern Khor on 30/4/2026.
//
//  Dashboard card showing ONLY abnormal lab results (status != .normal).
//
//  Rationale: a patient may have 30+ lab values. Showing all of them is noise.
//  Nurses scan for what's wrong and trending the wrong way — this card surfaces
//  exactly that.
//
//  If all labs are normal, shows "All within normal limits".
//

import SwiftUI

struct LabsCard: View {
    let patient: Patient
    @Environment(\.isDashboardSurface) private var isDashboardSurface

    /// Only labs with status .warning or .critical.
    private var abnormalLabs: [LabResult] {
        patient.labs.filter { $0.status != .normal }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CardHeader(title: "Abnormal Labs", systemImage: "testtube.2", badge: .assessment)

            Divider().padding(.horizontal, 12)

            if abnormalLabs.isEmpty {
                AllNormalState()
                    .padding(16)
            } else if isDashboardSurface {
                DashboardTileGrid(items: abnormalLabs, minimumWidth: 220) { lab in
                    LabTile(lab: lab)
                }
                .padding(16)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(abnormalLabs.enumerated()), id: \.element.id) { index, lab in
                        LabRow(lab: lab)

                        if index < abnormalLabs.count - 1 {
                            Divider().padding(.horizontal, 16)
                        }
                    }
                }
                .padding(.vertical, 8)
            }
        }
        .dashboardCardSurface(cornerRadius: 16)
    }
}

/// Keeps the measurement prominent, with an explicit severity label alongside color.
private struct LabTile: View {
    let lab: LabResult

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Text(lab.name.uppercased())
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .tracking(1)
                    .foregroundStyle(DashboardTheme.secondary)
                Spacer(minLength: 8)
                if let trend = lab.trend {
                    Image(systemName: trend == .upward ? "arrow.up" : trend == .down ? "arrow.down" : "arrow.right")
                        .foregroundStyle(statusColor)
                        .accessibilityLabel(trend == .upward ? "Rising" : trend == .down ? "Falling" : "Stable")
                }
            }
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .lastTextBaseline, spacing: 6) { value; unit }
                VStack(alignment: .leading, spacing: 4) { value; unit }
            }
            Text(lab.status.rawValue.uppercased())
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .tracking(1)
                .foregroundStyle(DashboardTheme.secondary)
        }
        .frame(minHeight: 108, alignment: .topLeading)
    }

    private var value: some View {
        Text(lab.value)
            .font(.system(size: 32, weight: .semibold, design: .rounded))
            .foregroundStyle(statusColor)
    }

    private var unit: some View {
        Text(lab.unit)
            .font(.system(size: 12, design: .monospaced))
            .foregroundStyle(DashboardTheme.secondary)
    }

    private var statusColor: Color {
        switch lab.status {
        case .normal: DashboardTheme.normal
        case .warning: DashboardTheme.warning
        case .critical: DashboardTheme.critical
        }
    }
}

// MARK: - Single lab row

private struct LabRow: View {
    let lab: LabResult

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            // Status indicator dot
            Circle()
                .fill(statusColor)
                .frame(width: 8, height: 8)

            // Lab name
            Text(lab.name)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(DashboardTheme.foreground)

            Spacer(minLength: 8)

            // Value + unit
            HStack(alignment: .lastTextBaseline, spacing: 2) {
                Text(lab.value)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(statusColor)
                Text(lab.unit)
                    .font(.system(size: 11))
                    .foregroundStyle(DashboardTheme.secondary)
            }

            // Trend arrow (if present)
            trendArrow
                .frame(width: 14)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private var statusColor: Color {
        switch lab.status {
        case .normal:   return DashboardTheme.normal
        case .warning:  return DashboardTheme.warning
        case .critical: return DashboardTheme.critical
        }
    }

    @ViewBuilder
    private var trendArrow: some View {
        if let trend = lab.trend {
            switch trend {
            case .upward:
                Image(systemName: "arrow.up")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(DashboardTheme.secondary)
            case .down:
                Image(systemName: "arrow.down")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(DashboardTheme.secondary)
            case .stable:
                Image(systemName: "arrow.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(DashboardTheme.tertiary)
            }
        } else {
            Color.clear
        }
    }
}

// MARK: - All-normal state

private struct AllNormalState: View {
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(DashboardTheme.normal)
            Text("All labs within normal limits")
                .font(.system(size: 13))
                .foregroundStyle(DashboardTheme.secondary)
            Spacer()
        }
    }
}

// MARK: - Previews

#if DEBUG
extension Patient {
    static var mockLabsAhmad: Patient {
        let patient = mockHeaderAhmad
        return Patient(
            id: patient.id, bedNumber: patient.bedNumber, mrn: patient.mrn, name: patient.name,
            age: patient.age, gender: patient.gender, acuity: patient.acuity,
            codeStatus: patient.codeStatus, allergies: patient.allergies,
            diagnosis: patient.diagnosis, avatarImageName: patient.avatarImageName,
            icuAdmissionDate: patient.icuAdmissionDate,
            vitals: [], infusions: [], lines: [],
            labs: [
                LabResult(id: "lb1", name: "Hb", value: "9.8", unit: "g/dL", status: .warning, trend: .down),
                LabResult(id: "lb2", name: "K+", value: "3.5", unit: "mmol/L", status: .warning, trend: .stable),
                LabResult(id: "lb3", name: "Creatinine", value: "112", unit: "µmol/L",
                          status: .warning, trend: .upward),
                // Normal results are filtered out.
                LabResult(id: "lb4", name: "Lactate", value: "1.4", unit: "mmol/L", status: .normal, trend: .stable),
                LabResult(id: "lb5", name: "INR", value: "1.6", unit: "", status: .warning, trend: .stable)
            ],
            systems: [], plan: [],
            family: patient.family, escalation: patient.escalation
        )
    }

    static var mockLabsSiti: Patient {
        let patient = mockHeaderSiti
        return Patient(
            id: patient.id, bedNumber: patient.bedNumber, mrn: patient.mrn, name: patient.name,
            age: patient.age, gender: patient.gender, acuity: patient.acuity,
            codeStatus: patient.codeStatus, allergies: patient.allergies,
            diagnosis: patient.diagnosis, avatarImageName: patient.avatarImageName,
            icuAdmissionDate: patient.icuAdmissionDate,
            vitals: [], infusions: [], lines: [],
            labs: [
                LabResult(id: "lb1", name: "WBC", value: "22.1", unit: "x10⁹/L", status: .critical, trend: .upward),
                LabResult(id: "lb2", name: "CRP", value: "310", unit: "mg/L", status: .critical, trend: .upward),
                LabResult(id: "lb3", name: "Lactate", value: "3.8", unit: "mmol/L", status: .critical, trend: .upward),
                LabResult(id: "lb4", name: "Procalcitonin", value: "45", unit: "ng/mL",
                          status: .critical, trend: .upward),
                LabResult(id: "lb5", name: "Creatinine", value: "198", unit: "µmol/L",
                          status: .critical, trend: .upward),
                LabResult(id: "lb6", name: "Platelets", value: "88", unit: "x10⁹/L", status: .warning, trend: .down)
            ],
            systems: [], plan: [],
            family: patient.family, escalation: patient.escalation
        )
    }

    static var mockLabsAllNormal: Patient {
        let patient = mockHeaderAhmad
        return Patient(
            id: patient.id, bedNumber: patient.bedNumber, mrn: patient.mrn, name: patient.name,
            age: patient.age, gender: patient.gender, acuity: patient.acuity,
            codeStatus: patient.codeStatus, allergies: patient.allergies,
            diagnosis: patient.diagnosis, avatarImageName: patient.avatarImageName,
            icuAdmissionDate: patient.icuAdmissionDate,
            vitals: [], infusions: [], lines: [],
            labs: [
                LabResult(id: "lb1", name: "Hb", value: "13.5", unit: "g/dL", status: .normal, trend: .stable),
                LabResult(id: "lb2", name: "K+", value: "4.2", unit: "mmol/L", status: .normal, trend: .stable)
            ],
            systems: [], plan: [],
            family: patient.family, escalation: patient.escalation
        )
    }
}
#endif

#Preview("Mixed — Ahmad") {
    LabsCard(patient: .mockLabsAhmad)
        .frame(width: 360)
        .padding()
}

#Preview("Critical — Siti") {
    LabsCard(patient: .mockLabsSiti)
        .frame(width: 360)
        .padding()
}

#Preview("All normal") {
    LabsCard(patient: .mockLabsAllNormal)
        .frame(width: 360)
        .padding()
}
