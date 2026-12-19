# Privacy

Remote Claude runs locally. It has no analytics, network client, account or audio capture. Claude Desktop handles the microphone and its own processing under [Anthropic’s Quick write data practices](https://support.claude.com/en/articles/18981055-use-quick-write-in-claude-desktop).

The app passively checks right Command and competing input without recording keystrokes. It checks the focused shared screen through Accessibility. During a matching shortcut it reads up to 16 KiB appended to `~/Library/Logs/Claude/swift.log` to look for a speech-session stop marker. It does not store those lines or access Claude conversations.

The app reads the new clipboard text and uses a private temporary directory to transfer it to its copy helper. Normal completion, cancellation and errors clean up the directory. A crash can leave a temporary file. Text remains on the clipboard and can be shared by macOS. A session marker cannot identify the clipboard writer. Avoid other copies during dictation.

The helper uses System Events to send Command-V to Screen Sharing. It cannot inspect the remote text field or confirm insertion. Clipboard sharing is controlled by macOS. Status logs under `~/Library/Logs/RemoteClaude` omit transcript text and rotate after 1 MiB. Startup state and a lock file live under `~/Library/Application Support/RemoteClaude`.
