# Architecture

The menu app owns an advisory lock. Its optional user agent uses SMAppService with launch at login and recovery after unsuccessful exits. Sleep and session changes cancel pending work. The listener rechecks Accessibility and rearms when granted.

A passive event monitor observes right Command. At key-down the app requires a running Claude Desktop, an accessible Claude Swift log and a focused AXSharedScreen in Apple Screen Sharing. It captures the screen identifier, clipboard generation and log offset. The gate requires a hold of at least 500 ms, one new clipboard generation after release and a fresh session stop marker. It waits for 250 ms of stability within eight seconds of release. The full attempt expires after 130 seconds. Competing input cancels the attempt.

The sibling copy helper uses an offscreen text view to copy and return focus. Before sending Command-V the app verifies focus and exact clipboard text again. It never retries a paste or sends undo. The shared view identifies a connection, not a particular remote field.
