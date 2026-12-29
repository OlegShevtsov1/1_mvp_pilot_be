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

# 0002 — Bump the list cache key version to retire unordered entries

- **Status:** Accepted
- **Date:** 2026-12-28
- **Deciders:** OlegShevtsov1 (Architect). Decided in the headless architecture stage with the recommended option.

## Context

`Tasks::Index` and `Projects::Index` keep their results in `Rails.cache` (Redis) for 15 minutes. Each key is built
from the record count, the latest `updated_at` and a fixed `version_signature` of `'v1'`. A list cached before the
release was built without creation order, and its key does not change when the code changes. Without an extra step,
the first reads after the release could serve the old order for up to 15 minutes. PRD AC-08 forbids that. During a
Kamal deploy the old and the new containers run side by side for a short time and share the same Redis.

## Decision drivers

- No list is served in the old order after the release, including the first read of each list (PRD AC-08).
- Old and new code run side by side during a deploy, so neither may read a cache entry written by the other (CLAUDE.md
  Hard Rules, expand → contract).
- No data or schema change (PRD §3). No new deploy step that an operator could forget.

## Considered options

1. **Change `version_signature` from `'v1'` to `'v2'` in both services.** New code reads and writes only `v2` keys.
   The `v1` entries are never read again and expire on their own within 15 minutes.
2. **Delete the list keys during the deploy** (`Rails.cache.delete_matched('tasks:*')` and `'projects:*'` from a
   Kamal hook or a one-off task). This needs a new operational step, scans Redis keys, and leaves a window in which the
   old container, still running, writes unordered entries again under the same keys.
3. **Clear the whole cache on deploy (`Rails.cache.clear`).** Simple, but it also drops unrelated cache entries.
   It has the same window as option 2, because the old container can repopulate the keys.

## Decision outcome

**Chosen:** Option 1. A new key version is the existing mechanism for this (the `version_signature` field exists for
this purpose). It needs no deploy step, and it separates old and new code completely during the overlap of a rolling
deploy: the old container keeps `v1`, the new one uses `v2`, and neither reads the other's entries.

## Consequences

**Positive**
- AC-08 holds from the first request served by the new code.
- No operator action, hook or Redis scan.
- Rolling back to the previous release returns to `v1` keys, which by then are either expired or still in the old
  order that the old code expects.

**Negative**
- Right after the deploy every list misses the cache once and is rebuilt. That costs one database read per list per
  user, within the latency target of PRD §6.
- For up to 15 minutes Redis holds both the `v1` and the `v2` entries.

**Neutral**
- The next change to the shape or order of these lists must bump the version again (`v3`). This is noted in SAD §8.

## Links

- PRD: [[../PRD.md]] AC-08, §6
- SAD: [[../sad.md]] §4, §8, §11
- Related ADR: [[0001-define-creation-order-once-on-task-and-apply-it-in-the-query-and-the-serializer]]
