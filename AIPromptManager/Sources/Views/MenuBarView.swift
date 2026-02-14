import SwiftUI
import SwiftData

struct MenuBarView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Prompt.name) private var allPrompts: [Prompt]

    @State private var searchText = ""

    private var filteredPrompts: [Prompt] {
        if searchText.isEmpty {
            return Array(allPrompts.prefix(20))
        }
        return allPrompts.filter { $0.matches(query: searchText) }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Search
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Search prompts...", text: $searchText)
                    .textFieldStyle(.plain)
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(10)
            .background(Color(nsColor: .controlBackgroundColor))

            Divider()

            // Prompt list
            if filteredPrompts.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "text.bubble")
                        .font(.title2)
                        .foregroundStyle(.tertiary)
                    Text("No prompts found")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding()
            } else {
                ScrollView {
                    VStack(spacing: 1) {
                        ForEach(filteredPrompts) { prompt in
                            MenuBarPromptRow(prompt: prompt) {
                                PasteService.shared.pasteText(prompt.instructions)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }

            Divider()

            // Footer
            HStack {
                Button("Open App") {
                    NSApplication.shared.activate(ignoringOtherApps: true)
                    if let window = NSApplication.shared.windows.first(where: { $0.canBecomeMain }) {
                        window.makeKeyAndOrderFront(nil)
                    }
                }
                .buttonStyle(.plain)
                .font(.caption)

                Spacer()

                Text("\(filteredPrompts.count) prompts")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(.bar)
        }
        .frame(width: 320, height: 400)
    }
}

// MARK: - Menu Bar Prompt Row

struct MenuBarPromptRow: View {
    let prompt: Prompt
    let onUse: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: onUse) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(prompt.name)
                        .font(.callout)
                        .fontWeight(.medium)
                        .lineLimit(1)

                    if !prompt.shortcut.isEmpty {
                        Text(prompt.shortcut)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(.quaternary)
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                    }
                }

                Spacer()

                Image(systemName: "doc.on.clipboard")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .opacity(isHovering ? 1 : 0)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
            .background(isHovering ? Color.accentColor.opacity(0.1) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 4))
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovering = hovering
        }
        .padding(.horizontal, 4)
    }
}
