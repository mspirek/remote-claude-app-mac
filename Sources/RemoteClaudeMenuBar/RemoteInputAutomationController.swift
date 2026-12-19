import AppKit
import Foundation

struct RemoteInputAutomationResult {
    let didRun: Bool
    let detail: String
}

@MainActor
final class RemoteInputAutomationController {
    func pasteIntoScreenSharing(
        screen: SharedScreen, expectedText: String
    ) async throws -> RemoteInputAutomationResult {
        // Allow queued sleep/session/cancellation notifications to run before keys.
        await Task.yield()
        try Task.checkCancellation()
        guard screen.isFocused else {
            return RemoteInputAutomationResult(didRun: false, detail: "skipped: Screen Sharing is no longer frontmost; no keys sent")
        }
        guard NSPasteboard.general.string(forType: .string) == expectedText else {
            return RemoteInputAutomationResult(didRun: false, detail: "skipped: shared screen or clipboard changed")
        }
        // Donor already returned focus. Do not steal it back from a user-selected app.
        do {
            try SystemEventsAutomation.sendPaste()
            return RemoteInputAutomationResult(didRun: true, detail: "focusReady=true; sent command-v to Screen Sharing pid=\(screen.app.processIdentifier)")
        } catch {
            return RemoteInputAutomationResult(didRun: false, detail: String(describing: error))
        }
    }
}
