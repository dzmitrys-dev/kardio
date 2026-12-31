# Upgrade Kardio: Blood 0.0.29

Needs Blood 0.0.29. Kardio 0.1.0 needs Blood 0.0.28. 2 breaks, none silent. Tested on this repository, on the demo
`site/demo/shop` and on a new app.

| Entry | Affects you if you use | Impact | Silent | Fix |
|---|---|---|---|---|
| [kardio-blood-0-0-29](#kardio-blood-0-0-29) | any app | high | no | manual |
| [kardio-realtime-adopt](#kardio-realtime-adopt) | `RealtimeRuntime.adopt_buffered` in your own code | low | no | manual |

## Order of work

1. Commit your work. Run your tests and keep the result.
2. Install Blood 0.0.29 and the new version of Kardio.
3. Change `package.blood` as the first entry says. Run `blood pkg update`, then `blood pkg fetch`.
4. Run `kardio sync`, `kardio check`, `kardio test` and `blood lint`.
5. To go back: restore `package.blood`, `package.lock` and `app/generated/`, and install Blood 0.0.28. No stored data
   changes.

## kardio-blood-0-0-29

**Changed:** Blood's `crypto.awslc` package makes keys itself now, so it asks for the right `.Random`.

**Search:** `crypto.awslc` in `package.blood`.

**Before:**

```blood
        Dep { name: "crypto.awslc", source: .Blood, allow_ffi: true },
```

**After:**

```blood
        Dep { name: "crypto.awslc", source: .Blood, allow_ffi: true, caps: [.Random] },
```

**Keep the old behavior:** stay on Blood 0.0.28 and Kardio 0.1.0.

**Verify:** `blood check` passes.

## kardio-realtime-adopt

**Changed:** `kardio.RealtimeRuntime.adopt_buffered(shard_id, meta, fd, buffered)` is now
`adopt_buffered(shard_id, meta, buffered)`. It sets up a connection without a socket, for tests. A real connection comes
from `adopt_upgrade`, which takes the socket itself.

**Search:** `adopt_buffered(`.

**After:** delete the third argument. In a test it was `-1i32`.

**Verify:** `blood check` passes.

## Changes of Blood itself that you may see

- `sql.where_all` and `sql.and_all` put brackets around every condition: `WHERE ("id" = ?)`. The rows are the same. A test
  of yours that compares SQL text needs the new text.
- `std.os.from_raw` and the operations of `watch.Watch` need `std.os.Libc`. An app that only uses Kardio does not call them.
- The complete list is in the [release notes of Blood 0.0.29](https://github.com/anomalyco/blood/releases/tag/v0.0.29).
