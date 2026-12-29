---
status: Approved
owner: "OlegShevtsov1"
reviewers: ["Tech Lead"]
updated_at: "2026-12-28"
feature_size: "XS"
stage: "03"
ticket: "PILOT-678"
---

# PRD — t678

> **Inputs (required):** [idea-brief](./idea-brief.md) · [CONTEXT](../../../CONTEXT.md). The repository's root glossary is the glossary of record for this feature, as for `todolist` and `redesign`. No feature-level CONTEXT.md exists.
> **Reference module:** the `tasks` and `projects` modules (the services that read a project's task list, the project list and a single project, and the project serializer that embeds the tasks), read to find every place that serves tasks today.
> **External context channels used:** architecture-map: `docs/architecture-map.md`. The knowledge base (mvp-rag) was unavailable because its server failed to connect.

## 1. Context

Tasks reach the project owner in two places: the task list of one project, and the tasks shown inside a project (both in a single project and in the project list). Neither place has a defined order. After an edit, most often a status change, a task can move to another place in the list, and the screen, which shows tasks in the order it receives them, makes the task "jump". This affects every project owner who keeps more than one task in a project, and it shows up on every task edit (idea-brief §2, §3).

Why now: Trello card PILOT-678 reports that the order "drifts" after changes. The fix is cheap and needs no change to stored data, to the fields of any answer, or to the frontend (idea-brief §4).

The committed approach (idea-brief §13, Approach A) is to serve the tasks of a project in creation order, from the oldest to the newest, with an unambiguous tie-breaker for tasks created at the same moment. The order applies in both places that serve tasks, is pinned by a test that edits a task and checks that the order stays the same, and is stated in the published API documentation.

Traceability: the architecture map lists two cached lists (the project list and a project's task list), each kept for 15 minutes. A cached list must come back in the same order as a fresh one, and a list cached before the release must not be served in the old order afterwards (idea-brief §8 Engineer, §10 Risks). Manual ordering (Approach B) is parked and client-side ordering (Approach C) is rejected (idea-brief §14).

## 2. Goals

- The project owner always sees the tasks of a project in creation order, wherever tasks are shown, and an edit never moves a task.
- The order is part of the published description of the system's interface, so the frontend and any other client can rely on it without sorting on their own.
- No stored data, answer fields or frontend change, so nothing the frontend or the deploy checks rely on breaks.

## 3. Non-goals

- Changing stored data or adding migrations: the card forbids it, and creation order needs only information the system already keeps.
- Adding, removing or renaming fields in any answer: the card forbids it, and existing clients depend on the current fields.
- Frontend changes: the frontend already shows tasks in the order it receives them, so a fixed order on the backend is enough.
- A user-chosen order or drag-and-drop of tasks: that needs new stored data and a new screen (Approach B, parked until someone asks for manual ordering).
- Ordering projects in the project list: the card covers only tasks. The order of projects stays as it is today.

## 4. User stories

### US-01: See project tasks in order

**As a** project owner
**I want** the task list of my project in creation order, from the oldest task to the newest
**So that** I find each task in the same place every time I open the list

### US-02: Keep a task's place after editing

**As a** project owner
**I want** a task to keep its place in the list after I change its name, description or status
**So that** the task I just edited does not jump to another place

### US-03: See the same order inside projects

**As a** project owner
**I want** the tasks shown inside a project, both in the project itself and in my project list, in the same creation order
**So that** every view of my project agrees with the task list

### US-04: Find a new task at the end

**As a** project owner
**I want** a task I have just added to appear after all my existing tasks
**So that** adding a task never reshuffles the ones I already have

### US-05: Keep the order after removing a task

**As a** project owner
**I want** the remaining tasks to keep their order when I delete one task
**So that** removing a task closes the gap without moving the others around

## 5. Acceptance criteria

### AC-01 (US-01) — happy path

**Given** a project owner has a project with three tasks created one after another
**When** the project owner opens the task list of that project
**Then** the system shows the three tasks from the one created first to the one created last

### AC-02 (US-01) — domain invariant: creation order with a tie

**Given** a project owner has a project in which two tasks were created at the same moment
**When** the project owner opens the task list of that project several times
**Then** the system shows the two tasks every time in the order in which it recorded them, after the tasks created earlier and before the tasks created later

### AC-03 (US-01) — happy path: an empty project

**Given** a project owner has a project with no tasks
**When** the project owner opens the task list of that project
**Then** the system shows an empty list, exactly as today

### AC-04 (US-01) — authorization

**Given** a user does not own a project that has tasks
**When** the user asks for the task list of that project
**Then** the system answers as if the project does not exist and reveals neither its tasks nor their order, exactly as today

### AC-05 (US-02) — domain invariant: an edit keeps the order

**Given** a project owner has a project with three tasks in creation order
**When** the project owner changes the status of the first task, then the name and description of the second task, and opens the task list again
**Then** the system shows the three tasks in the same creation order as before the edits

### AC-06 (US-02) — error

**Given** a project owner has a project with three tasks in creation order
**When** the project owner tries to set a task status that is not one of not started, in progress or completed
**Then** the system refuses the change, tells the project owner which statuses are allowed, and the task list keeps the same creation order

### AC-07 (US-03) — cross-context: tasks inside a project

**Given** a project owner has a project whose tasks were edited after they were created
**When** the project owner opens that project, and also opens the project list, both without a filter and filtered by a task status
**Then** in every one of these views the tasks shown inside the project are in creation order, the same relative order as in the task list of that project

### AC-08 (US-03) — cross-context: a list shown again and a list from before the release

**Given** a project owner opened the task list and the project list shortly before this change was released, and again shortly after it
**When** the project owner opens the same lists again without changing anything
**Then** the system shows the tasks in creation order every time, including the first time each list is opened after the release

### AC-09 (US-04) — happy path: a new task goes last

**Given** a project owner has a project with two tasks
**When** the project owner adds a third task and opens the task list
**Then** the system shows the new task after the two existing ones, which keep their order

### AC-10 (US-05) — happy path: a delete keeps the order

**Given** a project owner has a project with three tasks in creation order
**When** the project owner deletes the middle task and opens the task list
**Then** the system shows the first and the third task in their original order

### AC-11 (Goal 2, card Definition of Done) — happy path: the order is documented

**Given** the published description of the system's interface is regenerated for this change
**When** it describes the task list of a project, a single project and the project list
**Then** each of them states that tasks come in creation order, from the oldest to the newest, and no field is added, removed or renamed

## 6. Non-functional requirements

| Aspect | Target | Measurement |
|---|---|---|
| Latency p95, task list of a project | ≤ 110% of the p95 of the 7 days before the release | request durations in the production request log, 7 days before vs 7 days after the release |
| Latency p95, project list and single project | ≤ 110% of the p95 of the 7 days before the release | request durations in the production request log, 7 days before vs 7 days after the release |
| Order stability | 100% of reads of a project return creation order, before and after an edit of a task and on a cached read | automated tests: an edit, a repeated read and a cached read, run in CI |
| Contract stability | 0 added, removed or renamed fields, operations or status codes | diff of the generated API documentation in the pull request: only description text changes |
| Data change | 0 migrations, 0 changes to stored data | the pull request diff touches no migration or schema file |

## 6.1 Security / privacy

- **Data classification:** internal. Tasks are the private work data of one project owner, and this change only orders data that is already served.
- **Personal data touched:** none. No new field is read, stored or served.
- **AuthZ/AuthN impact:** none. Who can see a project and its tasks stays exactly as today: only the project owner, and another user's project looks as if it does not exist.
- **Abuse cases:**
  - Cross-tenant access, where a user asks for another user's project tasks: the system hides that the project exists, as today. The order reveals nothing, because no tasks are returned (AC-04).
  - Inferring when tasks were created: the order shows only which of the owner's own tasks came first, which the owner already knows. Nothing about other users becomes visible.
  - Spam creation to slow down the list: no new write action is added, and the existing task creation is unchanged. The latency rows in §6 guard the read side.
  - A stale list from before the release served in the old order: blocked by AC-08.
- **Security review:** N/A. No new authorization boundary, no personal data, no new action, and no authentication code is touched.

## 7. Metrics / KPIs

- **Order changes after a task edit (automated tests)** — baseline: possible (no defined order), target: 0 in CI from the merge of the implementing pull request.
- **Complaints about tasks "jumping" in the list** — baseline: 1 (card PILOT-678), target: 0 new complaints or cards within 30 days after the release.
- **Operations that state the task order in the published API documentation** — baseline: 0 of 3 (task list, single project, project list), target: 3 of 3 at the merge of the implementing pull request.
- **Latency p95 of the three operations** — baseline: the 7 days before the release, target: at most +10% over the 7 days after the release (as in §6).

## 8. Open questions

- [ ] When the project list is filtered by a task status, should the set of tasks shown inside each project stay exactly as today? Default now: yes. Only their order changes, and which tasks are shown does not. — owner: OlegShevtsov1, due: before /sdlc-api-forge
- [ ] Should the projects in the project list get a defined order too? Default now: no. That is out of scope (§3), and a new card is needed if projects are also seen to jump. — owner: OlegShevtsov1, due: 2027-01-31

## Open question / assumption

The session ran headless, so the following were assumed in place of answers:

- The root `CONTEXT.md` is the glossary of record, following the precedent of `todolist` and `redesign`. The required feature-level `docs/features/t678/CONTEXT.md` was not bootstrapped, to avoid a second glossary.
- New glossary term `creation order` added to the root `CONTEXT.md` (via fix-term). Its one-sentence definition and NOT-reference ("NOT a user-chosen order") were written by the agent from the card and idea-brief §15.
- Interview depth: easy (the default for an autonomous run, the same depth as the idea brief). The raw idea is the operator's task text, recorded verbatim in idea-brief §1, so no interview questions were asked.
- Size: XS (one pull request, under a day, no new module, API or migration, no breaking change), written to `.size`.
- Extra channels: the architecture map, plus the `tasks` and `projects` code as the reference module. Confluence and Jira were not used, and the knowledge base failed to connect.
- "Tasks inside a project" means the tasks embedded in a single project and in each project of the project list, including the list filtered by task status. "The task list" means the separate task list of one project. All three are ordered (idea-brief, Open question / assumption).
- Lists cached before the release must not be served in the old order (AC-08). How this is achieved is left to architecture-design.
- "Documentation updated" means the published API documentation generated from the request specs, with description text only and no field change (AC-11).
- The tie-breaker for tasks created at the same moment is the order in which the system recorded them (the brief's "ascending identifier", idea-brief §15). It is resolved, not open: it is fixed by the glossary entry `creation order` and by AC-02.
- AC-11 (documentation) has no actor and is traced to Goal 2 and the card's Definition of Done. It was not given a user story, because the glossary has no role for a reader of the interface description.
- Every confirmation the skill would ask for (depth, size, the Socratic pass and the critic findings) was resolved with the recommended option. The operator approves the stage through the docs pull request.

## Edits-log

- add | AC-03 empty project, as an idea-brief §9 edge case.
- add | AC-08 lists shown again and lists cached before the release, from idea-brief §8 Engineer and §10 Risks.
- add | AC-10 delete keeps the order (US-05), so that every story has an AC.
- add | AC-11 documentation, from the card's Definition of Done.
- save_as_oq | the filtered project list subset (§8 Q1).
- save_as_oq | ordering of projects (§8 Q2), also recorded as a non-goal.
- edit (critic F4/F2) | AC-11 has no actor and is traced to Goal 2 and the card's Definition of Done instead of US-01/US-03.
- edit (critic F3) | the tie-breaker open question was closed as resolved (glossary `creation order`, idea-brief §15, AC-02).
- edit (critic F2) | AC-08's Then was reworded so it cannot contradict itself.
- edit (critic F2) | the §6 Order stability target now covers reads after an edit and cached reads.

## Test plan

Size XS, so the plan lives inline in this PRD (size matrix). Surface: `backend-service` only, so no component, visual-regression or e2e-through-UI tiers. Levels use the generic vocabulary; `implement-tasks` detects the concrete commands from the repository.

### Coverage table

| AC | Test | Level | Expected outcome |
|---|---|---|---|
| AC-01 | task list of a project returns tasks from the first created to the last created | integration | three tasks created one after another come back oldest first |
| AC-02 | tasks created at the same moment keep the order in which they were recorded on every read | unit + integration | the order rule breaks a created-at tie by the identifier; repeated reads of the task list return the tied pair in the same place, after earlier and before later tasks |
| AC-03 | task list of a project without tasks is empty | integration | an empty list, as today |
| AC-04 | task list of another user's project reveals neither tasks nor order | integration | the answer is the same as for a project that does not exist |
| AC-05 | editing status, name and description does not change the order of the task list | integration + contract | after the edits the three tasks are in the same order as before; the order is stated in the published description |
| AC-06 | setting an unknown status is refused and the task list keeps its order | integration | the change is refused with the allowed statuses named; the list is in the same creation order |
| AC-07 | tasks inside a single project, the project list and the status-filtered project list are in creation order | unit + integration | edited tasks stay in creation order in all three views, matching the task list order; the filter changes only which tasks are shown, not their order |
| AC-08 | a cached task list and a cached project list come back in creation order, and entries cached before the release are not served | unit + integration | repeated reads (second one from the cache) give the same order; an entry stored under the previous cache key version is ignored and the first read after the release is ordered |
| AC-09 | a task added to a project appears after the existing tasks | integration | the new task is last and the two existing tasks keep their order |
| AC-10 | deleting the middle task keeps the order of the others | integration | the first and third task remain in their original order |
| AC-11 | published description states creation order for the task list, a single project and the project list, with no field change | contract | all three operation descriptions contain the order statement; the regenerated description differs from the committed one only in description text |

### Edge and error cases

- AC-04 (authorization) and AC-06 (error) each have their own test row; neither is folded into a happy-path test.
- AC-02 is the boundary case (identical creation moment). The test creates both tasks with an explicitly equal creation timestamp, so it does not depend on the clock.
- AC-05 and AC-07 create tasks with distinct, explicitly set creation timestamps and edit them afterwards, so the edit-moves-task regression cannot hide behind a lucky default order.
- Mixed-state project list (AC-07): one project with edited tasks of different statuses, read with and without the status filter.

### Integration strategy

- Integration tests run against the repository's real relational database and real cache store, started throwaway for the suite (the same services CI already starts). The datastore and the cache are never mocked.
- Seed: the repository's existing factories for users, projects and tasks, with explicit creation timestamps where order matters. No new fixtures, no new data.
- Cleanup boundary: per test (each example rolls back or cleans its own rows; the cache is cleared before each example that reads a cached list), so no state leaks between examples.
- Contract tests (AC-05 order statement, AC-11): the request specs that generate the published interface description carry the operation descriptions; the test checks that the regenerated description matches the committed one, which is how a missing or hand-edited description is caught.
- Unit tests: the single order definition on the task model, the in-memory sort used for embedded tasks, and the list cache key version. They are pure logic (cache version check reads the key, no I/O).

### Load

<!-- N/A: no numeric NFR that needs a load scenario -->

The §6 latency targets (p95 at most 110% of the previous 7 days) are measured from the production request log after release, not by a synthetic load run, so no load scenario is invented. The order stability, contract stability and data change rows of §6 are covered by the rows above and by the pull request diff.

### CI placement

Unit, contract and integration suites are fast and run on every pull request in the existing test workflow. No scheduled or pre-release suite is added.

### Assumptions

The session ran headless, so these were assumed in place of answers:

- Test levels per AC are the recommended defaults from the skill's heuristic; AC-02, AC-05, AC-07 and AC-08 fan out to two levels.
- No e2e level: the surface is a backend service, and the flows are fully covered at request level.
- The latency NFR is left to production measurement (Load: N/A).
- Cache-before-release (AC-08) is tested by seeding an entry under the previous key version, since a real pre-release entry cannot exist in the suite. The key version value (`v2`) comes from ADR-0002 and is not repeated in the table names.
- Test names are in behaviour terms and may be refined by `implement-tasks`, which keeps the AC id in each spec description.
- The PRD front matter, its `status: Approved` and the rest of its sections are unchanged.
