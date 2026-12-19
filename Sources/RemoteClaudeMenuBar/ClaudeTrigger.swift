import AppKit

/// The session event stream reports right Command even when HID polling does not.
/// Observe only. Claude owns recording, cancellation and native keyboard input.
@MainActor
final class ClaudeTrigger {
    private var monitor: Any?
    private var held = false
    private var interrupted = false

    func start(onDown: @escaping () -> Void, onUp: @escaping () -> Void, onCancel: @escaping () -> Void) -> Bool {
        stop()
        monitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.flagsChanged, .keyDown, .leftMouseDown, .rightMouseDown, .otherMouseDown]
        ) { [weak self] event in
            guard let self else { return }
            if event.type == .flagsChanged && event.keyCode == 54 {
                let flags = event.modifierFlags.intersection([.command, .control, .option, .shift, .function])
                if flags == .command && !held {
                    held = true
                    interrupted = false
                    onDown()
                } else if held && !flags.contains(.command) {
                    held = false
                    if !interrupted && flags.isEmpty { onUp() } else { onCancel() }
                } else {
                    interrupted = true
                    onCancel()
                }
            } else {
                interrupted = true
                onCancel()
            }
        }
        return monitor != nil
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        held = false
        interrupted = false
    }
}
