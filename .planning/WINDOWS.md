---
schema_version: 1
open_count: 1
waived_count: 0
fixed_count: 0
total_count: 1
last_updated: 2026-12-27T17:17:42.645Z
---

# Broken Windows Ledger

> Cross-phase defect register. With `workflow.windows_enforce` enabled, `/gsd-ship` blocks while `open_count > 0`.
> Waive with `gsd-tools windows waive <id> "<reason>"` (reason required).
> Mark fixed with `gsd-tools windows fixed <id>`.

| id | phase | kind | file | line | description | status | reason | recorded_at | resolved_at |
|----|-------|------|------|------|-------------|--------|--------|-------------|-------------|
| 1 | 02 | deviation | src/http/routes.blood | 149 | runtime kardio.normalize_route_pattern copy still rejects single trailing slash; generated flow unaffected (lowering pattern pre-normalized, dispatch by id) - follow-up to align public runtime helper | open |  | 2026-12-27T17:17:42.645Z |  |

````json
[
  {
    "id": 1,
    "kind": "deviation",
    "phase": "02",
    "file": "src/http/routes.blood",
    "line": 149,
    "description": "runtime kardio.normalize_route_pattern copy still rejects single trailing slash; generated flow unaffected (lowering pattern pre-normalized, dispatch by id) - follow-up to align public runtime helper",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-27T17:17:42.645Z",
    "resolved_at": null,
    "milestone": "v0.4.1"
  }
]
````
