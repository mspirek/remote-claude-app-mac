import ApplicationServices
import Foundation

enum AccessibilityPermission {
    static func isTrusted(prompt: Bool) -> Bool {
        var options: [String: Any] = ["AXTrustedCheckOptionPrompt": prompt]
        if #available(macOS 27.3, *) {
            // The 27.3 SDK constant has this value. Keep source compatibility
            // with Swift 6.2 toolchains whose headers predate the new option.
            options["AXTrustedCheckOptionTargetBundleIdentifier"] = "com.apple.ScreenSharing"
        }
        return AXIsProcessTrustedWithOptions(options as CFDictionary)
    }

    static var guidance: String {
        if #available(macOS 27.3, *) { return "Allow Remote Claude to control Screen Sharing" }
        return "Enable Accessibility for Remote Claude"
    }
}
