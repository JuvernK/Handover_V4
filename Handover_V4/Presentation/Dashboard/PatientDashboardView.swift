import SwiftUI

struct PatientDashboardView: View {
    @Environment(AppModel.self) private var appModel
    let patient: Patient
    @State private var navigationRequest: ISBARSectionID?
    @State private var systemsContentHeight: CGFloat = 0
    @State private var boardID = UUID()

    private let systemsOverlap: CGFloat = 26

    private var presentation: DashboardPresentationState {
        get { appModel.dashboard }
        nonmutating set { appModel.dashboard = newValue }
    }
    private var board: DashboardBoardState {
        get { appModel.dashboardOrder }
        nonmutating set { appModel.dashboardOrder = newValue }
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollViewReader { proxy in
                let boardWidth = geometry.size.width - 84 - 8 - 400 - 28
                let isWide = geometry.size.height >= 650 && boardWidth >= 280
                Group {
                    if isWide {
                        HStack(alignment: .top, spacing: 8) {
                            navigation(isHorizontal: false)
                                .frame(width: 84)
                                .frame(maxHeight: .infinity, alignment: .center)

                            HStack(alignment: .top, spacing: -systemsOverlap) {
                                VStack(spacing: 0) {
                                    patientHeader
                                        .padding(.trailing, systemsOverlap)
                                    Divider().padding(.horizontal, 20)
                                    ScrollView {
                                        sectionBoard(availableWidth: boardWidth)
                                            .padding(12)
                                            .padding(.trailing, systemsOverlap)
                                    }
                                    .scrollBounceBehavior(.basedOnSize)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                }
                                .dashboardPanel(cornerRadius: 28)

                                systemsPanel(availableHeight: geometry.size.height)
                            }
                        }
                        .padding(14)
                    } else {
                        ScrollView {
                            VStack(spacing: 16) {
                                PatientHeaderView(patient: patient)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .dashboardPanel(cornerRadius: 28)
                                    .id(ISBARSectionID.introduction)
                                ScrollView(.horizontal) {
                                    navigation(isHorizontal: true)
                                }
                                ForEach(board.order) { section in
                                    sectionView(section)
                                    if section == .assessment {
                                        systems.padding(16).dashboardPanel(cornerRadius: 28)
                                    }
                                }
                            }
                            .padding(18)
                        }
                        .padding(14)
                    }
                }
                .task(id: navigationRequest) {
                    guard let destination = navigationRequest else { return }
                    await Task.yield()
                    guard !Task.isCancelled else { return }
                    withAnimation(.snappy(duration: 0.25)) {
                        proxy.scrollTo(isWide && destination == .introduction ? ISBARSectionID.situation : destination,
                                       anchor: .top)
                    }
                    navigationRequest = nil
                }
            }
        }
        .onChange(of: presentation.focusedSection) { _, section in
            if let section { navigationRequest = section }
        }
        .environment(\.isDashboardSurface, true)
        .foregroundStyle(DashboardTheme.foreground)
        .tint(DashboardTheme.accent)
    }

    private func systemsPanel(availableHeight: CGFloat) -> some View {
        let maximumHeight = min(720, availableHeight - 120)
        return ScrollView {
            systems
                .padding(16)
                .onGeometryChange(for: CGFloat.self) { geometry in
                    geometry.size.height
                } action: { height in
                    systemsContentHeight = height
                }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(width: 400,
               height: systemsContentHeight > 0 ? min(systemsContentHeight, maximumHeight) : maximumHeight)
        .dashboardPanel(cornerRadius: 28)
        .padding(.top, 46)
        .offset(z: 12)
        .zIndex(1)
    }

    private func navigation(isHorizontal: Bool) -> some View {
        ISBARNavColumn(presentation: Bindable(appModel).dashboard, isHorizontal: isHorizontal) { destination in
            navigationRequest = destination
        }
    }

    private var patientHeader: some View {
        PatientHeaderView(patient: patient)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var systems: some View {
        SystemsAssessmentCard(patient: patient, isHandoverSidebar: true)
    }

    private func sectionBoard(availableWidth: CGFloat) -> some View {
        let columns = availableWidth > 1400 ? 3 : (availableWidth > 600 ? 2 : 1)
        return FlowBoardLayout(columns: columns, state: board) {
            ForEach(board.order) { section in
                sectionView(section)
                    .flowSection(section, expanded: presentation.isExpanded(section))
            }
        }
        .animation(.smooth(duration: 0.25), value: board.order)
    }

    private func sectionView(_ section: ISBARSectionID) -> some View {
        ISBARSectionView(
            section: section,
            patient: patient,
            isFocused: presentation.focusedSection == section,
            isExpanded: Binding(
                get: { presentation.isExpanded(section) },
                set: { presentation.setExpanded($0, for: section) }
            ),
            drag: DashboardSectionDrag(boardID: boardID, section: section.rawValue),
            onDrop: { source in
                withAnimation(.snappy(duration: 0.3)) {
                    board.moveSection(source, toPositionOf: section)
                }
            }
        )
        .id(section)
    }
}

private struct ISBARNavColumn: View {
    @Binding var presentation: DashboardPresentationState
    var isHorizontal = false
    let onFocus: (ISBARSectionID) -> Void

    var body: some View {
        let layout = isHorizontal
            ? AnyLayout(HStackLayout(spacing: 10))
            : AnyLayout(VStackLayout(spacing: 10))
        layout {
            ForEach(ISBARSectionID.detailSections) { section in
                Button {
                    withAnimation(.snappy(duration: 0.25)) {
                        presentation.focus(section)
                        onFocus(section)
                    }
                } label: {
                    Text(section.letter)
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(isHighlighted(section) ? DashboardTheme.accent : DashboardTheme.secondary)
                        .frame(width: 60, height: 60)
                        .background(isHighlighted(section) ? DashboardTheme.accentSoft : DashboardTheme.glassRaised,
                                    in: .rect(cornerRadius: 18))
                        .overlay {
                            RoundedRectangle(cornerRadius: 18)
                                .strokeBorder(DashboardTheme.stroke, lineWidth: 1)
                        }
                }
                .buttonStyle(.plain)
                .contentShape(.interaction, RoundedRectangle(cornerRadius: 18))
                .contentShape(.hoverEffect, RoundedRectangle(cornerRadius: 18))
                .hoverEffect(.highlight)
                .accessibilityLabel(section.title)
                .accessibilityValue(presentation.focusedSection == section ? "Selected" : "")
            }
            if !isHorizontal { Divider().frame(width: 24).padding(.vertical, 4) }
            Button {
                withAnimation(.snappy(duration: 0.25)) { presentation.toggleAll() }
            } label: {
                Text("ALL")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DashboardTheme.secondary)
                    .frame(width: 60, height: 60)
                    .background(DashboardTheme.glassRaised, in: .rect(cornerRadius: 18))
                    .overlay {
                        RoundedRectangle(cornerRadius: 18)
                            .strokeBorder(DashboardTheme.stroke, lineWidth: 1)
                    }
            }
            .buttonStyle(.plain)
            .contentShape(.interaction, RoundedRectangle(cornerRadius: 18))
            .contentShape(.hoverEffect, RoundedRectangle(cornerRadius: 18))
            .hoverEffect(.highlight)
            .accessibilityLabel(presentation.allExpanded ? "Collapse all sections" : "Expand all sections")
        }
        .padding(12)
        .dashboardPanel(cornerRadius: 26)
    }

    private func isHighlighted(_ section: ISBARSectionID) -> Bool {
        presentation.isExpanded(section) || presentation.focusedSection == section
    }
}

