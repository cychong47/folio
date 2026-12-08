# Design

## Context

CurationStore already performs PhotoKit ingestion, clustering and export; PostDraftStore persists editor drafts. The native app owns Photos permission and blog configuration.

## Goals / Non-Goals

**Goals:** Reuse the Mac's curation behavior and share created drafts with the native app. Offer a touch-oriented browser interface reachable over Tailscale.

**Non-Goals:** Public internet hosting, a standalone cloud backend, offline operation, and remote publishing in this first version.

## Decisions

- Run the web service in the native app process, reusing its authorization, settings and draft store. A separate daemon would complicate permissions and lifecycle.
- Protect access with an application secret in addition to the private network. Do not expose Photos or post operations anonymously on the local network.
- Use a dedicated CurationStore for web sessions so scanning or selecting in the browser does not disturb the native view.
- Write drafts through the same in-memory PostDraftStore instance as the native interface. Export selected photos using the existing profile rules.
- Expose draft listing, editing and optimistic revision checks for the iPad editor; mutations to the same draft must not silently overwrite a newer change.
- Serve thumbnails rather than original images for browsing. The browser checks a health endpoint and handles disconnection after page load.

## Risks / Trade-offs

- The app must be open and authorized for Photos; a background service is deferred.
- Multiple browser sessions can interfere if they share curation state; serialize operations and explicitly limit the initial service to one curation session.
- A cached page can report service loss only after it has loaded at least once.

## Migration Plan

Enable the service explicitly from the Mac and connect over Tailscale. Existing native settings and drafts remain in place. Disable the service to roll back remote access.
