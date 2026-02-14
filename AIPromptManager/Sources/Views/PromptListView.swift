import SwiftUI
import SwiftData

struct PromptListView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Prompt.updatedAt, order: .reverse) private var allPrompts: [Prompt]

    @State private var selectedPrompt: Prompt? = nil
    @State private var showDeleteConfirmation = false
    @State private var promptToDelete: Prompt? = nil
    @State private var sortOption: SortOption = .dateModified
    @State private var showingEditor = false
    @State private var editorMode: PromptEditorMode = .create

    private let favoritesID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!

    enum SortOption: String, CaseIterable {
        case dateModified = "Date Modified"
        case dateCreated = "Date Created"
        case name = "Name"
        case shortcut = "Shortcut"
    }

    private var filteredPrompts: [Prompt] {
        var results = allPrompts

        // Filter by category
        if let categoryID = appState.selectedCategoryID {
            if categoryID == favoritesID {
                results = results.filter { $0.isFavorite }
            } else {
                results = results.filter { prompt in
                    prompt.category?.id == categoryID
                }
            }
        }

        // Filter by search text
        if !appState.searchText.isEmpty {
            let query = appState.searchText

            // Support tag: prefix search
            if query.lowercased().hasPrefix("tag:") {
                let tagName = String(query.dropFirst(4)).trimmingCharacters(in: .whitespaces)
                results = results.filter { prompt in
                    prompt.tags.contains { $0.name.lowercased() == tagName.lowercased() }
                }
            } else {
                results = results.filter { $0.matches(query: query) }
            }
        }

        // Sort
        switch sortOption {
        case .dateModified:
            results.sort { $0.updatedAt > $1.updatedAt }
        case .dateCreated:
            results.sort { $0.createdAt > $1.createdAt }
        case .name:
            results.sort { $0.name.localizedCompare($1.name) == .orderedAscending }
        case .shortcut:
            results.sort { $0.shortcut.localizedCompare($1.shortcut) == .orderedAscending }
        }

        return results
    }

    var body: some View {
        HSplitView {
            // Prompt list
            VStack(spacing: 0) {
                listToolbar
                promptList
            }
            .frame(minWidth: 300)

            // Detail view
            if let prompt = selectedPrompt {
                PromptDetailView(
                    prompt: prompt,
                    onEdit: {
                        editorMode = .edit(prompt)
                        showingEditor = true
                    },
                    onUse: {
                        usePrompt(prompt)
                    }
                )
                .frame(minWidth: 400)
            } else {
                emptyDetailView
                    .frame(minWidth: 400)
            }
        }
        .sheet(isPresented: $showingEditor) {
            PromptEditorView(mode: editorMode)
        }
        .alert("Delete Prompt", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                if let prompt = promptToDelete {
                    deletePrompt(prompt)
                }
            }
        } message: {
            Text("Are you sure you want to delete this prompt? This action cannot be undone.")
        }
        .onChange(of: appState.triggerPaste) { _, newValue in
            if newValue, let prompt = selectedPrompt {
                usePrompt(prompt)
                appState.triggerPaste = false
            }
        }
        .onChange(of: appState.showNewPromptSheet) { _, newValue in
            if newValue {
                editorMode = .create
                showingEditor = true
                appState.showNewPromptSheet = false
            }
        }
    }

    // MARK: - Subviews

    private var listToolbar: some View {
        HStack {
            Text("\(filteredPrompts.count) prompts")
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer()

            Menu {
                ForEach(SortOption.allCases, id: \.self) { option in
                    Button {
                        sortOption = option
                    } label: {
                        HStack {
                            Text(option.rawValue)
                            if sortOption == option {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                Label("Sort", systemImage: "arrow.up.arrow.down")
                    .font(.caption)
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.bar)
    }

    private var promptList: some View {
        List(selection: $selectedPrompt) {
            ForEach(filteredPrompts) { prompt in
                PromptRowView(prompt: prompt)
                    .tag(prompt)
                    .contextMenu {
                        Button("Use Prompt") { usePrompt(prompt) }
                        Button("Copy to Clipboard") { copyToClipboard(prompt) }
                        Divider()
                        Button(prompt.isFavorite ? "Remove from Favorites" : "Add to Favorites") {
                            toggleFavorite(prompt)
                        }
                        Divider()
                        Button("Edit") {
                            editorMode = .edit(prompt)
                            showingEditor = true
                        }
                        Divider()
                        Button("Delete", role: .destructive) {
                            promptToDelete = prompt
                            showDeleteConfirmation = true
                        }
                    }
            }
        }
        .listStyle(.inset(alternatesRowBackgrounds: true))
    }

    private var emptyDetailView: some View {
        VStack(spacing: 12) {
            Image(systemName: "text.bubble")
                .font(.system(size: 48))
                .foregroundStyle(.tertiary)
            Text("Select a prompt")
                .font(.title2)
                .foregroundStyle(.secondary)
            Text("Choose a prompt from the list or create a new one")
                .font(.callout)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Actions

    private func usePrompt(_ prompt: Prompt) {
        PasteService.shared.pasteText(prompt.instructions)
    }

    private func copyToClipboard(_ prompt: Prompt) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(prompt.instructions, forType: .string)
    }

    private func toggleFavorite(_ prompt: Prompt) {
        prompt.isFavorite.toggle()
        prompt.updatedAt = Date()
        try? modelContext.save()
    }

    private func deletePrompt(_ prompt: Prompt) {
        if selectedPrompt == prompt {
            selectedPrompt = nil
        }
        modelContext.delete(prompt)
        try? modelContext.save()
    }
}

// MARK: - Prompt Row

struct PromptRowView: View {
    let prompt: Prompt

    private let tagColors: [String: Color] = [
        "blue": .blue, "green": .green, "purple": .purple,
        "orange": .orange, "red": .red, "yellow": .yellow,
        "pink": .pink, "teal": .teal
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(prompt.name)
                    .font(.headline)
                    .lineLimit(1)

                if prompt.isFavorite {
                    Image(systemName: "star.fill")
                        .font(.caption)
                        .foregroundStyle(.yellow)
                }

                Spacer()

                if !prompt.shortcut.isEmpty {
                    Text(prompt.shortcut)
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.quaternary)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                }
            }

            Text(prompt.instructions)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            if !prompt.tags.isEmpty {
                HStack(spacing: 4) {
                    ForEach(prompt.tags) { tag in
                        HStack(spacing: 3) {
                            Circle()
                                .fill(tagColors[tag.color] ?? .gray)
                                .frame(width: 6, height: 6)
                            Text(tag.name)
                        }
                        .font(.caption2)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(
                            (tagColors[tag.color] ?? .gray).opacity(0.15)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 3))
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}
