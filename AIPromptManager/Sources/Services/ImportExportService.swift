import Foundation
import SwiftData

/// Handles exporting and importing prompts as JSON
struct ImportExportService {

    // MARK: - Export Models

    struct ExportData: Codable {
        let version: Int
        let exportDate: Date
        let categories: [ExportCategory]
        let tags: [ExportTag]
        let prompts: [ExportPrompt]
    }

    struct ExportCategory: Codable {
        let id: String
        let name: String
        let icon: String
        let sortOrder: Int
        let parentID: String?
    }

    struct ExportTag: Codable {
        let id: String
        let name: String
        let color: String
    }

    struct ExportPrompt: Codable {
        let id: String
        let name: String
        let shortcut: String
        let instructions: String
        let isFavorite: Bool
        let categoryID: String?
        let tagIDs: [String]
        let createdAt: Date
        let updatedAt: Date
    }

    // MARK: - Export

    static func exportToJSON(context: ModelContext) throws -> Data {
        let categories = try context.fetch(FetchDescriptor<Category>())
        let tags = try context.fetch(FetchDescriptor<Tag>())
        let prompts = try context.fetch(FetchDescriptor<Prompt>())

        let exportData = ExportData(
            version: 1,
            exportDate: Date(),
            categories: categories.map { cat in
                ExportCategory(
                    id: cat.id.uuidString,
                    name: cat.name,
                    icon: cat.icon,
                    sortOrder: cat.sortOrder,
                    parentID: cat.parentCategory?.id.uuidString
                )
            },
            tags: tags.map { tag in
                ExportTag(
                    id: tag.id.uuidString,
                    name: tag.name,
                    color: tag.color
                )
            },
            prompts: prompts.map { prompt in
                ExportPrompt(
                    id: prompt.id.uuidString,
                    name: prompt.name,
                    shortcut: prompt.shortcut,
                    instructions: prompt.instructions,
                    isFavorite: prompt.isFavorite,
                    categoryID: prompt.category?.id.uuidString,
                    tagIDs: prompt.tags.map { $0.id.uuidString },
                    createdAt: prompt.createdAt,
                    updatedAt: prompt.updatedAt
                )
            }
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(exportData)
    }

    // MARK: - Import

    static func importFromJSON(data: Data, context: ModelContext) throws {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let exportData = try decoder.decode(ExportData.self, from: data)

        // Create tags
        var tagMap: [String: Tag] = [:]
        for exportTag in exportData.tags {
            let tag = Tag(name: exportTag.name, color: exportTag.color)
            if let uuid = UUID(uuidString: exportTag.id) {
                tag.id = uuid
            }
            context.insert(tag)
            tagMap[exportTag.id] = tag
        }

        // Create categories (top-level first, then subcategories)
        var categoryMap: [String: Category] = [:]
        let topLevel = exportData.categories.filter { $0.parentID == nil }
        let subcategories = exportData.categories.filter { $0.parentID != nil }

        for exportCat in topLevel {
            let category = Category(name: exportCat.name, icon: exportCat.icon, sortOrder: exportCat.sortOrder)
            if let uuid = UUID(uuidString: exportCat.id) {
                category.id = uuid
            }
            context.insert(category)
            categoryMap[exportCat.id] = category
        }

        for exportCat in subcategories {
            let parent = exportCat.parentID.flatMap { categoryMap[$0] }
            let category = Category(name: exportCat.name, icon: exportCat.icon, sortOrder: exportCat.sortOrder, parent: parent)
            if let uuid = UUID(uuidString: exportCat.id) {
                category.id = uuid
            }
            context.insert(category)
            parent?.subcategories.append(category)
            categoryMap[exportCat.id] = category
        }

        // Create prompts
        for exportPrompt in exportData.prompts {
            let category = exportPrompt.categoryID.flatMap { categoryMap[$0] }
            let tags = exportPrompt.tagIDs.compactMap { tagMap[$0] }
            let prompt = Prompt(
                name: exportPrompt.name,
                shortcut: exportPrompt.shortcut,
                instructions: exportPrompt.instructions,
                category: category,
                tags: tags
            )
            if let uuid = UUID(uuidString: exportPrompt.id) {
                prompt.id = uuid
            }
            prompt.isFavorite = exportPrompt.isFavorite
            prompt.createdAt = exportPrompt.createdAt
            prompt.updatedAt = exportPrompt.updatedAt
            context.insert(prompt)
        }

        try context.save()
    }
}
