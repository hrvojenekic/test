# AI Prompt Manager

A native macOS desktop application for organizing, searching, and quickly pasting AI prompts into any application.

## Features

- **Prompt Management**: Create, edit, and organize prompts with name, shortcut, instructions, and tags
- **Categories & Subcategories**: Organize prompts in a hierarchical folder structure
- **Multi-Tag System**: Assign multiple color-coded tags to each prompt
- **Full-Text Search**: Search across all prompt fields (name, shortcut, instructions, tags, category)
- **Auto-Paste**: Select a prompt and it automatically pastes into the active application (like BetterTouchTool)
- **Menu Bar Access**: Quick access to prompts from the macOS menu bar
- **Favorites**: Mark frequently used prompts as favorites
- **Import/Export**: Back up and restore your prompt library as JSON
- **Native macOS**: Built with SwiftUI and SwiftData for a native macOS experience

## Requirements

- macOS 14.0 (Sonoma) or later
- Xcode 15.0 or later
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (for generating the Xcode project)

## Setup

### 1. Install XcodeGen (if not already installed)

```bash
brew install xcodegen
```

### 2. Generate the Xcode Project

```bash
cd AIPromptManager
xcodegen generate
```

This creates `AIPromptManager.xcodeproj` from the `project.yml` configuration.

### 3. Open in Xcode

```bash
open AIPromptManager.xcodeproj
```

### 4. Build and Run

- Select the `AIPromptManager` scheme
- Press **Cmd+R** to build and run

### Alternative: Manual Xcode Setup

If you prefer not to use XcodeGen:

1. Open Xcode → File → New → Project → macOS → App
2. Product Name: `AIPromptManager`
3. Interface: **SwiftUI**, Language: **Swift**, Storage: **SwiftData**
4. Deployment Target: **macOS 14.0**
5. Drag all files from `Sources/` into the project
6. Add `Resources/Info.plist` as the Info.plist
7. Add `Resources/AIPromptManager.entitlements` as the entitlements file
8. Add the `Assets.xcassets` from `Resources/`
9. Disable App Sandbox in Signing & Capabilities (required for auto-paste)

## Accessibility Permission

The auto-paste feature requires **Accessibility permission**:

1. On first launch, click "Enable" on the permission banner
2. Or go to **System Settings → Privacy & Security → Accessibility**
3. Add **AI Prompt Manager** to the allowed apps list

Without this permission, prompts will be copied to the clipboard but won't auto-paste.

## Usage

### Creating Prompts

1. Click **+** in the sidebar or press **Cmd+N**
2. Fill in the name, shortcut, instructions, and select tags/category
3. Click **Create Prompt**

### Using Prompts (Auto-Paste)

1. Select a prompt from the list
2. Click **Use Prompt** (or press **Cmd+Return**)
3. The app hides, and the prompt is automatically pasted into the previously active application

### Quick Access via Menu Bar

- Click the 💬 icon in the menu bar
- Search for a prompt
- Click on it to auto-paste

### Searching

- Use the search bar in the sidebar (**Cmd+F**)
- Searches across name, shortcut, instructions, tags, and categories
- Use `tag:TagName` syntax to filter by specific tag

### Categories

- Create categories with **Cmd+Shift+N**
- Right-click a category to add subcategories
- Drag prompts between categories

### Import/Export

- Go to **Settings → Data** (Cmd+,)
- Export all data as JSON
- Import from a previously exported JSON file

## Project Structure

```
AIPromptManager/
├── project.yml                          # XcodeGen configuration
├── Sources/
│   ├── AIPromptManagerApp.swift         # App entry point
│   ├── Models/
│   │   ├── Prompt.swift                 # Prompt data model
│   │   ├── Category.swift               # Category data model
│   │   └── Tag.swift                    # Tag data model
│   ├── Views/
│   │   ├── ContentView.swift            # Main container view
│   │   ├── SidebarView.swift            # Category navigation sidebar
│   │   ├── PromptListView.swift         # Prompt list with search & sort
│   │   ├── PromptDetailView.swift       # Prompt detail & preview
│   │   ├── PromptEditorView.swift       # Create/edit prompt form
│   │   ├── CategoryEditorView.swift     # Create/edit category form
│   │   ├── MenuBarView.swift            # Menu bar quick-access panel
│   │   └── SettingsView.swift           # App settings
│   └── Services/
│       ├── PasteService.swift           # Auto-paste via clipboard + CGEvent
│       ├── SampleDataService.swift      # First-launch sample data
│       └── ImportExportService.swift     # JSON import/export
└── Resources/
    ├── Info.plist
    ├── AIPromptManager.entitlements
    └── Assets.xcassets/
```
