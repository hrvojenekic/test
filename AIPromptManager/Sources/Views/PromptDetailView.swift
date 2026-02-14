import SwiftUI
import SwiftData

struct PromptDetailView: View {
    @Bindable var prompt: Prompt
    var onEdit: () -> Void
    var onUse: () -> Void

    @Environment(\.modelContext) private var modelContext

    private let tagColors: [String: Color] = [
        "blue": .blue, "green": .green, "purple": .purple,
        "orange": .orange, "red": .red, "yellow": .yellow,
        "pink": .pink, "teal": .teal
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                header

                Divider()

                // Metadata
                metadataSection

                Divider()

                // Instructions
                instructionsSection

                Divider()

                // Tags
                tagsSection
            }
            .padding(24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(nsColor: .controlBackgroundColor))
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text(prompt.name)
                    .font(.title)
                    .fontWeight(.bold)

                if let category = prompt.category {
                    HStack(spacing: 4) {
                        Image(systemName: category.icon)
                            .font(.caption)
                        if let parent = category.parentCategory {
                            Text(parent.name)
                            Image(systemName: "chevron.right")
                                .font(.caption2)
                        }
                        Text(category.name)
                    }
                    .font(.callout)
                    .foregroundStyle(.secondary)
                }
            }

            Spacer()

            HStack(spacing: 8) {
                Button {
                    prompt.isFavorite.toggle()
                    try? modelContext.save()
                } label: {
                    Image(systemName: prompt.isFavorite ? "star.fill" : "star")
                        .foregroundStyle(prompt.isFavorite ? .yellow : .secondary)
                }
                .buttonStyle(.plain)
                .help(prompt.isFavorite ? "Remove from favorites" : "Add to favorites")

                Button("Edit", action: onEdit)
                    .buttonStyle(.bordered)

                Button(action: onUse) {
                    Label("Use Prompt", systemImage: "doc.on.clipboard")
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.return, modifiers: .command)
            }
        }
    }

    // MARK: - Metadata

    private var metadataSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !prompt.shortcut.isEmpty {
                HStack(spacing: 8) {
                    Label("Shortcut", systemImage: "bolt.fill")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .frame(width: 120, alignment: .leading)

                    Text(prompt.shortcut)
                        .font(.body.monospaced())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.blue.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }

            HStack(spacing: 8) {
                Label("Created", systemImage: "calendar")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .frame(width: 120, alignment: .leading)

                Text(prompt.createdAt, style: .date)
                    .font(.callout)
            }

            HStack(spacing: 8) {
                Label("Modified", systemImage: "clock")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .frame(width: 120, alignment: .leading)

                Text(prompt.updatedAt, style: .relative)
                    .font(.callout)
                    + Text(" ago")
                    .font(.callout)
            }
        }
    }

    // MARK: - Instructions

    private var instructionsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Instructions", systemImage: "text.alignleft")
                    .font(.headline)

                Spacer()

                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(prompt.instructions, forType: .string)
                } label: {
                    Label("Copy", systemImage: "doc.on.doc")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            Text(prompt.instructions)
                .font(.body)
                .textSelection(.enabled)
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(nsColor: .textBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(Color(nsColor: .separatorColor), lineWidth: 1)
                )
        }
    }

    // MARK: - Tags

    private var tagsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Tags", systemImage: "tag")
                .font(.headline)

            if prompt.tags.isEmpty {
                Text("No tags")
                    .font(.callout)
                    .foregroundStyle(.tertiary)
            } else {
                FlowLayout(spacing: 6) {
                    ForEach(prompt.tags) { tag in
                        HStack(spacing: 4) {
                            Circle()
                                .fill(tagColors[tag.color] ?? .gray)
                                .frame(width: 8, height: 8)
                            Text(tag.name)
                        }
                        .font(.callout)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            (tagColors[tag.color] ?? .gray).opacity(0.12)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                }
            }
        }
    }
}

// MARK: - Flow Layout

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrange(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y), proposal: .unspecified)
        }
    }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (positions: [CGPoint], size: CGSize) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0
        var maxX: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)

            if currentX + size.width > maxWidth, currentX > 0 {
                currentX = 0
                currentY += lineHeight + spacing
                lineHeight = 0
            }

            positions.append(CGPoint(x: currentX, y: currentY))
            lineHeight = max(lineHeight, size.height)
            currentX += size.width + spacing
            maxX = max(maxX, currentX)
        }

        return (positions, CGSize(width: maxX, height: currentY + lineHeight))
    }
}