private extension ISBARSectionID {
    var letter: String {
        String(title.prefix(1))
    }

    var title: String {
        switch self {
        case .introduction: return "Introduction"
        case .situation: return "Situation"
        case .background: return "Background"
        case .assessment: return "Assessment"
        case .recommendation: return "Recommendation"
        }
    }

    func summary(for patient: Patient) -> String {
        let summary: String?
        switch self {
        case .introduction: summary = patient.diagnosis
        case .situation: summary = patient.handoverSummaries?.situation
        case .background: summary = patient.handoverSummaries?.background
        case .assessment: summary = patient.handoverSummaries?.assessment
        case .recommendation: summary = patient.handoverSummaries?.recommendation
        }
        guard let summary = summary?.trimmingCharacters(in: .whitespacesAndNewlines),
              !summary.isEmpty else { return "No handover summary recorded." }
        return summary
    }

    @ViewBuilder
    func content(for patient: Patient) -> some View {
        switch self {
        case .introduction:
            PatientHeaderView(patient: patient)
        case .situation:
            SituationCard(patient: patient)
        case .background:
            RelatedBackgroundCard(patient: patient)
        case .assessment:
            VStack(spacing: 12) {
                VitalsCard(patient: patient)
                LabsCard(patient: patient).id("labs-preview")
                InfusionsCard(patient: patient).id("infusions-preview")
                LinesAccessCard(patient: patient).id("lines-preview")
            }
        case .recommendation:
            VStack(spacing: 12) {
                PlanCard(patient: patient).id("plan-preview")
                EscalationCard(patient: patient)
                FamilyCard(patient: patient)
            }
        }
    }
}

