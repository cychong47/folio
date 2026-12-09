# Design

## Context

The existing service generates an in-memory code and exposes no local administrative interface. The Mac app may be remotely managed over an authenticated shell.

## Goals / Non-Goals

**Goals:** Give the same macOS account a secure local CLI; support unattended app updates and report observable session activity.

**Non-Goals:** Exposing administrative credentials via HTTP, counting unique people, reconstructing historical activity, or retrieving the code from an older running app.

## Decisions

- A private local runtime state channel allows the app and CLI to communicate without adding an unauthenticated HTTP endpoint. It must be restricted to the owner and removed or invalidated when stopped.
- Authenticated browser tabs send an opaque session ID and heartbeats; expired sessions are retained only within the current service lifetime. Duration is an estimate bounded by the last heartbeat.
- Release updates must download the official artifact, validate its identity and preserve a rollback copy until replacement succeeds.
- Version and status output distinguish the CLI build from the running or installed app.

## Risks / Trade-offs

- Runtime counters and sessions reset on service restart. Browser sleep and network loss may make activity estimates imprecise.
- Initial installation of the CLI-capable app requires a Mac app update and restart; old versions cannot expose the current in-memory code.
