import Foundation
import SwiftData

@Model
final class Category {
    var id: UUID
    var name: String
    var icon: String
    var sortOrder: Int

    @Relationship(deleteRule: .cascade)
    var subcategories: [Category]

    @Relationship
    var parentCategory: Category?

    @Relationship(deleteRule: .nullify, inverse: \Prompt.category)
    var prompts: [Prompt]

    var createdAt: Date

    init(name: String, icon: String = "folder", sortOrder: Int = 0, parent: Category? = nil) {
        self.id = UUID()
        self.name = name
        self.icon = icon
        self.sortOrder = sortOrder
        self.subcategories = []
        self.parentCategory = parent
        self.prompts = []
        self.createdAt = Date()
    }

    var isSubcategory: Bool {
        parentCategory != nil
    }
}
