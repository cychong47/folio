# Tasks

## 1. Local administration

- [x] 1.1 Implement a private local runtime channel and test permissions, stale state and code retrieval.
- [x] 1.2 Implement CLI commands for app and CLI versions and current access code; test running and stopped behavior.
- [x] 1.3 Package the CLI with releases and document installation and usage; verify the release archive.

## 2. Statistics and sessions

- [x] 2.1 Track scan, draft and current-library counts and test their scope and reset behavior.
- [x] 2.2 Track authenticated browser-tab sessions and heartbeat timeouts; test concurrent and expired sessions.
- [x] 2.3 Expose counts and session details in the CLI and test output without exposing photo content.

## 3. App updates

- [x] 3.1 Implement official-release app update with validation, rollback and restart; test success and failure paths.
- [x] 3.4 Implement official-release CLI self-update with validation and rollback; test success and failure paths.
- [x] 3.2 Preserve enabled remote-service state across app restart and verify the CLI can obtain the new code.
- [x] 3.3 Update release history, features, usage and app version; regenerate and validate the Xcode project.

## 4. Integration

- [x] 4.1 Run CLI and native tests and validate the OpenSpec change.

## Workflow follow-up

- Commit and push the completed changes in one commit.