private struct ISBARSectionView: View {
    let section: ISBARSectionID
    let patient: Patient
    let isFocused: Bool
    @Binding var isExpanded: Bool
    let drag: DashboardSectionDrag
    let onDrop: (ISBARSectionID) -> Bool
    @State private var isTargeted = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 0) {
                Button {
                    withAnimation(.snappy(duration: 0.25)) { isExpanded.toggle() }
                } label: {
                    HStack(alignment: .top, spacing: 12) {
                        Text(section.letter)
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(DashboardTheme.accent)
                            .frame(width: 44, height: 44)
                            .background(DashboardTheme.accentSoft, in: .rect(cornerRadius: 14))
                            .accessibilityHidden(true)

                        VStack(alignment: .leading, spacing: 7) {
                            Text(section.title)
                                .font(.system(size: 21, weight: .semibold))
                                .accessibilityAddTraits(.isHeader)
                            Text(section.summary(for: patient))
                                .font(.system(size: 16))
                                .foregroundStyle(DashboardTheme.foreground)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 16, weight: .light))
                            .foregroundStyle(DashboardTheme.secondary)
                            .rotationEffect(.degrees(isExpanded ? 90 : 0))
                            .padding(.top, 12)
                    }
                    .padding(.vertical, 20)
                    .padding(.leading, 20)
                    .contentShape(.rect(cornerRadius: 26))
                }
                .buttonStyle(.plain)
                .contentShape(.hoverEffect, .rect(cornerRadius: 26))
                .hoverEffect(.highlight)
                .accessibilityLabel("\(section.title). \(section.summary(for: patient))")
                .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")

                dragHandle.draggable(drag) {
                    Label(section.title, systemImage: "line.3.horizontal")
                        .padding(18)
                        .background(.regularMaterial, in: .rect(cornerRadius: 16))
                }
                .padding(.top, 12)
                .padding(.trailing, 8)
            }

            if isExpanded {
                Divider().padding(.horizontal, 20)
                section.content(for: patient)
                    .padding(16)
            }
        }
        .dashboardPanel(cornerRadius: 26)
        .overlay {
            RoundedRectangle(cornerRadius: 26)
                .strokeBorder(isTargeted || isFocused ? DashboardTheme.accent : .clear, lineWidth: 1.5)
                .allowsHitTesting(false)
        }
        .dropDestination(for: DashboardSectionDrag.self) { items, _ in
            guard items.count == 1, let item = items.first, item.boardID == drag.boardID,
                  let source = ISBARSectionID(rawValue: item.section) else { return false }
            return onDrop(source)
        } isTargeted: { isTargeted = $0 }
    }

    private var dragHandle: some View {
        Image(systemName: "line.3.horizontal")
            .font(.system(size: 18, weight: .medium))
            .foregroundStyle(DashboardTheme.secondary)
            .frame(width: 60, height: 60)
            .contentShape(.interaction, .rect(cornerRadius: 16))
            .contentShape(.hoverEffect, .rect(cornerRadius: 16))
            .hoverEffect(.highlight)
            .accessibilityLabel("Move \(section.title)")
            .accessibilityHint("Drag onto another section to move to its position.")
    }
}
