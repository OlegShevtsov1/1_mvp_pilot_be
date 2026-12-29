# Epic — t678

> **PRD:** [PRD.md](../PRD.md) · **Design:** [sad.md](../sad.md) · **API:** [openapi.yaml](../contracts/openapi.yaml) · **ADRs:** [adr/](../adr/)

## Goal

Serve the tasks of a project from the oldest to the newest in the task list, in a single project and in the project list, so an edit never moves a task (PRD §2). The order is defined once on `Task`, applied in the query and the serializer, and stated in the published API description.

## Scope

- **In:** `Task` model, `Tasks::Index`, `Projects::Index`, `ProjectSerializer`, the rswag specs and `swagger/v1/swagger.json`, `CHANGELOG.md`.
- **Out:** migrations and stored data, answer fields, the frontend, ordering of projects, a user-chosen order (PRD §3).

## Task map

```mermaid
flowchart LR
    T1[T1 app: creation order end to end]
```

## Tasks

See [tracker.md](./tracker.md) for status. Machine contract: [tasks.json](./tasks.json).

| # | Task | Layer | Blocked by | DoD (short) |
|---|---|---|---|---|
| T1 | [Serve project tasks oldest first: Task order, task list, project tasks, API description and changelog](./t1-task-creation-order.md) | app | — | Task list, single project and project list return tasks oldest first, both cache keys are v2, the API description and `swagger.json` say so, `CHANGELOG.md` has the entry |

## Risks / Hard rules

- No migration and no `db/schema.rb` change (PRD §3, CLAUDE.md Hard Rules).
- The `swagger.json` diff holds description lines only (PRD §6, ADR-0003); no breaking change.
- The tie-breaker is `id` after `created_at`, never a second definition of the sort (ADR-0001, sad §8).
- Cache key versions move to `v2` in both list services (ADR-0002).
- One task, one pull request: the feature is size XS, so there is no parallel lane.

## Open question / assumption

The session ran headless, so these were assumed in place of answers:

- One task, not the 8–20 the skill suggests: the feature is size XS (one pull request, under a day, `.size`), and the operator merged the four earlier tasks into T1 (stage-PR comment). T1 alone changes nothing a user can see.
- No `ui` layer and no migration task: `target_surfaces` is `[backend-service]` and PRD §3 forbids data changes.
- The AC-04 and AC-06 behaviour already exists; T1 pins it with request specs rather than new code.
- PRD §8 Q1 (the filtered project list keeps today's set of embedded tasks) is assumed "yes", as in sad §11; T1 asserts the set is unchanged.
- Owner is the PRD owner `OlegShevtsov1` for every task; estimates use S = 2 h, M = half a day.
- The `CHANGELOG.md` entry belongs to T1 because the pull request `Type:` is `feat` or `fix` (`changelog-check`).
- Each confirmation the skill would ask was resolved with the recommended option; the operator approves through the docs pull request.
