import SwiftUI
import SwiftData

enum CategoryEditorMode: Identifiable {
    case create
    case createSubcategory(parent: Category)
    case edit(Category)

    var id: String {
        switch self {
        case .create: return "create"
        case .createSubcategory(let parent): return "sub-\(parent.id)"
        case .edit(let category): return category.id.uuidString
        }
    }
}

struct CategoryEditorView: View {
    let mode: CategoryEditorMode

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Category.sortOrder) private var allCategories: [Category]

    @State private var name = ""
    @State private var icon = "folder"
    @State private var parentCategoryID: UUID? = nil
    @State private var showSubcategoryCreator = false
    @State private var subcategoryName = ""
    @State private var subcategoryIcon = "doc"

    private var isEditing: Bool {
        if case .edit = mode { return true }
        return false
    }

    private var title: String {
        switch mode {
        case .create: return "New Category"
        case .createSubcategory: return "New Subcategory"
        case .edit: return "Edit Category"
        }
    }

    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    /// Top-level categories (for parent selection)
    private var topLevelCategories: [Category] {
        allCategories.filter { $0.parentCategory == nil }
    }

    private let iconOptions = [
        "folder", "folder.fill", "doc.text", "doc.text.fill",
        "chevron.left.forwardslash.chevron.right", "curlybraces",
        "paintbrush", "pencil", "text.bubble", "sparkles",
        "brain", "lightbulb", "gear", "wrench",
        "globe", "envelope", "chart.bar", "book",
        "camera", "photo", "music.note", "film",
        "megaphone", "person", "cart", "creditcard",
        "eye", "hand.raised", "star", "heart"
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Title bar
            HStack {
                Text(title)
                    .font(.headline)
                Spacer()
            }
            .padding()
            .background(.bar)

            Divider()

            // Form
            VStack(alignment: .leading, spacing: 20) {
                // Name
                VStack(alignment: .leading, spacing: 6) {
                    Text("Name")
                        .font(.callout.bold())
                    TextField("Category name...", text: $name)
                        .textFieldStyle(.roundedBorder)
                }

                // Icon picker
                VStack(alignment: .leading, spacing: 6) {
                    Text("Icon")
                        .font(.callout.bold())

                    LazyVGrid(columns: Array(repeating: GridItem(.fixed(36)), count: 10), spacing: 8) {
                        ForEach(iconOptions, id: \.self) { iconName in
                            Button {
                                icon = iconName
                            } label: {
                                Image(systemName: iconName)
                                    .frame(width: 32, height: 32)
                                    .background(
                                        icon == iconName
                                            ? Color.accentColor.opacity(0.2)
                                            : Color.clear
                                    )
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6)
                                            .strokeBorder(
                                                icon == iconName
                                                    ? Color.accentColor
                                                    : Color.clear,
                                                lineWidth: 2
                                            )
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Parent category (only for create mode)
                if case .create = mode {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Parent Category (optional)")
                            .font(.callout.bold())
                        Text("Select a parent to create this as a subcategory")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Picker("Parent", selection: $parentCategoryID) {
                            Text("None (Top Level)").tag(nil as UUID?)
                            ForEach(topLevelCategories) { category in
                                Label(category.name, systemImage: category.icon)
                                    .tag(category.id as UUID?)
                            }
                        }
                        .labelsHidden()
                    }
                }

                // Subcategories management (only for edit mode on top-level categories)
                if case .edit(let category) = mode, !category.isSubcategory {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Subcategories")
                                .font(.callout.bold())
                            Spacer()
                            Button {
                                showSubcategoryCreator.toggle()
                            } label: {
                                Label("Add", systemImage: "plus")
                                    .font(.caption)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }

                        if category.subcategories.isEmpty && !showSubcategoryCreator {
                            Text("No subcategories")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }

                        ForEach(category.subcategories.sorted(by: { $0.sortOrder < $1.sortOrder })) { sub in
                            HStack {
                                Image(systemName: sub.icon)
                                Text(sub.name)
                                Spacer()
                                Button(role: .destructive) {
                                    deleteSubcategory(sub, from: category)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.caption)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 2)
                        }

                        if showSubcategoryCreator {
                            HStack {
                                TextField("Subcategory name", text: $subcategoryName)
                                    .textFieldStyle(.roundedBorder)
                                Button("Add") {
                                    addSubcategory(to: category)
                                }
                                .disabled(subcategoryName.trimmingCharacters(in: .whitespaces).isEmpty)
                                .buttonStyle(.borderedProminent)
                                .controlSize(.small)
                            }
                        }
                    }
                }
            }
            .padding(20)

            Spacer()

            Divider()

            // Action buttons
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(isEditing ? "Save Changes" : "Create Category") {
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
        .frame(width: 500, height: 550)
        .onAppear(perform: loadExistingData)
    }

    // MARK: - Actions

    private func loadExistingData() {
        switch mode {
        case .edit(let category):
            name = category.name
            icon = category.icon
        case .createSubcategory(let parent):
            parentCategoryID = parent.id
        case .create:
            break
        }
    }

    private func save() {
        switch mode {
        case .create:
            let parentCategory = allCategories.first { $0.id == parentCategoryID }
            let category = Category(
                name: name.trimmingCharacters(in: .whitespaces),
                icon: icon,
                sortOrder: allCategories.count,
                parent: parentCategory
            )
            modelContext.insert(category)
            parentCategory?.subcategories.append(category)

        case .createSubcategory(let parent):
            let category = Category(
                name: name.trimmingCharacters(in: .whitespaces),
                icon: icon,
                sortOrder: parent.subcategories.count,
                parent: parent
            )
            modelContext.insert(category)
            parent.subcategories.append(category)

        case .edit(let category):
            category.name = name.trimmingCharacters(in: .whitespaces)
            category.icon = icon
        }

        try? modelContext.save()
    }

    private func addSubcategory(to parent: Category) {
        let sub = Category(
            name: subcategoryName.trimmingCharacters(in: .whitespaces),
            icon: subcategoryIcon,
            sortOrder: parent.subcategories.count,
            parent: parent
        )
        modelContext.insert(sub)
        parent.subcategories.append(sub)
        subcategoryName = ""
        showSubcategoryCreator = false
        try? modelContext.save()
    }

    private func deleteSubcategory(_ sub: Category, from parent: Category) {
        for prompt in sub.prompts {
            prompt.category = nil
        }
        parent.subcategories.removeAll { $0.id == sub.id }
        modelContext.delete(sub)
        try? modelContext.save()
    }
}
