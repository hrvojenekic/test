import Foundation
import SwiftData

@Model
final class Tag {
    var id: UUID
    var name: String
    var color: String

    @Relationship(inverse: \Prompt.tags)
    var prompts: [Prompt]

    var createdAt: Date

    init(name: String, color: String = "blue") {
        self.id = UUID()
        self.name = name
        self.color = color
        self.prompts = []
        self.createdAt = Date()
    }
}
