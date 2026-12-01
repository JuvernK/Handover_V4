import SwiftUI

struct LauncherView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow

    @AppStorage("handoverUsesDarkAppearance") private var usesDarkAppearance = true

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "bed.double.fill")
                .font(.system(size: 40))
                .foregroundStyle(DashboardTheme.accent)

            Text("ICU Handover")
                .font(.title2)
                .fontWeight(.semibold)

            Text(appModel.immersiveSpaceState == .open
                 ? "Choose how to present the handover."
                 : "Enter the immersive space to view the dashboard.")
                .font(.subheadline)
                .foregroundStyle(DashboardTheme.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            if appModel.immersiveSpaceState == .open {
                Picker("Presentation mode", selection: Bindable(appModel).presentationMode) {
                    ForEach(PresentationMode.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.top, 4)
                .transition(.opacity)

                if appModel.presentationMode == .spatial {
                    Toggle(isOn: Bindable(appModel).isOrbitViewEnabled) {
                        Label("Orbit view", systemImage: "rotate.3d")
                    }
                    .toggleStyle(.button)
                    .accessibilityLabel("Orbit view")
                    .transition(.opacity)

                    if appModel.isOrbitViewEnabled {
                        OrbitNavigationView()
                            .transition(.opacity)
                    } else {
                        SBARRail()
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 4)
                            .transition(.opacity)
                    }
                }
            }

            VStack(spacing: 12) {
                ToggleImmersiveSpaceButton()
                Button {
                    Task { @MainActor in
                        if appModel.isSharePlayActive {
                            appModel.leaveSharePlay()
                        } else {
                            await appModel.activateSharePlay()
                        }
                    }
                } label: {
                    Label(
                        appModel.isSharePlayActive ? "Leave SharePlay" : "Start SharePlay",
                        systemImage: appModel.isSharePlayActive ? "shareplay.slash" : "shareplay"
                    )
                }
                .disabled(appModel.isActivatingSharePlay)

                Button {
                    usesDarkAppearance.toggle()
                } label: {
                    Label(usesDarkAppearance ? "Light mode" : "Dark mode",
                          systemImage: usesDarkAppearance ? "sun.max" : "moon")
                }
                .accessibilityValue(usesDarkAppearance ? "Dark mode active" : "Light mode active")
            }
            .padding(.top, 8)
        }
        .padding(40)
        .frame(width: 420)
        .dashboardPanel(cornerRadius: 32)
        .background {
            ShareLink(item: SharePlayTogether(), preview: SharePreview("ICU Handover"))
                .hidden()
        }
        .alert(
            "SharePlay",
            isPresented: Binding(
                get: { appModel.sharePlayErrorMessage != nil },
                set: { isPresented in
                    if !isPresented {
                        appModel.sharePlayErrorMessage = nil
                    }
                }
            )
        ) {
            Button("OK", role: .cancel) {
                appModel.sharePlayErrorMessage = nil
            }
        } message: {
            Text(appModel.sharePlayErrorMessage ?? "")
        }
        .onChange(of: appModel.immersiveSpaceState) { _, newState in
            guard newState == .open else { return }
            if appModel.presentationMode == .dashboard {
                openWindow(id: "dashboard")
            }
        }
        .onChange(of: appModel.presentationMode) { _, newMode in
            guard appModel.immersiveSpaceState == .open else { return }
            if newMode == .dashboard {
                openWindow(id: "dashboard")
            } else {
                dismissWindow(id: "dashboard")
            }
        }
    }
}

private struct SBARRail: View {
    @Environment(AppModel.self) private var appModel

    var body: some View {
        HStack(spacing: 6) {
            ForEach(SBARGroup.allCases) { group in
                railButton(group.letter, weight: .bold, color: group.color, fill: group.color.opacity(0.16)) {
                    appModel.toggleSBARGroup(group)
                }
                .accessibilityLabel("\(group.title) cards")
            }
            railButton("ALL", weight: .semibold, color: DashboardTheme.secondary, fill: DashboardTheme.glassRaised) {
                appModel.toggleAllSpatialCards()
            }
            .accessibilityLabel("All cards")
        }
    }

    private func railButton(_ title: String, weight: Font.Weight, color: Color, fill: Color,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15, weight: weight))
        }
        .buttonStyle(RailButtonStyle(foreground: color, fill: fill))
        .accessibilityIdentifier(title)
    }
}

#Preview {
    let appModel = AppModel()
    LauncherView()
        .environment(appModel)
}
