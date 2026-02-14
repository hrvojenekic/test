import Foundation
import SwiftData

@Model
final class Prompt {
    var id: UUID
    var name: String
    var shortcut: String
    var instructions: String
    var isFavorite: Bool

    @Relationship
    var tags: [Tag]

    @Relationship
    var category: Category?

    var createdAt: Date
    var updatedAt: Date

    init(
        name: String,
        shortcut: String = "",
        instructions: String = "",
        category: Category? = nil,
        tags: [Tag] = []
    ) {
        self.id = UUID()
        self.name = name
        self.shortcut = shortcut
        self.instructions = instructions
        self.isFavorite = false
        self.tags = tags
        self.category = category
        self.createdAt = Date()
        self.updatedAt = Date()
    }

    /// Check if prompt matches a search query across all fields
    func matches(query: String) -> Bool {
        let lowercasedQuery = query.lowercased()
        return name.lowercased().contains(lowercasedQuery)
            || shortcut.lowercased().contains(lowercasedQuery)
            || instructions.lowercased().contains(lowercasedQuery)
            || tags.contains(where: { $0.name.lowercased().contains(lowercasedQuery) })
            || (category?.name.lowercased().contains(lowercasedQuery) ?? false)
    }
}
