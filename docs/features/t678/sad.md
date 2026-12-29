---
status: Draft
owner: "OlegShevtsov1"
reviewers: ["Tech Lead"]
updated_at: "2026-12-28"
feature_size: XS
stage: "04-05"
ticket: "PILOT-678"
target_surfaces: [backend-service]  # filled in §4 — subset of: backend-service | web-frontend | mobile-app | desktop-app | cli | worker | library-sdk. Read (never re-derived) by api-forge/complete-sequence-diagrams/break-tasks/plan-tests/review-feature → _shared/surfaces.md
---

# Software Architecture Document — t678: Project tasks always in creation order

<!-- Stages 04-05 → see sdlc/plugin/skills/architecture-design/SKILL.md -->
<!-- 12 Arc42 sections. Empty sections — <!-- N/A: <one-line reason> -->. -->
<!-- C4 Context (L1) lives inline in §3. C4 Container (L2) lives inline in §5. -->
<!-- §6 Runtime view seeds the primary flow(s) here; complete-sequence-diagrams (stage 06) then -->
<!--    fills §6 with every critical flow / §5 AC — no cap. -->
<!-- Numbers in §10 come VERBATIM from PRD §6 NFR — no inventing, no rounding. -->

## 1. Introduction and goals

**Intent.** The project owner always gets the tasks of a project in creation order, from the oldest to the newest,
wherever the backend serves them: the task list of one project, a single project, and the project list (also when
filtered by task status). An edit never moves a task. The order is stated in the published API documentation. The
change lives entirely in the existing Rails API. It changes no stored data, no field of any answer and no frontend
code ([PRD](./PRD.md) §1–§3).

**Top-3 quality goals (1-liners; full scenarios in §10):**

1. **QG-1 Order stability:** 100% of reads of a project return creation order, before and after an edit of a task
   and on a cached read.
2. **QG-2 Contract stability:** 0 added, removed or renamed fields, operations or status codes, and 0 migrations.
   Only description text changes.
3. **QG-3 Latency:** p95 of the three reads stays ≤ 110% of the p95 of the 7 days before the release.

When two goals pull against each other, the lower number wins.

**Stakeholders.**

| Role | Interest | Sign-off owner? |
|---|---|---|
| project owner | Sees their tasks in creation order in every view; an edit never moves a task | No |
| Frontend (separate repository, API client) | Can rely on the documented order; no field changes | No |
| Owner (OlegShevtsov1) | Approves the stage through the docs pull request | Yes |
| Tech Lead | SAD approval | Yes |

<!-- Decision overrides (¶4) — populated by the Step-7 critic resolution loop, empty otherwise.       -->
<!-- Each: «Decision override: <headline> — rationale: <reason>» so downstream skills see the choice.  -->

## 2. Constraints

**Technical.** (`docs/architecture-map.md`, verified against the code at `7f38c1c`)
- Ruby 3.3.6, Rails 8.0 API-only, activerecord 8.0.5, active_model_serializers 0.10.
- PostgreSQL 16 (tables `projects`, `tasks`; `tasks` has `created_at` and a bigint `id`, indexed only on
  `project_id`). Redis 7 as `Rails.cache` for the project list and the task list (15 minutes).
- rswag generates the public contract `swagger/v1/swagger.json` from `spec/requests/api/v1/*_spec.rb` and
  `spec/schemas/`.

**Organisational.**
- Size XS: one pull request, under one day of work and under 500 changed lines (`.size`, CLAUDE.md).
- The card forbids changes to the database, to answer fields and to the frontend (PRD §3).

**Conventions.**
- Controller → service (`ApplicationService`) → serializer (`docs/architecture-map.md` §Conventions).
- List caching through `Rails.cache.fetch` with a key made of count, latest `updated_at` and `version_signature`
  (`app/services/tasks/index.rb:37`, `app/services/projects/index.rb:53`).
- TDD: the first commit is a failing `test(...)` (TDD check workflow). Request specs generate the contract.
- No breaking change to `swagger/v1/swagger.json` without an ADR (CLAUDE.md Hard Rules).

**Regulatory / external.**
- None. Internal data, no personal data touched, and no change to authentication or authorization (PRD §6.1).

## 3. Context and scope

The Pilot API serves each user's projects and tasks to the separate frontend (or any HTTP client). This feature
changes only the order in which the tasks of a project are returned by three existing read operations. Who can read
them (only the project owner) and the shape of the answers stay as they are. The trust boundary is the HTTPS API with
token authentication. Nothing outside the API changes.

