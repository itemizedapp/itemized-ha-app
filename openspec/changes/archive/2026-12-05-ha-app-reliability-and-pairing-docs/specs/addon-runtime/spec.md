## ADDED Requirements

### Requirement: Consistent cold backups for SQLite WAL
The App definition SHALL configure `backup: cold` so Home Assistant Supervisor stops the App before archiving `/data` and restarts it afterward, preventing torn SQLite WAL/SHM snapshots.

#### Scenario: Backup pauses the App cleanly
- **WHEN** Home Assistant creates a full or partial backup that includes the Itemized App
- **THEN** Supervisor stops the App via `SIGTERM`, archives `/data/itemized.db` in a quiescent state without concurrent WAL writes, and restarts the App afterward
