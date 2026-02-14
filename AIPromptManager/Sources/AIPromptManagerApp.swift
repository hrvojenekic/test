import SwiftUI
import SwiftData

@main
struct AIPromptManagerApp: App {
    @StateObject private var appState = AppState()

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Prompt.self,
            Category.self,
            Tag.self
        ])
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )
        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .frame(minWidth: 900, minHeight: 600)
        }
        .modelContainer(sharedModelContainer)
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified(showsTitle: true))
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Prompt") {
                    appState.showNewPromptSheet = true
                }
                .keyboardShortcut("n", modifiers: .command)

                Button("New Category") {
                    appState.showNewCategorySheet = true
                }
                .keyboardShortcut("n", modifiers: [.command, .shift])
            }

            CommandMenu("Prompts") {
                Button("Search Prompts") {
                    appState.isSearchFocused = true
                }
                .keyboardShortcut("f", modifiers: .command)

                Divider()

                Button("Use Selected Prompt") {
                    appState.triggerPaste = true
                }
                .keyboardShortcut(.return, modifiers: .command)
            }
        }

        Settings {
            SettingsView()
                .modelContainer(sharedModelContainer)
        }

        MenuBarExtra("AI Prompt Manager", systemImage: "text.bubble.fill") {
            MenuBarView()
                .environmentObject(appState)
                .modelContainer(sharedModelContainer)
        }
        .menuBarExtraStyle(.window)
    }
}

class AppState: ObservableObject {
    @Published var showNewPromptSheet = false
    @Published var showNewCategorySheet = false
    @Published var isSearchFocused = false
    @Published var triggerPaste = false
    @Published var selectedPromptID: UUID? = nil
    @Published var selectedCategoryID: UUID? = nil
    @Published var searchText = ""
}