**External systems (in / out):**

| Actor or system | Type | Interaction |
|---|---|---|
| project owner | Person | Opens the task list, a project and the project list through the frontend |
| Frontend (separate repository) | System (internal, separate repository) | Calls the JSON API with an access token and shows tasks in the order received; unchanged |
| GlitchTip | System (external) | Receives error events; unchanged by this feature |

**C4 Context (L1):**

```mermaid
C4Context
    title Pilot API — System Context (t678)

    Person(owner, "project owner", "Keeps tasks in their projects and wants them in creation order")
    System_Ext(frontend, "Pilot frontend", "Separate web app; shows tasks in the order it receives them")
    System(api, "Pilot API", "Rails API serving projects and tasks; now returns tasks in creation order")
    System_Ext(glitchtip, "GlitchTip", "Error tracking, Sentry protocol")

    Rel(owner, frontend, "Opens the task list, a project, the project list", "HTTPS")
    Rel(frontend, api, "Reads tasks and projects", "JSON over HTTPS, access token")
    Rel(api, glitchtip, "Reports errors", "Sentry SDK")
```

The project owner uses the Pilot frontend, a separate web app that calls the Pilot API with an access token and shows
tasks in the order it receives them. The Pilot API depends only on GlitchTip for error reporting, and this feature
does not touch that. Nothing new crosses the boundary: the change is the order of data that is already served.

## 4. Solution strategy

