import SwiftUI
import SwiftData

struct ContentView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Category.sortOrder) private var categories: [Category]

    var body: some View {
        NavigationSplitView {
            SidebarView()
        } detail: {
            PromptListView()
        }
        .searchable(
            text: $appState.searchText,
            placement: .sidebar,
            prompt: "Search prompts..."
        )
        .navigationTitle("AI Prompt Manager")
        .sheet(isPresented: $appState.showNewPromptSheet) {
            PromptEditorView(mode: .create)
        }
        .sheet(isPresented: $appState.showNewCategorySheet) {
            CategoryEditorView(mode: .create)
        }
        .onAppear {
            SampleDataService.createSampleDataIfNeeded(context: modelContext)
        }
        .accessibilityPermissionBanner()
    }
}

// MARK: - Accessibility Permission Banner

struct AccessibilityPermissionBanner: ViewModifier {
    @State private var showBanner = false

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if showBanner {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.yellow)
                        Text("Accessibility permission required for auto-paste. Click to enable.")
                            .font(.callout)
                        Spacer()
                        Button("Enable") {
                            PasteService.requestAccessibilityPermission()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        Button {
                            withAnimation { showBanner = false }
                        } label: {
                            Image(systemName: "xmark")
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(12)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .padding()
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .onAppear {
                showBanner = !PasteService.hasAccessibilityPermission
            }
    }
}

extension View {
    func accessibilityPermissionBanner() -> some View {
        modifier(AccessibilityPermissionBanner())
    }
}
