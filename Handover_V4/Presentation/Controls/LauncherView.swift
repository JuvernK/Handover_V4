import SwiftUI

struct LauncherView: View {
    @Environment(AppModel.self) private var appModel

    let isRoomControls: Bool

    var body: some View {
        VStack(spacing: 16) {
            if isRoomControls {
                PresentationModePicker()
                if appModel.presentationMode == .spatial {
                    SpatialControls()
                }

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

private struct SpatialControls: View {
    @Environment(AppModel.self) private var appModel

    var body: some View {
        Toggle(isOn: Bindable(appModel).isOrbitViewEnabled) {
            Label("Orbit view", systemImage: "rotate.3d")
        }
        .toggleStyle(.button)
        .accessibilityLabel("Orbit view")

        if appModel.isOrbitViewEnabled {
            OrbitNavigationView()
        }

        if appModel.canLinkItems {
            CardLinkControls()
        }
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

private struct CardLinkControls: View {
    @Environment(AppModel.self) private var appModel
    @State private var isConfirmingClear = false

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 16) {
                Toggle(isOn: Bindable(appModel).isLinkingItems) {
                    Label("Link items", systemImage: "point.topleft.down.to.point.bottomright.curvepath")
                }
                .toggleStyle(.button)
                .accessibilityLabel("Link items")

                Button(role: .destructive) {
                    isConfirmingClear = true
                } label: {
                    Label("Clear links", systemImage: "xmark.circle")
                }
                .disabled(appModel.cardLinks.isEmpty)
                .alert("Clear all links?", isPresented: $isConfirmingClear) {
                    Button("Clear links", role: .destructive) {
                        appModel.clearCardLinks()
                    }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("This removes the links for everyone in the session.")
                }
            }

            if appModel.isLinkingItems {
                editingControls
            } else if appModel.canUndoCardLink {
                undoButton
            }
        }
    }

    private var editingControls: some View {
        VStack(spacing: 8) {
            Text(appModel.linkSourceDescription.map { "Start: \($0)" } ?? "Choose a start item")
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .accessibilityIdentifier("link-start-status")

            if appModel.linkSource != nil {
                Text("Choose an item on another card,\nor tap the start again to cancel")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            undoButton
        }
    }

    private var undoButton: some View {
        Button {
            appModel.undoCardLink()
        } label: {
            Label("Undo", systemImage: "arrow.uturn.backward")
        }
        .disabled(!appModel.canUndoCardLink)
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

#Preview {
    LauncherView(isRoomControls: false)
        .environment(AppModel())
}
