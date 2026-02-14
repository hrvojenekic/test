import AppKit
import Carbon.HIToolbox

/// Service that copies a prompt's instructions to the clipboard
/// and simulates Cmd+V to paste into the previously active application.
final class PasteService {
    static let shared = PasteService()

    private init() {}

    /// Copies text to the system clipboard and simulates a Cmd+V paste keystroke.
    /// The app is hidden first so the paste targets the previously active app.
    func pasteText(_ text: String) {
        // Copy to clipboard
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)

        // Hide our app so the previous app becomes active
        NSApplication.shared.hide(nil)

        // Small delay to allow the previous app to become active
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            self.simulatePaste()
        }
    }

    /// Simulates pressing Cmd+V using CGEvent
    private func simulatePaste() {
        let source = CGEventSource(stateID: .hidEventState)

        // Key code for 'V' is 9
        let keyDown = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(9), keyDown: true)
        let keyUp = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(9), keyDown: false)

        // Add Command modifier
        keyDown?.flags = .maskCommand
        keyUp?.flags = .maskCommand

        // Post events to the system
        keyDown?.post(tap: .cghidEventTap)
        keyUp?.post(tap: .cghidEventTap)
    }

    /// Checks if the app has Accessibility permissions
    static var hasAccessibilityPermission: Bool {
        AXIsProcessTrusted()
    }

    /// Prompts the user to grant Accessibility permissions
    static func requestAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
    }
}
