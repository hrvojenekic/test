import Foundation
import SwiftData

/// Populates the database with sample data on first launch
struct SampleDataService {
    static func createSampleDataIfNeeded(context: ModelContext) {
        // Check if data already exists
        let descriptor = FetchDescriptor<Category>()
        let existingCount = (try? context.fetchCount(descriptor)) ?? 0
        guard existingCount == 0 else { return }

        // Create tags
        let tagCoding = Tag(name: "Coding", color: "blue")
        let tagWriting = Tag(name: "Writing", color: "green")
        let tagAnalysis = Tag(name: "Analysis", color: "purple")
        let tagCreative = Tag(name: "Creative", color: "orange")

        [tagCoding, tagWriting, tagAnalysis, tagCreative].forEach { context.insert($0) }

        // Create categories
        let devCategory = Category(name: "Development", icon: "chevron.left.forwardslash.chevron.right", sortOrder: 0)
        context.insert(devCategory)

        let codingSubcat = Category(name: "Code Generation", icon: "curlybraces", sortOrder: 0, parent: devCategory)
        let reviewSubcat = Category(name: "Code Review", icon: "eye", sortOrder: 1, parent: devCategory)
        context.insert(codingSubcat)
        context.insert(reviewSubcat)
        devCategory.subcategories = [codingSubcat, reviewSubcat]

        let writingCategory = Category(name: "Writing", icon: "doc.text", sortOrder: 1)
        context.insert(writingCategory)

        let generalCategory = Category(name: "General", icon: "sparkles", sortOrder: 2)
        context.insert(generalCategory)

        // Create sample prompts
        let prompt1 = Prompt(
            name: "Swift Function Generator",
            shortcut: "swiftfunc",
            instructions: "Write a Swift function that {describe functionality}. Include proper error handling, documentation comments, and follow Swift naming conventions. The function should be production-ready.",
            category: codingSubcat,
            tags: [tagCoding]
        )

        let prompt2 = Prompt(
            name: "Code Review Assistant",
            shortcut: "review",
            instructions: "Review the following code for potential issues:\n\n{paste code here}\n\nPlease check for:\n1. Logic errors\n2. Performance issues\n3. Security vulnerabilities\n4. Code style and best practices\n5. Edge cases\n\nProvide specific suggestions for improvement.",
            category: reviewSubcat,
            tags: [tagCoding, tagAnalysis]
        )

        let prompt3 = Prompt(
            name: "Blog Post Writer",
            shortcut: "blog",
            instructions: "Write a blog post about {topic}. The post should be approximately {word count} words, written in a {tone: professional/casual/technical} tone. Include:\n- An engaging introduction\n- Clear section headings\n- Practical examples\n- A conclusion with a call to action",
            category: writingCategory,
            tags: [tagWriting, tagCreative]
        )

        [prompt1, prompt2, prompt3].forEach { context.insert($0) }

        try? context.save()
    }
}
