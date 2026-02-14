import SwiftUI
import SwiftData

struct SidebarView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Category.sortOrder) private var allCategories: [Category]

    @State private var editingCategory: Category? = nil
    @State private var showDeleteConfirmation = false
    @State private var categoryToDelete: Category? = nil

    /// Top-level categories (those without a parent)
    private var topLevelCategories: [Category] {
        allCategories.filter { $0.parentCategory == nil }
    }

    var body: some View {
        List(selection: $appState.selectedCategoryID) {
            // All Prompts
            NavigationLink(value: nil as UUID?) {
                Label("All Prompts", systemImage: "tray.full")
            }
            .tag(nil as UUID?)

            // Favorites
            Section {
                NavigationLink(value: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!) {
                    Label("Favorites", systemImage: "star.fill")
                        .foregroundStyle(.yellow)
                }
                .tag(UUID(uuidString: "00000000-0000-0000-0000-000000000001")! as UUID?)
            }

            // Categories
            Section("Categories") {
                ForEach(topLevelCategories) { category in
                    CategoryRow(
                        category: category,
                        selectedCategoryID: $appState.selectedCategoryID,
                        onEdit: { editingCategory = $0 },
                        onDelete: { cat in
                            categoryToDelete = cat
                            showDeleteConfirmation = true
                        }
                    )
                }
            }

            // Tags
            Section("Tags") {
                TagsSidebarSection()
            }
        }
        .listStyle(.sidebar)
        .frame(minWidth: 220)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button {
                        appState.showNewPromptSheet = true
                    } label: {
                        Label("New Prompt", systemImage: "plus.circle")
                    }
                    Button {
                        appState.showNewCategorySheet = true
                    } label: {
                        Label("New Category", systemImage: "folder.badge.plus")
                    }
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(item: $editingCategory) { category in
            CategoryEditorView(mode: .edit(category))
        }
        .alert("Delete Category", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                if let category = categoryToDelete {
                    deleteCategory(category)
                }
            }
        } message: {
            Text("Are you sure you want to delete this category? Prompts in this category will be uncategorized.")
        }
    }

    private func deleteCategory(_ category: Category) {
        // Move prompts to uncategorized
        for prompt in category.prompts {
            prompt.category = nil
        }
        // Delete subcategories
        for sub in category.subcategories {
            for prompt in sub.prompts {
                prompt.category = nil
            }
            modelContext.delete(sub)
        }
        modelContext.delete(category)
        try? modelContext.save()
    }
}

// MARK: - Category Row

struct CategoryRow: View {
    let category: Category
    @Binding var selectedCategoryID: UUID?
    var onEdit: (Category) -> Void
    var onDelete: (Category) -> Void

    @State private var isExpanded = true

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            ForEach(category.subcategories.sorted(by: { $0.sortOrder < $1.sortOrder })) { subcategory in
                NavigationLink(value: subcategory.id) {
                    Label(subcategory.name, systemImage: subcategory.icon)
                }
                .tag(subcategory.id as UUID?)
                .contextMenu {
                    Button("Edit") { onEdit(subcategory) }
                    Divider()
                    Button("Delete", role: .destructive) { onDelete(subcategory) }
                }
            }
        } label: {
            NavigationLink(value: category.id) {
                Label(category.name, systemImage: category.icon)
            }
            .tag(category.id as UUID?)
            .contextMenu {
                Button("Edit") { onEdit(category) }
                Button("Add Subcategory") {
                    // This will be handled by creating a new category with this as parent
                    onEdit(category)
                }
                Divider()
                Button("Delete", role: .destructive) { onDelete(category) }
            }
        }
    }
}

// MARK: - Tags Sidebar Section

struct TagsSidebarSection: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Tag.name) private var tags: [Tag]
    @EnvironmentObject private var appState: AppState

    private let tagColors: [String: Color] = [
        "blue": .blue,
        "green": .green,
        "purple": .purple,
        "orange": .orange,
        "red": .red,
        "yellow": .yellow,
        "pink": .pink,
        "teal": .teal
    ]

    var body: some View {
        ForEach(tags) { tag in
            HStack(spacing: 6) {
                Circle()
                    .fill(tagColors[tag.color] ?? .gray)
                    .frame(width: 8, height: 8)
                Text(tag.name)
                Spacer()
                Text("\(tag.prompts.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .contentShape(Rectangle())
            .onTapGesture {
                appState.searchText = "tag:\(tag.name)"
            }
        }
    }
}
