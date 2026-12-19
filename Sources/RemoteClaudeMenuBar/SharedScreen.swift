import AppKit

/// Screen Sharing can host multiple connections in one process.
@MainActor
struct SharedScreen {
    let app: NSRunningApplication
    private let identifier: String

    init?() {
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.bundleIdentifier == "com.apple.ScreenSharing",
              let identifier = Self.focusedScreenID(app) else { return nil }
        self.app = app
        self.identifier = identifier
    }

    var isFocused: Bool {
        !app.isTerminated && NSWorkspace.shared.frontmostApplication?.processIdentifier == app.processIdentifier
            && Self.focusedScreenID(app) == identifier
    }

    private static func focusedScreenID(_ app: NSRunningApplication) -> String? {
        let application = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(application, 0.2)
        var element: CFTypeRef?
        guard AXUIElementCopyAttributeValue(application, kAXFocusedUIElementAttribute as CFString, &element) == .success,
              let element, CFGetTypeID(element) == AXUIElementGetTypeID() else { return nil }
        let view = element as! AXUIElement
        var role: CFTypeRef?
        var identifier: CFTypeRef?
        guard AXUIElementCopyAttributeValue(view, kAXRoleAttribute as CFString, &role) == .success,
              role as? String == "AXSharedScreen",
              AXUIElementCopyAttributeValue(view, kAXIdentifierAttribute as CFString, &identifier) == .success,
              let id = identifier as? String, !id.isEmpty else { return nil }
        return id
    }
}
