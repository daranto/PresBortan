import SwiftUI

@main
struct PresBortanApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuContentView(controller: appDelegate.controller)
        } label: {
            Label("PresBortan", systemImage: "return")
        }
        .menuBarExtraStyle(.window)
    }
}
