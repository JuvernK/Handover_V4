import SwiftUI

struct LauncherView: View {
    @Environment(AppModel.self) private var appModel

    let isSpatialControls: Bool

    var body: some View {
        VStack(spacing: 16) {
            if isSpatialControls {
                PresentationModePicker()
                Toggle(isOn: Bindable(appModel).isOrbitViewEnabled) {
                    Label("Orbit view", systemImage: "rotate.3d")
                }
                .toggleStyle(.button)
                .accessibilityLabel("Orbit view")

                Group {
                    if appModel.isOrbitViewEnabled {
                        OrbitNavigationView()
                    } else {
                        SBARRail()
                    }
                }
                .frame(minHeight: 124)

                HStack(spacing: 16) {
                    ToggleImmersiveSpaceButton()
                    HandoverOptionsMenu()
                }
            } else {
                Image(systemName: "bed.double.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(DashboardTheme.accent)
                    .accessibilityHidden(true)

                Text("ICU Handover")
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)

                Text("Enter the immersive space to view the dashboard.")
                    .font(.subheadline)
                    .foregroundStyle(DashboardTheme.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(spacing: 16) {
                    ToggleImmersiveSpaceButton()
                    SharePlayButton()
                    AppearanceButton()
                }
            }
        }
        .padding(24)
        .frame(width: 390)
        .dashboardPanel(cornerRadius: 32)
        .handoverSharePlaySupport()
    }
}

struct PresentationModePicker: View {
    @Environment(AppModel.self) private var appModel

    var body: some View {
        Picker("Presentation mode", selection: Bindable(appModel).presentationMode) {
            ForEach(PresentationMode.allCases) { mode in
                Text(mode.displayName).tag(mode)
            }
        }
        .pickerStyle(.segmented)
    }
}

struct HandoverOptionsMenu: View {
    var body: some View {
        Menu {
            SharePlayButton()
            AppearanceButton()
        } label: {
            Label("Options", systemImage: "ellipsis.circle")
                .labelStyle(.iconOnly)
        }
    }
}

private struct SharePlayButton: View {
    @Environment(AppModel.self) private var appModel

    var body: some View {
        Button {
            Task { @MainActor in
                if appModel.isSharePlayActive {
                    appModel.leaveSharePlay()
                } else {
                    await appModel.activateSharePlay()
                }
            }
        } label: {
            Label(appModel.isSharePlayActive ? "Leave SharePlay" : "Start SharePlay",
                  systemImage: appModel.isSharePlayActive ? "shareplay.slash" : "shareplay")
        }
        .disabled(appModel.isActivatingSharePlay)
    }
}

private struct AppearanceButton: View {
    @AppStorage("handoverUsesDarkAppearance") private var usesDarkAppearance = true

    var body: some View {
        Button {
            usesDarkAppearance.toggle()
        } label: {
            Label(usesDarkAppearance ? "Light mode" : "Dark mode",
                  systemImage: usesDarkAppearance ? "sun.max" : "moon")
        }
        .accessibilityValue(usesDarkAppearance ? "Dark mode active" : "Light mode active")
    }
}

private struct HandoverSharePlaySupport: ViewModifier {
    @Environment(AppModel.self) private var appModel

    func body(content: Content) -> some View {
        content.background {
            ShareLink(item: SharePlayTogether(), preview: SharePreview("ICU Handover"))
                .hidden()
        }
        .alert("SharePlay", isPresented: Binding(
            get: { appModel.sharePlayErrorMessage != nil },
            set: { if !$0 { appModel.sharePlayErrorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { appModel.sharePlayErrorMessage = nil }
        } message: {
            Text(appModel.sharePlayErrorMessage ?? "")
        }
    }
}

extension View {
    func handoverSharePlaySupport() -> some View {
        modifier(HandoverSharePlaySupport())
    }
}

private struct SBARRail: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 16) {
                ForEach(SBARGroup.allCases) { group in
                    Menu {
                        cardButtons(ClinicalCard.allCases.filter { $0.group == group })
                    } label: {
                        Text(group.letter)
                            .font(.headline)
                            .foregroundStyle(group.color)
                            .frame(width: 60, height: 60)
                    }
                    .accessibilityLabel("\(group.title) cards")
                    .accessibilityIdentifier(group.letter)
                }
            }

            Menu("All cards", systemImage: "rectangle.stack") {
                cardButtons(ClinicalCard.allCases)
            }
            .accessibilityLabel("All cards")
            .accessibilityIdentifier("all-spatial-cards")
        }
    }

    private func cardButtons(_ cards: [ClinicalCard]) -> some View {
        ForEach(cards) { card in
            Button {
                openWindow.selectRoomCard(card, in: appModel)
            } label: {
                if appModel.selectedRoomCard == card {
                    Label(card.title, systemImage: "checkmark")
                } else {
                    Text(card.title)
                }
            }
            .accessibilityIdentifier("open-spatial-\(card.id)")
        }
    }
}

#Preview {
    LauncherView(isSpatialControls: false)
        .environment(AppModel())
}
