---
id: T1
title: "Serve project tasks oldest first: Task order, task list, project tasks, API description and changelog"
layer: "app"
deps: []
acs: ["AC-01", "AC-02", "AC-03", "AC-04", "AC-05", "AC-06", "AC-07", "AC-08", "AC-09", "AC-10", "AC-11"]
files_hint: ["app/models/task.rb", "spec/models/task_spec.rb", "app/services/tasks/index.rb", "spec/requests/api/v1/tasks_spec.rb", "spec/services/tasks/", "app/serializers/project_serializer.rb", "app/services/projects/index.rb", "spec/requests/api/v1/projects_spec.rb", "spec/services/projects/", "spec/schemas/projects.rb", "swagger/v1/swagger.json", "CHANGELOG.md"]
owner: "OlegShevtsov1"
estimate: "L"
status: "todo"
repo: "1_mvp_pilot_be"
---

# T1 — Serve project tasks oldest first: Task order, task list, project tasks, API description and changelog

## Why

The feature is size XS: one pull request, under a day, and T1 alone changes nothing a user can see beyond the stable order. ADR-0001 and sad §8 define creation order as `created_at` then `id`, in one place. ADR-0002 moves both list cache keys to `v2`. ADR-0003 and AC-11 state the order in the API description. Derives from [PRD §5](../PRD.md) (AC-01 to AC-11) and [sad §5](../sad.md).

## What

Change `app/models/task.rb` (`CREATION_ORDER`, `in_creation_order` scope, in-memory sort helper), `app/services/tasks/index.rb`, `app/serializers/project_serializer.rb`, `app/services/projects/index.rb`, the rswag specs (`spec/requests/api/v1/tasks_spec.rb`, `spec/requests/api/v1/projects_spec.rb`, `spec/schemas/projects.rb`), `swagger/v1/swagger.json` and `CHANGELOG.md`, with the matching model and service specs. No migration, no new field, no frontend change (PRD §3).

## Definition of Done

- [ ] Model spec: tasks created at distinct times come back oldest first from the scope and from the sort helper
- [ ] Model spec: two tasks with the same created_at come back in id order from both the scope and the sort helper
- [ ] Model spec: an edit (status, name, description) does not change the position of a task in either
- [ ] Request spec: three tasks come back oldest first, an empty project returns an empty list, another user's project is 404 with no tasks
- [ ] Request spec: after a status edit and a name and description edit the list order is unchanged, including on a cached read
- [ ] Request spec: a refused invalid status leaves the order unchanged; a new task is last; deleting the middle task keeps the other two in order
- [ ] Service spec: Tasks::Index version_signature is v2, so a v1 entry is never read
- [ ] Request spec: GET a project returns its edited tasks oldest first
- [ ] Request spec: the project list, without a filter and with task_status, shows each project's tasks oldest first and the same set of tasks as before
- [ ] Service spec: Projects::Index version_signature is v2
- [ ] The rswag specs describe the task list, a single project, the project list and the Project tasks array as oldest to newest
- [ ] swagger/v1/swagger.json is regenerated and its diff holds description lines only: no field, operation or status code added, removed or renamed
- [ ] bin/swagger_smoke-style contract check and the whole suite pass
- [ ] CHANGELOG.md has an entry under [Unreleased]
- [ ] Lint and Brakeman clean

## Notes

Tests first: the RED `test(...)` commit, then `feat(...)` or `fix(...)`, each with the `SDLC-Task` and `SDLC-AC` trailers.