**Target surface(s) (the first decision — what's being built):** `[backend-service]`

Only the existing Rails API changes. The PRD forbids frontend changes, and the frontend already shows tasks in the
order it receives them (PRD §3). One surface in one existing module set, with no honest alternative, so this did not
cross the blast-radius gate and has no ADR. There is no UI surface, so there is no UI-architecture decision.

**Top strategic choices (the seeds for ADRs):**

1. **Define creation order once on `Task` and apply it where tasks are loaded**
   ([ADR-0001](./adr/0001-define-creation-order-once-on-task-and-apply-it-in-the-query-and-the-serializer.md)). The
   order (`created_at`, then `id`) is a single definition on the model. The task list applies it in its SQL query.
   `ProjectSerializer` applies it as an in-memory sort of the tasks already loaded. The filtered project list loads
   tasks through a join, and ActiveRecord drops an association's `order` there, so only the serializer sort covers that
   path. Serves QG-1 without touching data (QG-2).
2. **Retire unordered cache entries by bumping the list cache key version**
   ([ADR-0002](./adr/0002-bump-the-list-cache-key-version-to-retire-unordered-entries.md)). Both cached lists move
   from `v1` to `v2` keys, so no list cached before the release is served in the old order, and old and new containers
   never share entries during a deploy (AC-08, QG-1).
3. **Publish the order as description text only**
   ([ADR-0003](./adr/0003-publish-creation-order-as-description-text-of-the-three-operations.md)). The rswag specs
   add a description to the three operations and to the `tasks` array of the project schema. No field, operation or
   status code changes (AC-11, QG-2).

Each tactical decision in later sections should be traceable to one of these strategic seeds. Tactical decisions that
*contradict* a strategic choice are red flags — surface them in §11 Risks.

## 5. Building block view

The existing layered Rails structure (controller → service → model → serializer) stays as it is. No module, container
or datastore is added. The change touches the `tasks` module (`Tasks::Index`, the `Task` model) and the `projects`
module (`Projects::Index`, `ProjectSerializer`); `Projects::Show` needs no change because its tasks pass through
`ProjectSerializer`. It also touches the rswag specs that generate the contract.

**Internal decomposition (files this feature changes):**

```
app/
├── models/task.rb                  # CREATION_ORDER = [created_at, id]; scope in_creation_order; in-memory sort helper
├── services/tasks/index.rb         # project.tasks.in_creation_order; version_signature 'v1' → 'v2'
├── services/projects/index.rb      # version_signature 'v1' → 'v2' (which tasks are embedded stays the same)
└── serializers/project_serializer.rb  # embedded tasks sorted with Task's creation order
spec/
├── requests/api/v1/tasks_spec.rb, projects_spec.rb  # order tests + operation descriptions (generate the contract)
├── schemas/projects.rb             # description on the tasks array
└── services/, models/              # unit tests of the order and the cache version
swagger/v1/swagger.json             # regenerated; description lines only
```

**C4 Container (L2):**

```mermaid
C4Container
    title Pilot API — Containers (t678)

    Person(owner, "project owner", "Reads tasks through the frontend")
    System_Ext(frontend, "Pilot frontend", "Separate web app, unchanged")

    Container_Boundary(pilot, "Pilot API") {
        Container(api, "Rails API", "Rails 8.0 API-only, Puma", "Task list, single project, project list; tasks in creation order")
        ContainerDb(pg, "PostgreSQL 16", "PostgreSQL", "projects and tasks; created_at and id give creation order")
        ContainerDb(redis, "Redis 7", "Rails.cache", "Cached task lists and project lists, v2 keys, 15 minutes")
    }

    System_Ext(glitchtip, "GlitchTip", "Error tracking")

    Rel(owner, frontend, "Uses", "HTTPS")
    Rel(frontend, api, "Reads tasks and projects", "JSON over HTTPS")
    Rel(api, pg, "Reads projects and tasks (task list ordered in SQL by created_at, id)", "ActiveRecord")
    Rel(api, redis, "Reads and writes cached lists under v2 keys", "Rails.cache")
    Rel(api, glitchtip, "Reports errors", "Sentry SDK")
```

There is one backend container, the Rails API, which is the one declared surface (`backend-service`). It reads the
task list from PostgreSQL in creation order (`created_at`, then `id`). For a single project and the project list it
loads the tasks as today and sorts them in memory with the same definition (ADR-0001). It keeps the two cached lists
in Redis under new `v2` keys. The frontend calls it as before. GlitchTip is unchanged.

## 6. Runtime view

**Critical flow 1: the project owner opens the task list of a project (cache miss after a task edit)**

```mermaid
sequenceDiagram
    actor Owner as project owner
    participant FE as Pilot frontend
    participant API as Rails API
    participant Cache as Redis 7
    participant DB as PostgreSQL 16
    Owner->>FE: opens the task list of a project
    FE->>API: asks for the tasks of the project
    API->>DB: finds the project among the owner's projects
    alt the project is not the owner's
        API-->>FE: not found, no tasks and no order revealed
    else the project is the owner's
        API->>DB: counts the tasks and reads their latest update
        API->>Cache: looks up the v2 key built from count and latest update
        alt cached list found
            Cache-->>API: tasks in creation order
        else no cached list (an edit changed the key, or first read after the release)
            API->>DB: reads the tasks ordered by created_at, then id
            DB-->>API: tasks in creation order
            API->>Cache: stores the list under the v2 key for 15 minutes
        end
        API-->>FE: tasks oldest first, same fields as today
        FE-->>Owner: shows the tasks in the order received
    end
```

**Critical flow 2: tasks inside projects (single project, project list, filtered project list).** The API loads the
projects with their tasks as today: preloaded for a single project and the unfiltered list, joined for the list
filtered by task status, from the `v2` cache key for the list. `ProjectSerializer` then sorts each project's loaded
tasks by creation order before rendering, so all three answers share one order. `complete-sequence-diagrams` draws this
flow and the error flows (AC-04, AC-06) in stage 06.

## 7. Deployment view

<!-- N/A: feature reuses existing deployment unit, no replica/scaling/monitoring change -->

The Kamal deploy, replicas and monitoring stay unchanged. The only rollout behaviour is the cache key change in §8:
right after the deploy each list misses the cache once.

## 8. Crosscutting concepts

| Concept | Convention | Where defined |
|---|---|---|
| Task order | Creation order = `created_at` ascending, then `id` ascending. One definition on `Task` (`CREATION_ORDER`), used as SQL `ORDER BY` in `Tasks::Index` and as an in-memory sort in `ProjectSerializer`. New code that serves tasks uses this definition, never its own sort. | ADR-0001, CONTEXT `creation order` |
| Caching | List keys = base + count + latest `updated_at` (+ filter) + `version_signature`. The version moves to `v2` in both list services; any later change to the order or shape of a cached list bumps it again. | ADR-0002, `app/services/*/index.rb` |
| API contract | Generated by rswag from the request specs. The order is stated in the operation descriptions and in the `tasks` array description; the `swagger.json` diff must contain description lines only. | ADR-0003, CLAUDE.md |
| Authentication / authorization | Unchanged: token before every action, owner-scoped lookup, another user's project is 404. | `docs/architecture-map.md` §Conventions, todolist ADR-0007 |
| Error handling | Unchanged: 422 with allowed statuses for a bad status, 404 for another user's project. | `docs/architecture-map.md` §Conventions |
| ID strategy | Unchanged bigint primary keys. The `id` serves as the tie-breaker because the sequence gives it in the order of recording. | `db/schema.rb` |
| Observability | Unchanged. Latency comes from the production request log (PRD §6). | — |
| Internationalisation | N/A, English API. | — |

## 9. Architecture decisions

| # | Title | Status | Section |
|---|---|---|---|
| [0001](./adr/0001-define-creation-order-once-on-task-and-apply-it-in-the-query-and-the-serializer.md) | Define creation order once on Task and apply it in the query and the serializer | Accepted | §4 |
| [0002](./adr/0002-bump-the-list-cache-key-version-to-retire-unordered-entries.md) | Bump the list cache key version to retire unordered entries | Accepted | §4 |
| [0003](./adr/0003-publish-creation-order-as-description-text-of-the-three-operations.md) | Publish creation order as description text of the three operations | Accepted | §4 |

ADR files live under `docs/features/t678/adr/NNNN-<title>.md`.

## 10. Quality requirements

**QG-1. Order stability**
- **When:** the project owner reads the task list, a single project or the project list (unfiltered and filtered by
  task status): with three tasks, after editing the status of one and the name and description of another, after a
  refused status change, after adding and after deleting a task, on a repeated (cached) read, and on the first read
  after the release.
- **Then:** 100% of reads of a project return creation order, before and after an edit of a task and on a cached read
  (PRD §6 Order stability); two tasks with the same `created_at` always come in `id` order (AC-02).
- **How verify:** automated tests in CI: an edit, a repeated read and a cached read (PRD §6). Request specs for the
  three operations, including the filtered list and a cache-enabled read (AC-01–AC-10); a service spec showing the
  key uses `v2`, so a `v1` entry is never read (AC-08); a model spec for the tie on `created_at`.

**QG-2. Contract and data stability**
- **When:** the implementing pull request regenerates `swagger/v1/swagger.json`.
- **Then:** 0 added, removed or renamed fields, operations or status codes (PRD §6 Contract stability), and 0
  migrations, 0 changes to stored data (PRD §6 Data change). The three operations state creation order (AC-11).
- **How verify:** diff of the generated API documentation in the pull request: only description text changes; the
  pull request diff touches no migration or schema file (PRD §6).

**QG-3. Latency**
- **When:** the three reads run in production during the 7 days after the release.
- **Then:** Latency p95 of the task list of a project, and of the project list and single project, ≤ 110% of the p95 of
  the 7 days before the release (PRD §6).
- **How verify:** request durations in the production request log, 7 days before vs 7 days after the release (PRD
  §6).

## 11. Risks and technical debt

| Risk / debt | Severity | Mitigation | Owner |
|---|---|---|---|
| Someone later replaces the serializer sort with an ordered `has_many`, which ActiveRecord ignores on the join-loaded filtered project list, so the filtered list loses the order | Medium | Request spec for the project list filtered by task status checks the order of embedded tasks (AC-07); ADR-0001 records why the sort exists | OlegShevtsov1 |
| A cached list from before the release is served in the old order | Medium | Cache key version `v1` → `v2` in both services (ADR-0002); a spec pins the version | OlegShevtsov1 |
| Regenerating `swagger.json` changes more than description text (examples, ordering of keys) | Low | Review the diff in the pull request: only description lines allowed (QG-2) | OlegShevtsov1 |
| `created_at` is set by the application before insert, so two tasks inserted concurrently can have `created_at` and `id` in different orders | Low | The order is still deterministic and stable (`created_at` first, `id` breaks only exact ties), matching the glossary entry | OlegShevtsov1 |
| `docs/architecture-map.md` reflects `144e68b`, older than HEAD | Low | The affected code (`Tasks::Index`, `Projects::Index`, `Projects::Show`, `ProjectSerializer`, `Task`, `Project`) was read at `7f38c1c` for this SAD | OlegShevtsov1 |
| Open architectural decision: should the filtered project list keep exactly today's set of embedded tasks (PRD §8 Q1)? | Open question | Resolve before /sdlc-api-forge. The design assumes yes: only the order changes, the serializer sorts whatever set is loaded. A "no" answer reopens ADR-0001 | OlegShevtsov1 |

**Accepted debt (acceptable in v1, plan to fix later):**
- No index on `tasks (project_id, created_at, id)`: the ordered read sorts one project's tasks after the existing
  `project_id` index lookup. Adding an index is a database change, which is out of scope (PRD §3). Revisit only if
  QG-3 is missed.

## 12. Glossary

| Term | Meaning |
|---|---|
| creation order | The order in which the tasks of a project are shown: from the task created first to the task created last, never changed by later edits; tasks created at the same moment follow the order in which the system recorded them (CONTEXT). Implemented as `created_at` ascending, then `id` ascending. |
| project owner | The user who created a project and the only one who can see, change or delete it and its tasks (CONTEXT). |
| project | A named piece of work with a description that a user creates to group their tasks (CONTEXT). |
| task | One unit of work inside a project, with a name, a description and a status (CONTEXT). |
| task status | Not started, in progress or completed (CONTEXT). |
| task list | The separate list of one project's tasks (`GET /api/v1/projects/{project_id}/tasks`). |
| tasks inside a project | The `tasks` array embedded in a single project and in each project of the project list, including the list filtered by task status. |
| cache key version | The `version_signature` part of a list cache key; changing it makes the code ignore every entry written under the old version. |

## Open question / assumption

The session ran headless, so the following were assumed in place of answers:

- Interview depth: medium, the recommended default (no `interview_depth` in `.claude/sdlc.local.md`). Every
  decision was resolved with its recommended option, without a question. The operator approves the stage by approving
  the docs pull request.
- Size XS from `.size`. Three ADRs, within the 2–4 expected for XS.
- Brownfield context: `docs/architecture-map.md` was read. It reflects `144e68b`, not HEAD `7f38c1c`, so instead of
  an explorer re-scan the affected services, serializers, models, controllers, request specs and `db/schema.rb` were
  read directly at HEAD. The map was not refreshed.
- Target surface: `backend-service` only, as the card forbids frontend changes.
- PRD §8 Q1 (the filtered project list keeps today's set of tasks) is taken at its default, yes. It is carried as an
  `Open question` row in §11 with the PRD's owner and due date.
- PRD §8 Q2 (ordering projects) stays out of scope (PRD §3). The design does not touch the order of projects.
- The behaviour that ActiveRecord drops an association's `order` when it loads the association through a join was
  taken from the activerecord 8.0.5 source (`JoinDependency::JoinAssociation#join_constraints`, `Relation#eager_loading?`).
  It was not run against a database (none was available in this session). The implementing task's request spec
  for the filtered list (AC-07) confirms it.
- The skill's per-section commits were replaced by one stage commit made by `stage-pr`, as this repository requires.
- PM consultation on §10 was replaced by citing PRD §6 verbatim. §11 severities were set by the agent.
- Mermaid blocks were checked with the structural lint, because no Mermaid renderer (`mmdc`) is installed.

## Edits-log

- save_as_oq | DEC-§11-filteredSubset — before: (none) — after: "Open architectural decision: should the filtered
  project list keep exactly today's set of embedded tasks (PRD §8 Q1)? | Open question | Resolve before
  /sdlc-api-forge … A "no" answer reopens ADR-0001 | OlegShevtsov1" — reason: carried from PRD §8 Q1; the design
  follows its default (wording amended after critic F3).

- edit (critic F1) | §5 C4 `Rel(api, pg)` label and prose — before: "Reads tasks ordered by created_at, id" — after:
  "Reads projects and tasks (task list ordered in SQL by created_at, id)", prose names the in-memory sort.
- edit (critic F6) | ADR-0001 option "ORDER BY on each project-list query" removed (excluded by PRD §3); ADR-0003
  option "vendor extension" removed (excluded by PRD §6 Contract stability).

## Critic resolutions

The critic (`sdlc:critic`) returned four findings; each was resolved with "Accept amendment as suggested" (headless
run, recommended option): F1 §5 label, F3 §11 row and ADR-0001 reopen note, F6 ADR-0003 option 2, F6 ADR-0001
option 3. No overrides.

## ADR-spawns log

- 0001 | Define creation order once on Task and apply it in the query and the serializer | §4 | DEC-§4-orderLocation
  (multi-module: tasks + projects; honest alternative: ordered association).
- 0002 | Bump the list cache key version to retire unordered entries | §4 | DEC-§4-staleCache (multi-module: both
  list services; honest alternatives: delete keys on deploy, clear the cache).
- 0003 | Publish creation order as description text of the three operations | §4 | DEC-§4-contractStatement
  (irreversible: a published order is a contract promise; multi-module: tasks + projects operations; honest
  alternative: operation descriptions only).
