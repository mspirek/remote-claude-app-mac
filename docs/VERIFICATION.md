# Verification

December 19, 2026. On macOS 27.3 with Claude Desktop 19.46022.0, the original copy-only path produced a single plain-text write after right Command release. A replay through the shared copy mechanism inserted one sentence in remote TextEdit. A subsequent physical dictation on the combined prototype produced a new Claude marker, one confirmed copy and one paste command. Sending a command alone cannot establish the remote text.

[GitHub Actions 50547985674](https://github.com/mspirek/remote-claude-app-mac/actions/runs/50547985674) passed the first standalone build on macOS 26. Duplicate launch retained one managed process on macOS 27.3. The standalone build passed local fixtures and strict signature checks on both bundles. Its login service registered and ran. Fixtures cover duplicate process exclusion, cancellation, short holds, stale, early and competing writes, missing confirmation, timeout and single delivery.

## Native acceptance

After enabling permissions, verify one right Command dictation into a blank remote document and count the actual sentences. Repeat sequentially. Check a local dictation and manual Command-V separately. Switching sessions or typing before delivery should cancel. Test deliberate Quit, re-opening, crash recovery, sleep and a real login. Treat remote content, compatibility on macOS 26 and hardware lifecycle checks as unverified until observed on this standalone build.
