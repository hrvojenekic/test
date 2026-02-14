import SwiftUI
import SwiftData

enum PromptEditorMode: Identifiable {
    case create
    case edit(Prompt)

    var id: String {
        switch self {
        case .create: return "create"
        case .edit(let prompt): return prompt.id.uuidString
        }
    }
}

struct PromptEditorView: View {
    let mode: PromptEditorMode

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Category.sortOrder) private var allCategories: [Category]
    @Query(sort: \Tag.name) private var allTags: [Tag]

    @State private var name = ""
    @State private var shortcut = ""
    @State private var instructions = ""
    @State private var selectedCategoryID: UUID? = nil
    @State private var selectedTagIDs: Set<UUID> = []
    @State private var newTagName = ""
    @State private var newTagColor = "blue"
    @State private var showNewTagField = false

    private var isEditing: Bool {
        if case .edit = mode { return true }
        return false
    }

    private var title: String {
        isEditing ? "Edit Prompt" : "New Prompt"
    }

    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
            && !instructions.trimmingCharacters(in: .whitespaces).isEmpty
    }

    /// All categories flattened (parents + subcategories)
    private var flatCategories: [(category: Category, depth: Int)] {
        var result: [(Category, Int)] = []
        for category in allCategories.filter({ $0.parentCategory == nil }) {
            result.append((category, 0))
            for sub in category.subcategories.sorted(by: { $0.sortOrder < $1.sortOrder }) {
                result.append((sub, 1))
            }
        }
        return result
    }

    var body: some View {
        VStack(spacing: 0) {
            // Title bar
            HStack {
                Text(title)
                    .font(.headline)
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding()
            .background(.bar)

            Divider()

            // Form
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    nameField
                    shortcutField
                    categoryPicker
                    instructionsField
                    tagsSection
                }
                .padding(20)
            }

            Divider()

            // Action buttons
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(isEditing ? "Save Changes" : "Create Prompt") {
                    save()
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(!isValid)
                .keyboardShortcut(.defaultAction)
            }
            .padding()
            .background(.bar)
        }
        .frame(width: 600, height: 650)
        .onAppear(perform: loadExistingData)
    }

    // MARK: - Form Fields

    private var nameField: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Name")
                .font(.callout.bold())
            TextField("Enter prompt name...", text: $name)
                .textFieldStyle(.roundedBorder)
        }
    }

    private var shortcutField: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Shortcut")
                .font(.callout.bold())
            Text("A short keyword to quickly find this prompt")
                .font(.caption)
                .foregroundStyle(.secondary)
            TextField("e.g., codereview, blogpost...", text: $shortcut)
                .textFieldStyle(.roundedBorder)
        }
    }

    private var categoryPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Category")
                .font(.callout.bold())
            Picker("Category", selection: $selectedCategoryID) {
                Text("Uncategorized").tag(nil as UUID?)
                ForEach(flatCategories, id: \.category.id) { item in
                    HStack {
                        if item.depth > 0 {
                            Text("  ") // Indent subcategories
                        }
                        Label(item.category.name, systemImage: item.category.icon)
                    }
                    .tag(item.category.id as UUID?)
                }
            }
            .labelsHidden()
        }
    }

    private var instructionsField: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Instructions")
                .font(.callout.bold())
            Text("The prompt text that will be pasted when used")
                .font(.caption)
                .foregroundStyle(.secondary)
            TextEditor(text: $instructions)
                .font(.body.monospaced())
                .frame(minHeight: 200)
                .scrollContentBackground(.hidden)
                .padding(8)
                .background(Color(nsColor: .textBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(Color(nsColor: .separatorColor))
                )
        }
    }

    private var tagsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Tags")
                .font(.callout.bold())

            // Existing tags
            FlowLayout(spacing: 6) {
                ForEach(allTags) { tag in
                    TagToggle(
                        tag: tag,
                        isSelected: selectedTagIDs.contains(tag.id),
                        onToggle: {
                            if selectedTagIDs.contains(tag.id) {
                                selectedTagIDs.remove(tag.id)
                            } else {
                                selectedTagIDs.insert(tag.id)
                            }
                        }
                    )
                }

                // Add new tag button
                Button {
                    showNewTagField.toggle()
                } label: {
                    Label("Add Tag", systemImage: "plus")
                        .font(.callout)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            // New tag form
            if showNewTagField {
                HStack {
                    TextField("Tag name", text: $newTagName)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 150)

                    Picker("Color", selection: $newTagColor) {
                        ForEach(["blue", "green", "purple", "orange", "red", "yellow", "pink", "teal"], id: \.self) { color in
                            Text(color.capitalized).tag(color)
                        }
                    }
                    .frame(width: 100)

                    Button("Add") {
                        createTag()
                    }
                    .disabled(newTagName.trimmingCharacters(in: .whitespaces).isEmpty)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
            }
        }
    }

    // MARK: - Actions

    private func loadExistingData() {
        guard case .edit(let prompt) = mode else { return }
        name = prompt.name
        shortcut = prompt.shortcut
        instructions = prompt.instructions
        selectedCategoryID = prompt.category?.id
        selectedTagIDs = Set(prompt.tags.map(\.id))
    }

    private func save() {
        let selectedCategory = allCategories.first { $0.id == selectedCategoryID }
        let selectedTags = allTags.filter { selectedTagIDs.contains($0.id) }

        switch mode {
        case .create:
            let prompt = Prompt(
                name: name.trimmingCharacters(in: .whitespaces),
                shortcut: shortcut.trimmingCharacters(in: .whitespaces),
                instructions: instructions,
                category: selectedCategory,
                tags: selectedTags
            )
            modelContext.insert(prompt)

        case .edit(let prompt):
            prompt.name = name.trimmingCharacters(in: .whitespaces)
            prompt.shortcut = shortcut.trimmingCharacters(in: .whitespaces)
            prompt.instructions = instructions
            prompt.category = selectedCategory
            prompt.tags = selectedTags
            prompt.updatedAt = Date()
        }

        try? modelContext.save()
    }

    private func createTag() {
        let tag = Tag(name: newTagName.trimmingCharacters(in: .whitespaces), color: newTagColor)
        modelContext.insert(tag)
        selectedTagIDs.insert(tag.id)
        newTagName = ""
        showNewTagField = false
        try? modelContext.save()
    }
}

// MARK: - Tag Toggle

struct TagToggle: View {
    let tag: Tag
    let isSelected: Bool
    let onToggle: () -> Void

    private let tagColors: [String: Color] = [
        "blue": .blue, "green": .green, "purple": .purple,
        "orange": .orange, "red": .red, "yellow": .yellow,
        "pink": .pink, "teal": .teal
    ]

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 4) {
                Circle()
                    .fill(tagColors[tag.color] ?? .gray)
                    .frame(width: 8, height: 8)
                Text(tag.name)
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.caption2)
                }
            }
            .font(.callout)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                isSelected
                    ? (tagColors[tag.color] ?? .gray).opacity(0.2)
                    : Color(nsColor: .controlBackgroundColor)
            )
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .strokeBorder(
                        isSelected
                            ? (tagColors[tag.color] ?? .gray)
                            : Color(nsColor: .separatorColor),
                        lineWidth: 1
                    )
            )
        }
        .buttonStyle(.plain)
    }
}
