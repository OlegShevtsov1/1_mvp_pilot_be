<!-- Format: MADR (Markdown Any Decision Record — формат запису архітектурних рішень). -->

---
status: Accepted
owner: "OlegShevtsov1"
reviewers: ["Tech Lead"]
updated_at: "2026-12-28"
feature_size: XS
stage: "04-05"
ticket: "PILOT-678"
---

# 0001 — Define creation order once on Task and apply it in the query and the serializer

- **Status:** Accepted
- **Date:** 2026-12-28
- **Deciders:** OlegShevtsov1 (Architect). Decided in the headless architecture stage with the recommended option.

## Context

Tasks reach the project owner through three reads: the task list of a project (`Tasks::Index`), a single project
(`Projects::Show`), and the project list (`Projects::Index`). The last two embed the tasks through
`ProjectSerializer`. None of them orders the tasks today, so a task can move after an edit (PRD §1). The order has
to be the same in every read (PRD AC-01, AC-07). The reads load tasks in two different ways:

- The task list runs its own query on `project.tasks`.
- A single project and the unfiltered project list preload the tasks with `includes(:tasks)`, which runs a separate
  query.
- The project list filtered by a task status combines `includes(:tasks)` with `joins(:tasks)`, so ActiveRecord loads
  the tasks through the join (`eager_load`). When it loads an association that way, ActiveRecord keeps the
  association's conditions in the join but drops its `order` (activerecord 8.0
  `JoinDependency::JoinAssociation#join_constraints`).

## Decision drivers

- One definition of creation order: oldest first, ties broken by the order the system recorded the tasks (CONTEXT
  `creation order`, PRD AC-02).
- Every read gives the same order, including the project list filtered by task status (PRD AC-07).
- Which tasks the filtered project list shows does not change, only their order (PRD §8 Q1 default, still open in
  SAD §11; a "no" answer reopens this ADR).
- Latency p95 ≤ 110% of the p95 of the 7 days before the release (PRD §6). No migration or stored-data change (PRD §3,
  §6), so no new index.

## Considered options

1. **One definition on `Task` (`CREATION_ORDER = [created_at, id]`), applied as a SQL `ORDER BY` in `Tasks::Index`
   and as an in-memory sort of the loaded tasks in `ProjectSerializer`.** These two places cover every way tasks are
   loaded.
2. **An ordered association (`has_many :tasks, -> { order(:created_at, :id) }`) on `Project`.** This covers the task
   list and the preloaded reads in one line. The filtered project list loads tasks through the join, so it would
   still need an extra sort, and the ordering would also apply to every other `project.tasks` query.

## Decision outcome

**Chosen:** Option 1. Creation order is defined in one place on the model. Each of the two ways tasks are loaded gets
the one mechanism that works for it: SQL ordering for the task list, which is a plain query on one table, and an
in-memory sort for the tasks embedded in projects. That sort works the same however the tasks were loaded (preloaded
or joined), and it leaves the set of tasks unchanged.

## Consequences

**Positive**
- All three reads, including the filtered project list, use the same order from one definition.
- No hidden default ordering on `project.tasks`: the authorization lookup, `count`, `maximum(:updated_at)` and
  `restrict_with_error` keep the queries they run today.
- No migration and no new field.

**Negative**
- The order is applied in two places (query and serializer). Someone may later "simplify" the serializer sort into an
  ordered association, which would break the filtered list without failing a unit test. The request test of the
  filtered project list (AC-07) is the guard (SAD §11).
- The in-memory sort runs on every serialized project. For the largest known list (50 projects with 500 tasks,
  PILOT-414) that is a sort of 500 small objects, which is negligible next to the request.

**Neutral**
- Ordering the joined rows of the project-list queries by task columns was not considered: it would reorder the
  projects too, which PRD §3 excludes.
- An ordered association can be added later without breaking anything. The serializer sort would stay as the
  safeguard for the join-loaded path.

## Links

- PRD: [[../PRD.md]] AC-01, AC-02, AC-07
- SAD: [[../sad.md]] §4, §5, §8
- Related ADR: [[0002-bump-the-list-cache-key-version-to-retire-unordered-entries]]
