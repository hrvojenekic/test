import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var showExportSuccess = false
    @State private var showImportSuccess = false
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var showImportConfirmation = false
    @State private var pendingImportData: Data? = nil

    var body: some View {
        TabView {
            generalSettings
                .tabItem {
                    Label("General", systemImage: "gear")
                }

            dataSettings
                .tabItem {
                    Label("Data", systemImage: "externaldrive")
                }

            aboutView
                .tabItem {
                    Label("About", systemImage: "info.circle")
                }
        }
        .frame(width: 450, height: 300)
    }

    // MARK: - General Settings

    private var generalSettings: some View {
        Form {
            Section("Paste Behavior") {
                HStack {
                    Text("Accessibility Permission")
                    Spacer()
                    if PasteService.hasAccessibilityPermission {
                        Label("Granted", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    } else {
                        Button("Grant Permission") {
                            PasteService.requestAccessibilityPermission()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                    }
                }

                Text("Accessibility permission is required for auto-paste functionality. Without it, prompts will only be copied to the clipboard.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
    }

    // MARK: - Data Settings

    private var dataSettings: some View {
        Form {
            Section("Export") {
                HStack {
                    VStack(alignment: .leading) {
                        Text("Export All Data")
                            .font(.callout)
                        Text("Export all prompts, categories, and tags as JSON")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Export...") {
                        exportData()
                    }
                    .buttonStyle(.bordered)
                }
            }

            Section("Import") {
                HStack {
                    VStack(alignment: .leading) {
                        Text("Import Data")
                            .font(.callout)
                        Text("Import prompts from a JSON file")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Import...") {
                        importData()
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
        .formStyle(.grouped)
        .padding()
        .alert("Export Successful", isPresented: $showExportSuccess) {
            Button("OK") {}
        } message: {
            Text("Your data has been exported successfully.")
        }
        .alert("Import Successful", isPresented: $showImportSuccess) {
            Button("OK") {}
        } message: {
            Text("Data has been imported successfully.")
        }
        .alert("Error", isPresented: $showError) {
            Button("OK") {}
        } message: {
            Text(errorMessage)
        }
        .alert("Import Data", isPresented: $showImportConfirmation) {
            Button("Cancel", role: .cancel) { pendingImportData = nil }
            Button("Import") {
                if let data = pendingImportData {
                    performImport(data: data)
                }
            }
        } message: {
            Text("This will add imported prompts, categories, and tags to your existing data. Continue?")
        }
    }

    // MARK: - About

    private var aboutView: some View {
        VStack(spacing: 16) {
            Image(systemName: "text.bubble.fill")
                .font(.system(size: 48))
                .foregroundStyle(.blue)

            Text("AI Prompt Manager")
                .font(.title2.bold())

            Text("Version 1.0")
                .font(.callout)
                .foregroundStyle(.secondary)

            Text("A macOS app for organizing and quickly accessing your AI prompts.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    // MARK: - Actions

    private func exportData() {
        do {
            let jsonData = try ImportExportService.exportToJSON(context: modelContext)

            let panel = NSSavePanel()
            panel.allowedContentTypes = [UTType.json]
            panel.nameFieldStringValue = "ai-prompts-export.json"
            panel.title = "Export Prompts"

            if panel.runModal() == .OK, let url = panel.url {
                try jsonData.write(to: url)
                showExportSuccess = true
            }
        } catch {
            errorMessage = "Export failed: \(error.localizedDescription)"
            showError = true
        }
    }

    private func importData() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType.json]
        panel.allowsMultipleSelection = false
        panel.title = "Import Prompts"

        if panel.runModal() == .OK, let url = panel.url {
            do {
                let data = try Data(contentsOf: url)
                pendingImportData = data
                showImportConfirmation = true
            } catch {
                errorMessage = "Could not read file: \(error.localizedDescription)"
                showError = true
            }
        }
    }

    private func performImport(data: Data) {
        do {
            try ImportExportService.importFromJSON(data: data, context: modelContext)
            showImportSuccess = true
        } catch {
            errorMessage = "Import failed: \(error.localizedDescription)"
            showError = true
        }
        pendingImportData = nil
    }
}
