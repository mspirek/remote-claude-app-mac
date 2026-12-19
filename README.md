# Remote Claude

Dictate into a Mac over **Apple Screen Sharing** using [Claude Desktop Quick write](https://support.claude.com/en/articles/18981055-use-quick-write-in-claude-desktop) on your local Mac. When Claude says “Copied” over a shared desktop, Remote Claude checks for the new text and sends one paste to that session.

This is an independent MIT-licensed utility. It runs on the local Mac. Nothing needs installing on the remote Mac.

## Install from source

Use macOS 26 or later, Xcode with Swift 6.2 or later, and Claude Desktop with Quick write available. Turn on clipboard sharing in Apple Screen Sharing. In Claude Desktop, enable **Quick write → Dictate anywhere** and assign **Right Command** to Dictate. Only use this helper where Claude copies the result without pasting it.

Clone the project and run the commands in its root folder. The source scan requires ripgrep.

```sh
make test-fixtures privacy-scan
make setup-local-signing
REMOTE_CLAUDE_ENABLE_STARTUP=1 make install-local
```

The signing step creates and trusts a local code-signing certificate. To use your own signing identity, skip that step and set `REMOTE_CLAUDE_CODESIGN_IDENTITY` to its name before installing. Both apps install together in `~/Applications`. Omit the startup flag on a first install for manual launch.

Choose **RC → Check Input Permissions**. Allow Remote Claude to control System Events. Then open **System Settings → Privacy & Security**.

- On macOS 27.3, open **System & App Protection Override**, click **+**, select **Remote Claude**, then **Choose Apps → Screen Sharing**. Use the limited grant. See [Apple’s guide to app-specific access](https://support.apple.com/en-us/149699).
- On earlier systems, enable **Remote Claude** under **Accessibility** or the equivalent device control pane.

If prompted, allow the background item under **General → Login Items**. Recheck permissions after approval and test a real dictation. A successful permission check alone does not verify keyboard event delivery.

## Dictate

1. Focus a blank TextEdit document inside the shared desktop.
2. Hold **right Command** for at least half a second, speak, and release.
3. Wait for the sentence to appear before typing, clicking or starting another dictation. Check the document before using Command-V manually.

The **RC** menu lets you pause, check permissions, open the operational log and control startup. Opening Remote Claude again shows its menu. With startup enabled the app launches at login and restarts after a crash. Quit stops the current session until you reopen the app or log in again.

## Limits

The helper depends on a local Claude session log marker and one plain-text clipboard change. A Claude update could change either signal. Another app copying text in the same interval could be mistaken for dictation. Avoid concurrent clipboard writers. A different window inside the remote Mac is invisible to the helper. Pause it if Claude ever starts pasting directly.

To uninstall, disable **Launch at Login & Recover After Failure**, quit if still running, then move **Remote Claude** and **Remote Claude Copy Donor** to Trash. This leaves Claude Desktop and its configuration alone.

Read [Privacy](PRIVACY.md), [Verification](docs/VERIFICATION.md), [Architecture](docs/ARCHITECTURE.md) and [Provenance](NOTICE.md). This is a source-build alpha with no notarized binary release.
