# Remote photo curation

## Purpose

Let an iPad user curate a Mac Photos library and create posts while retaining the native Mac workflow.

## ADDED Requirements

### Requirement: Private Mac-hosted access
The application SHALL provide an iPad-compatible web interface served from the running Mac app for use over the user's private Tailscale network.

#### Scenario: Service reachable
- **WHEN** the user opens the service from the iPad
- **THEN** the interface displays its connection status and curation controls

### Requirement: Connection status
The web interface SHALL check backend health and indicate when the backend is unavailable, with an option to retry.

#### Scenario: Service stops after page load
- **WHEN** the backend stops responding
- **THEN** the interface shows that the service is unavailable and offers a retry

#### Scenario: Initial navigation fails
- **WHEN** the backend is unavailable before the page loads
- **THEN** the browser may display its own connection error

### Requirement: Browse events
The user SHALL select a date range and browse photos grouped using the existing Mac curation rules.

#### Scenario: Date range is scanned
- **WHEN** the user requests a valid range and Photos access is authorized
- **THEN** the interface displays the resulting events and their photo thumbnails

### Requirement: Create shared drafts
The user SHALL be able to select event photos and create an editable post draft stored with native app drafts.

#### Scenario: Draft is created
- **WHEN** the user creates a draft from selected photos for a configured blog
- **THEN** the draft persists and can be opened in the native app

#### Scenario: No photos selected
- **WHEN** the user tries to create a draft without a selection
- **THEN** the interface reports the problem and creates no draft

### Requirement: Edit a post on iPad
The web interface SHALL allow the user to edit and save a draft's title and Markdown body, and reopen shared drafts.

#### Scenario: Resume on either interface
- **WHEN** a user saves a draft on the iPad
- **THEN** the saved content is available in the native editor

### Requirement: Prevent lost concurrent edits
The application SHALL reject a stale draft update when another editor has changed the same draft since it was loaded.

#### Scenario: Conflicting updates
- **WHEN** the web editor saves an out-of-date draft
- **THEN** it reports the conflict and preserves the user's unsaved text

### Requirement: Preserve native workflow
The existing native curation and post editor workflows SHALL remain available.

#### Scenario: Native curation
- **WHEN** the user uses the native application
- **THEN** existing photo curation and post editing remain usable
