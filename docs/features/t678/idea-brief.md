---
status: Confirmed
owner: "OlegShevtsov1"
reviewers: []
updated_at: "2026-12-28"
stage: "01"
depth: easy
ticket: "PILOT-678"
value_score:
  rice: 120
  state: confirmed
  confirmed_at: "2026-12-28"
feasibility_state: confirmed
---

# Idea Brief — Project tasks always in creation order

## 1. Raw idea
Operator's wording (translated from Ukrainian): serve the task list and the tasks inside a project from the oldest to the newest. Why: the order of tasks in the API response is not defined, so after an edit a task can end up in a different place in the list. Do not change the database, the response fields or the frontend. Done when: there is a test that the order stays the same after a task is changed; the API documentation is updated; CI is green.

## 2. Problem
API responses that contain tasks (the separate task list of a project and the array of tasks inside a project) have no defined order. After an edit a task can move to another place in the list, and the client shows it "jumping".

## 3. Users
People who keep tasks in projects, and the frontend, which shows the list in the order of the response. The problem shows up on every task edit.

## 4. Why now
Complaint from the card: the order "drifts" after changes. The fix is cheap and touches neither the database, the fields nor the frontend.

## 5. Out of scope
- Database changes and migrations.
- Changes to the API response fields.
- Frontend changes.
- User-defined sorting or drag-and-drop of tasks.

## 6. Competitive analysis
N/A — an internal change to the behavior of an existing API; there is no market analogue (autonomous mode, no search needed).

## 7. Strategic approaches

### Approach A — Sort by creation time
- **Thesis**: serve tasks from the oldest to the newest by creation time, with an unambiguous tie-breaker.
- **For whom**: all users of task lists.
- **Outcome metric**: cases of the order changing after an edit: "happens" → 0.
- **Key trade-off**: order by creation only, no manual reordering.
- **Effort signal**: S
- **Recommended?** ●

### Approach B — Manual task order
- **Thesis**: let the user order tasks by hand.
- **For whom**: active users with large projects.
- **Outcome metric**: share of projects with a manual order.
- **Key trade-off**: needs new data and UI — contradicts the card's constraints.
- **Effort signal**: L
- **Recommended?** ◯

### Approach C — Ordering on the client
- **Thesis**: let the frontend sort by itself.
- **For whom**: frontend developers.
- **Outcome metric**: n/a
- **Key trade-off**: contradicts "do not change the frontend".
- **Effort signal**: M
- **Recommended?** ◯

## 8. Multi-perspective feedback

### Engineer
- A stable tie-breaker is needed, because creation times can coincide.
- There is a task list cache; the cached content must have the same order.
- Tasks are served in two places: the separate list and the tasks inside a project.

### Executive
- Low cost, removes a visible defect.

### UX-researcher
- A predictable order reduces confusion.

### Synthesis matrix
|         | Engineer | Executive | UX |
|---------|:--------:|:---------:|:--:|
| App. A  | +        | +         | +  |
| App. B  | -        | 0         | +  |
| App. C  | 0        | -         | 0  |

Rationale: A — low risk, fast, predictable; B — needs new data; C — breaks the constraints.

## 9. Trade-offs and edge cases

### Trade-offs per approach
| Approach | Pros | Cons |
|---|---|---|
| A | simple, no new data | no manual order |
| B | flexible | expensive, changes data |
| C | no backend work | contradicts the constraints |

### Edge cases
- Tasks with the same creation time.
- An empty project.
- A task is changed — the order does not change.
- A list served from the cache has the same order.
- Tasks inside a project in the project list and in a single project.

## 10. Risks
- Missing one of the places that serve tasks (project list, single project, task list) — the order stays inconsistent.
- The cache serves the old order.

## 11. RICE — Claude proposed
- **Reach (R)**: 100 — all users of lists (§3).
- **Impact (I)**: 1 — a visible but not critical defect (§2, §8).
- **Confidence (C)**: 0.8 — the open questions are small (§15).
- **Effort (E)**: 0.7 weeks — S (§7).
- **RICE = 100 × 1 × 0.8 / 0.7 ≈ 114 (rounded to 120)**
- **State**: confirmed

## 12. Feasibility — Claude proposed
- [☑] **Tech**: sorting is added to the existing task queries, with no schema changes.
- [☑] **Skills**: standard Rails, existing services and serializers.
- [☑] **Time**: a change in a few places, under a day.
- **State**: confirmed

## 13. Recommendation
**Selected: Approach A** — RICE ≈ 120 (§11), feasibility 3/3 confirmed (§12). The matrix in §8 gives A three pluses, unlike B and C. Gap in §6: there are no analogues, so only the card's constraints decide (no database, fields or frontend changes), which A alone fully satisfies.

**Locked-in pointer**: creation order in both places that serve tasks, a test that the order does not change after an update, updated API documentation.

## 14. Parked & rejected approaches
| # | Approach | Status | Reason | Revisit trigger |
|---|---|:---:|---|---|
| B | Manual order | parked | needs new data | a request for manual reordering |
| C | Order on the client | rejected | contradicts the card's constraints | - |

## 15. Open questions
- [ ] Open question / assumption: "oldest" = by creation time, and on a tie by ascending identifier (an assumption; there is nobody to ask — autonomous mode).

## Open question / assumption
- Assumption: "tasks inside a project" means the array of tasks in the project response (a single project and the project list); "task list" means the separate task list of a project. Both are ordered.
- Assumption: interview depth is easy; every confirmation (RICE, feasibility, recommendation) was accepted as recommended, because the session has no human; the operator approves through the pull request.
- Assumption: the tie-breaker is the identifier.
- The mvp-rag search was unavailable (the RAG_MCP_URL variable is missing).

## Related
- CONTEXT.md, card PILOT-678

## DoD self-check
- [x] 15 sections present
- [x] No anti-pattern terms
- [x] Length ≤ 5 pages
- [x] Frontmatter status: Confirmed
- [x] RICE confirmed
- [x] Feasibility confirmed
- [x] Recommendation cites §6, §8, §11, §12
