# Cloud-backed migration: audit and staged decision (#171)

Status: proposal for maintainer review. No production behavior, Firestore rules,
Firebase project, billing, or local deletion is changed by this document.

## Current architecture observed in `main`

- Firebase project `forza-6cd98` uses Firestore Standard `(default)` in
  `us-east1`. Authentication uses Google. Auth creates/updates a private
  `users/{uid}` identity document; this is not proof that personal data synced.
- Drift/SQLite is the local-first source used by UI and training flows. Cloud
  copy is opt-in after account sign-in and explicit consent. A one-time backup
  is stored as `users/{uid}/sync/current` plus snapshot chunks. The uploader
  reads a complete backup when data changes; the manifest is the visible
  snapshot pointer.
- On account changes, data is partitioned locally by UID. A prior common
  baseline is used to merge snapshots. Existing documented conflict behavior
  favors local edits for matching values and propagates deletions when the
  other side has not edited since the baseline. This is not yet the per-entity
  revision protocol requested by the issue.
- Firestore rules deny access by default and restrict existing profile and
  sync paths to the authenticated owner. They validate the current profile,
  manifest, and chunk shapes. Those rules do not yet define entity collections
  or prove the rules deployed in Firebase Console match this checkout.
- No durable domain outbox is present in the listed Drift schema. UI changes
  trigger snapshot upload listeners; the Firebase SDK/Drift baseline behavior
  must be reviewed before introducing another queue.

## Current data inventory

| Data | Current local source | Current backup / remote behavior | Sensitivity and lifecycle |
| --- | --- | --- | --- |
| Google identity | Firebase Auth; profile fields in `users/{uid}` | Profile syncs after sign-in; personal backup remains opt-in | Account identifiers; remote deletion/account deletion lifecycle needs explicit verified flow |
| Training plan, days, equipment, exclusions | Drift plan tables | Included in backup and uploaded only after cloud-sync consent | Personal preferences; retain across sessions and account recovery |
| Schedule, workout sessions, exercises, sets, active draft | Drift schedule/workout tables and `app_metadata` | Included in backup; active draft is in the snapshot | Personal activity/history; must preserve stable identity, session versions, and active-session recovery |
| Goals and body measurements | Drift tables | Included in backup | Body measurements are sensitive health-adjacent data; consent, retention, and deletion must be explicit |
| Appearance, app preferences, notification preferences, privacy settings | SharedPreferences/profile settings and appearance state | Exported in the backup, subject to the current backup consent | Account preference vs device/system permission must be split; OS permission is not transferable |
| Language | Locale repository / SharedPreferences | `languageCode` is exported/restored in the current backup | Preference; decide whether it is account-level or device-level |
| Nutrition profile, meal logs, hydration, private recipes, catalog favorites, review | Drift plus repositories; some settings use profile storage | `BackupRepository.exportJson(includeNutrition: true)` includes these fields; cloud upload strips them when nutrition consent is off | Allergies/restrictions and eating logs can be sensitive; separate consent and deletion behavior required. Current docs #142 need reconciliation with this code path |
| HealthKit / Health Connect records and selected record types | Dedicated Drift tables by owner scope | Not part of `BackupRepository` snapshot and not uploaded by this flow | Sensitive imported health data; keep local until a specific authorized, policy-reviewed transfer is approved |
| Packaged-food lookup cache | SharedPreferences cache, keyed by barcode, expires after 30 days | Not included in backup | Third-party catalog cache; device-local and disposable; meal snapshot retains only fields copied into the user's logged meal |
| Exercise/food catalog and animation assets | Versioned application assets | Not in personal backup or cloud snapshot | Public read-only app data; update through app release, not user sync |
| Cloud baseline, UID-local backup, sync state | Drift local technical tables and profile settings | Baselines are local conflict metadata; not intended as user-facing remote entities | Device/account synchronization machinery; reset only after verified transition, keep separate from domain records |
| Notification permission, OS schedule, provider tokens | Operating system / Firebase SDK | Not portable domain data | Device-specific authorization/credentials; re-establish per device and never copy tokens into domain records |

The inventory above is source-code inspection, not a verified export from
Firestore Console. `docs/09-auditoria-persistencia.md` and
`docs/nutrition/persistence-privacy-audit-142.md` contain older snapshots and
need reconciliation against this table before any release decision.

## Architecture decision proposal

