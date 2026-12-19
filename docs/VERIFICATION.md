# Verification

December 19, 2026. On macOS 27.3 with Claude Desktop 19.46022.0, the original copy-only path produced a single plain-text write after right Command release. A replay through the shared copy mechanism inserted one sentence in remote TextEdit. A subsequent physical dictation on the combined prototype produced a new Claude marker, one confirmed copy and one paste command. Sending a command alone cannot establish the remote text.

[GitHub Actions 50547985674](https://github.com/mspirek/remote-claude-app-mac/actions/runs/50547985674) passed the first standalone build on macOS 26. Duplicate launch retained one managed process on macOS 27.3. The standalone build passed local fixtures and strict signature checks on both bundles. Its login service registered and ran. Fixtures cover duplicate process exclusion, cancellation, short holds, stale, early and competing writes, missing confirmation, timeout and single delivery.

## Native acceptance

On December 19, 2026, the operator confirmed that right Command dictation reached remote TextEdit through Apple Screen Sharing on the standalone build at `8af6bbf`. The running helper picked up the permission change automatically. Its checks passed for Screen Sharing, System Events and keyboard access. One speech session ended, followed by one confirmed copy and one paste command. [GitHub Actions 50548234911](https://github.com/mspirek/remote-claude-app-mac/actions/runs/50548234911) passed on the same revision.

## Remaining native checks

Repeat the test with sequential dictations. Check local dictation, manual Command-V and cancellation when switching sessions or typing. Deliberate Quit, reopening, crash recovery, sleep, a real login and remote use on macOS 26 remain unverified on the standalone build.
