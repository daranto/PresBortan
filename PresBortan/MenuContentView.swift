import SwiftUI

struct MenuContentView: View {
    @Bindable var controller: AppController

    var body: some View {
        VStack(alignment: .leading) {
            header
            Divider()
            shortcutToggles
            Divider()
            footer
        }
        .padding()
        .frame(minWidth: 320)
    }

    private var header: some View {
        HStack {
            Image(systemName: controller.monitorRunning ? "keyboard.badge.ellipsis" : "keyboard")
                .font(.title2)
                .foregroundStyle(controller.monitorRunning ? .blue : .secondary)
                .accessibilityHidden(true)

            VStack(alignment: .leading) {
                Text("PresBortan")
                    .font(.headline)
                Label(statusText, systemImage: statusSymbol)
                    .font(.subheadline)
                    .foregroundStyle(controller.monitorRunning ? Color.secondary : Color.orange)
            }
        }
    }

    @ViewBuilder
    private var shortcutToggles: some View {
        Text("Finder-Shortcuts")
            .font(.subheadline)
            .bold()

        Toggle(isOn: $controller.openWithReturn) {
            ShortcutLabel(title: "Auswahl öffnen", key: "↩", detail: "Return")
        }
        Toggle(isOn: $controller.openWithEnter) {
            ShortcutLabel(title: "Auswahl öffnen", key: "⌤", detail: "Enter")
        }
        Toggle(isOn: $controller.trashWithDelete) {
            ShortcutLabel(title: "In den Papierkorb", key: "⌫", detail: "Delete")
        }
        Toggle(isOn: $controller.trashWithForwardDelete) {
            ShortcutLabel(title: "In den Papierkorb", key: "⌦", detail: "Forward Delete")
        }

        if !controller.accessibilityGranted {
            permissionCard
        } else if let lastError = controller.lastError {
            Label(lastError, systemImage: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
                .font(.subheadline)
        }
    }

    private var permissionCard: some View {
        VStack(alignment: .leading) {
            Label("Bedienungshilfen erforderlich", systemImage: "hand.raised.fill")
                .bold()
            Text("PresBortan benötigt diese Berechtigung, um Tasten nur im Finder umzuleiten.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack {
                Button("Zugriff erlauben", action: controller.requestAccessibilityPermission)
                    .buttonStyle(.borderedProminent)
                Button("Systemeinstellungen", action: controller.openAccessibilitySettings)
            }
        }
        .padding()
        .background(.quaternary, in: .rect(cornerRadius: 10))
    }

    private var footer: some View {
        HStack {
            Spacer()
            Button("PresBortan beenden", systemImage: "power", action: controller.quit)
                .keyboardShortcut("q")
        }
    }

    private var statusText: LocalizedStringKey {
        if controller.monitorRunning {
            "Aktiv, wenn Finder im Vordergrund ist"
        } else if controller.accessibilityGranted {
            "Tastaturzugriff nicht aktiv"
        } else {
            "Berechtigung fehlt"
        }
    }

    private var statusSymbol: String {
        controller.monitorRunning ? "checkmark.circle.fill" : "exclamationmark.circle.fill"
    }
}