Adopt the product direction already recorded in #171 only after its account,
legal, and migration gates are approved: authenticated Firestore state becomes
the confirmed remote canonical copy for eligible account data, while Drift
remains the immediate local read/write store and works offline. “Canonical”
means confirmed remote state after an acknowledged operation; pending local
changes must remain durable and visibly pending.

Do not replace the current snapshot implementation in one cutover. First
resolve the following choices in review:

1. Partition every field as account-shared, device-local, public catalog,
   health-restricted, or disposable cache. Resolve language, reminder settings,
   privacy settings, and nutrition consent ownership explicitly.
2. Choose one durable local outbox and one acknowledgment/revision protocol.
   A database write and its outbox record must commit atomically. Do not keep a
   second queue that can disagree with Drift or Firebase SDK pending writes.
3. Use stable entity IDs, schema version, monotonic entity revision, server
   acknowledgment time, and tombstones for deletions. Merge workout sessions
   and sets by stable IDs; never overwrite an entire history from a stale
   device. Resolve concurrent edits per entity, and surface conflicts when a
   safe deterministic rule is not available.
4. Download and validate the remote account state before generating onboarding
   defaults. Existing guests receive an explicit, reversible migration offer;
   rejection or network failure leaves their local data intact and exportable.
5. Keep the existing snapshot reader during a compatibility window. Migrate
   data idempotently, verify counts/references and a recoverable local export,
   then switch reads only after server acknowledgment. Delete old snapshots or
   remove local recovery paths only in a separately approved, verified phase.
6. Keep imported health records out of the cloud by default. Any proposed
   exception requires category-specific legal/policy review and a new explicit
   authorization flow; ordinary account sync consent is insufficient.
7. Use separate Firebase projects/emulators for tests. Do not change deployed
   rules, enable billing, change the production schema, or upload real user data
   as part of a code migration without the explicit release gate in #171.

### Candidate entity partition (not yet approved)

If entity-level documents are selected, use private, UID-scoped collections
with bounded documents, pagination, and indexes defined per access pattern.
Likely groups are `trainingPlans`, `scheduledSessions`, `workoutSessions`,
`personalGoals`, `bodyMeasurements`, `nutrition` and `accountPreferences`.
Related exercises/sets should be a bounded aggregate or child collection with
stable IDs and atomic revision rules. This naming is illustrative only; no
collection should be created until limits, query patterns, security rules,
costs, and migration compatibility are reviewed.

The current full-snapshot path performs reads proportional to snapshot chunks,
writes proportional to new chunks plus a manifest, and deletes for old chunks.
An entity model trades smaller updates for more per-entity operations and query
indexes. Estimate costs from measured records per user, update frequency, active
listeners, and recovery traffic; Firestore's daily free quota is not a spending
cap. No reliable dollar estimate can be made from the current repository alone.

## Migration gates

| Gate | Deliverable | Must pass before advancing |
| --- | --- | --- |
| 0. Design | This inventory and a reviewed ADR; #172 privacy/terms decision; data classification and cost model | Maintainer approval; no unreviewed sensitive-data transfer |
| 1. Protocol | Versioned entity/outbox contract, rules and emulator cases, conflict/tombstone model | Cross-UID and anonymous denial; retry/idempotency; current clients remain compatible |
| 2. Opt-in shadow | Copy selected eligible entities while local-first remains active | Realistic volume, offline restart, account switching, two-device conflict, deletion and rollback evidence |
| 3. Account migration | Explicit guest migration and existing snapshot migration | Count/reference reconciliation, no duplicate sessions, user can export, fail/retry at each migration step |
| 4. Canonical reads | Download-before-defaults and acknowledged state indicators | Clean install restores; offline changes survive restart; pending/error never reports success |
| 5. Retirement | Remove old snapshot/backup UI or remote format only after transition | Compatibility window elapsed, recovery tested, deletion/export path confirmed, release owner sign-off |

## Required follow-up

- Reconcile the older persistence and nutrition audits with the current
  `BackupRepository` implementation; document one source of truth per field.
- Coordinate #161's unresolved Firestore workout failure with its existing
  PR; do not create a duplicate issue PR or assume the root cause is known.
- Keep #145 health data excluded from cloud sync until its specific policy and
  authorization gates are resolved.
- Coordinate #172 before changing account requirements, consent, or privacy
  copy. Terms and policy must reflect implemented behavior, not planned behavior.
- Add emulator-backed migration/permission tests and device verification in
  later implementation PRs. No tests, deploys, billing changes, or real-data
  uploads were performed for this audit.
