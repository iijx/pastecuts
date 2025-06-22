import SwiftUI

@main
struct PastecutsHelperApp: App {
    init() {
        // The launch-and-terminate logic is placed in the init,
        // which runs once when the app starts.
        // We kick off an asynchronous Task to do the work.
        Task {
            await Self.launchMainAppAndTerminate()
        }
    }

    var body: some Scene {
        // A UI-less helper doesn't need a window.
        // An empty Settings scene is a modern way to create an app that
        // has no windows but is still a running process.
        Settings {
            EmptyView()
        }
    }

    private static func launchMainAppAndTerminate() async {
        // The helper app is located inside the main app's bundle:
        // Main.app/Contents/Library/LoginItems/Helper.app
        // We navigate four levels up from the helper's bundle URL to find the main app's URL.
        let mainAppURL = Bundle.main.bundleURL
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()

        do {
            // Launch the main application using the modern async/await API.
            let configuration = NSWorkspace.OpenConfiguration()
            try await NSWorkspace.shared.open(mainAppURL, configuration: configuration)
        } catch {
            // You can add proper logging here for debugging.
            print("PastecutsHelper: Failed to launch main application: \(error.localizedDescription)")
        }

        // The helper has done its job, so we terminate it.
        NSApp.terminate(nil)
    }
}
