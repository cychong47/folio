# Proposal

## Why

Create photo-based posts from an iPad while the MacBook and its Photos library remain at home, without replacing the native application.

## What Changes

- Add a Mac-hosted, iPad-friendly web interface for photo event curation and draft creation.
- Reuse the existing photo ingestion, event clustering, export, and native draft storage.
- Report service availability and support private access through Tailscale.

## Capabilities

### New Capabilities
- `remote-photo-curation`: Browse photo events, select photos, and create shared post drafts through a Mac-hosted interface.

### Modified Capabilities

None.

## Impact

The native macOS app hosts a web server while running. Its existing Photos permission and local Hugo profile remain in use. The web interface is designed for a trusted private Tailscale network.
