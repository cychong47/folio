# Companion CLI

## Purpose

Provide local-account command-line access to app administration and remote-session statistics.

## ADDED Requirements

### Requirement: Access code retrieval
The CLI SHALL retrieve the current remote access code only for the local account while the service is running.

#### Scenario: Service unavailable
- **WHEN** the service is stopped or the app has exited
- **THEN** the command reports that no current code is available

### Requirement: Version reporting
The CLI SHALL report its own version and the installed Mac app version.

#### Scenario: Versions requested
- **WHEN** the user requests version information
- **THEN** both versions or an explicit unavailable state are displayed

### Requirement: App and CLI updates
The CLI SHALL support updating itself and the installed Mac app from official releases, reporting failures without silently losing the existing installation.

#### Scenario: Update fails
- **WHEN** download, verification, or installation fails
- **THEN** the existing app remains available or is restored and the CLI reports the error

### Requirement: Runtime statistics
The CLI SHALL display saved draft count, current scan event and photo counts, and successful scans and created drafts since the service started.

#### Scenario: Statistics requested
- **WHEN** the app is running
- **THEN** the CLI displays available counts and their scope

### Requirement: Remote sessions
The app SHALL count authenticated browser-tab sessions and report session start, last activity, duration, and active status without recording photo content.

#### Scenario: Session times out
- **WHEN** a browser tab has not sent a heartbeat within the inactivity window
- **THEN** the session is reported as inactive and its duration ends at its last heartbeat
