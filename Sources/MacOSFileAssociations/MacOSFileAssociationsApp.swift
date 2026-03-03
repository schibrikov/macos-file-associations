import AppKit
import SwiftUI

@main
struct MacOSFileAssociationsApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var viewModel = AppViewModel(
        associationService: AssociationService(),
        persistence: PersistenceStore()
    )

    var body: some Scene {
        WindowGroup("File Associations") {
            ContentView(viewModel: viewModel)
                .frame(minWidth: 980, minHeight: 620)
        }
        .windowResizability(.contentMinSize)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }
}
