# Proposal

## Why

Manage the Mac app over a remote shell without needing access to its window, especially to retrieve the running web service's access code.

## What Changes

- Provide a companion CLI for version, authentication, statistics, sessions, and updates for both the app and CLI.
- Collect bounded session and activity statistics from authenticated browser sessions.
- Expose running state securely to the local account and package the CLI with releases.

## Capabilities

### New Capabilities
- `companion-cli`: Local-account command-line administration and observability of the Mac app.

### Modified Capabilities

None.

## Impact

The Mac app, web interface, release packaging, and local user data are affected. Existing users need to update and restart the Mac app before new runtime information is available.
