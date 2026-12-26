# Authorization for Kardio

Research note, 2026-12-27. Nothing here was compiled or benchmarked. "Verified" means read in the linked source.

## Conclusion

The author writes one plain boolean Blood function per rule. That function is the in-memory check. `kardio` reads its body and generates the matching SQL filter plus a test that the two agree. The same function then serves actions, lists, jobs, channels and admin.

This fits AUTHZ-01 (pure policy functions, default deny) and does not depend on `linq`.

## Verified facts

### CanCanCan

| Topic | Finding |
|---|---|
| Conditions | Hash conditions serve both `can?` and [`accessible_by`](https://github.com/CanCanCommunity/cancancan/blob/develop/docs/fetching_records.md). Keys must be [columns or associations](https://github.com/CanCanCommunity/cancancan/blob/develop/docs/hash_of_conditions.md) |
| Blocks | A block-only rule makes `accessible_by` [raise](https://github.com/CanCanCommunity/cancancan/blob/develop/lib/cancan/ability/rules.rb). The fix is [hand-written SQL beside the block](https://github.com/CanCanCommunity/cancancan/blob/develop/docs/define_abilities_with_blocks.md) |
| Loading | `load_and_authorize_resource` [loads and authorizes the record](https://github.com/CanCanCommunity/cancancan/blob/develop/docs/controller_helpers.md) before the action |
| Class checks | `can? :read, Project` [ignores conditions](https://github.com/CanCanCommunity/cancancan/blob/develop/docs/check_abilities_mistakes.md) |
| Rule order | Matching rules are [reversed](https://github.com/CanCanCommunity/cancancan/blob/develop/lib/cancan/ability/rules.rb), so order matters. The docs advise [granting, not removing](https://github.com/CanCanCommunity/cancancan/blob/develop/docs/define_abilities_best_practices.md) |
| NULL | A conditional `cannot` [does not remove NULL rows](https://github.com/CanCanCommunity/cancancan/blob/develop/docs/cannot.md) |
| Fields | [Attribute rules](https://github.com/CanCanCommunity/cancancan/blob/develop/docs/accessible_attributes.md) exist, but conditions see stored values, not submitted ones |
| SQL | The [docs](https://github.com/CanCanCommunity/cancancan/blob/develop/docs/sql_strategies.md) call `left_join` + `DISTINCT` the default and warn about its cost. The [code](https://github.com/CanCanCommunity/cancancan/blob/develop/lib/cancan/config.rb) defaults to `subquery` on ActiveRecord 5+. `EXISTS` variants exist |
| Size | Large apps are told to [split abilities per model](https://github.com/CanCanCommunity/cancancan/blob/develop/docs/split_ability.md) |

### Alternatives

| Tool | One rule for check and list? | Worth borrowing |
|---|---|---|
| [Pundit](https://github.com/varvet/pundit/blob/main/README.md) | No, separate `Scope` | "Was it authorized?" hooks, described as not a failsafe |
| [Action Policy](https://actionpolicy.evilmartians.io/llms-full.txt) | No, separate scopes | Failure reasons, [versioned cache keys](https://actionpolicy.evilmartians.io/guide/caching) |
| [Laravel](https://laravel.com/docs/12.x/authorization) | No list feature found | `denyAsNotFound` |
| [Phoenix scopes](https://phoenix.hexdocs.pm/scopes.html) | Ownership filter only | Scope as first argument; out of scope gives 404 |
| [Bodyguard](https://bodyguard.hexdocs.pm/readme.html) | No, separate callbacks | Little new |
| [django-rules](https://github.com/dfunckt/django-rules) | No filtering documented | Composable predicates |
| [django-guardian](https://django-guardian.readthedocs.io/en/stable/userguide/performance/) | Per-object rows | Prefetch; real foreign keys at scale |
| [CASL + Prisma](https://github.com/stalniy/casl/blob/master/packages/casl-prisma/README.md) | **Yes**: one condition, interpreted in memory or sent as `where` | Fails closed when no rule matches |
| [Cerbos](https://www.cerbos.dev/blog/filtering-database-results-with-cerbos-query-plans) | **Yes**, through a query plan | Always allowed / always denied / conditional |
| [OPA](https://www.openpolicyagent.org/docs/filtering/partial-evaluation) | **Yes**, partial evaluation to SQL | A documented [safe fragment](https://www.openpolicyagent.org/docs/filtering/fragment) |
| Oso | The open-source library is [archived](https://github.com/osohq/oso). Cloud [returns SQL](https://www.osohq.com/docs/develop/facts/local-authorization.md) | SQL runs in the app's own database |
| Cedar | Partial evaluation is [experimental](https://docs.rs/cedar-policy/latest/cedar_policy/struct.PolicySet.html); no SQL adapter found | [Formal analysis](https://aws.amazon.com/blogs/opensource/introducing-cedar-analysis-open-source-tools-for-verifying-authorization-policies) with counterexamples |
| [OpenFGA](https://openfga.dev/docs/interacting/search-with-permissions) | IDs or batch checks; ID lists suit about 1,000 objects | Deep sharing graphs |
| [Casbin](https://casbin.apache.org/docs/data-permissions/) | Batch checks, or a query filter | Little new |
| [PostgreSQL RLS](https://www.postgresql.org/docs/current/ddl-rowsecurity.html) | Yes, inside the database | Second barrier. Owners bypass it unless forced; sub-selects can race |

### Blood and linq

- A stored closure [cannot capture](https://github.com/anomalyco/blood/blob/v0.0.23/docs/guide/language.md), and `match` is exhaustive.
- A deriver sees a function's signature and doc comment. [`std.meta`](https://github.com/anomalyco/blood/blob/v0.0.23/std/meta.blood) offers no way to read its body, so a derive cannot turn a function into SQL.
- Derives on plain functions do exist: [`@derive(http.Route)`](https://github.com/anomalyco/blood/blob/v0.0.23/pkg/http/app/route.blood), with attributes on parameters. Kardio's [implementation notes](https://github.com/dzmitrys-dev/kardio/blob/main/docs/IMPLEMENTATION-NOTES.md) should mention this.
- A struct with `priv` fields can be built [only in its own namespace](https://github.com/anomalyco/blood/blob/v0.0.23/docs/guide/language.md).
- [`sql.Query`](https://github.com/anomalyco/blood/blob/v0.0.23/pkg/sql/query.blood) has private fields, so a predicate cannot be inspected or run in memory.
- `linq.sql` is [not written yet](https://github.com/dzmitrys-dev/linq-blood-lang). Its [design](https://github.com/dzmitrys-dev/linq-blood-lang/blob/main/.planning/phases/05-typed-sql-builder-core/05-CONTEXT.md) builds on `sql.Query`. It targets Blood 0.0.24; Kardio targets 0.0.23.
- `sql.eq(col, None)` [binds NULL](https://github.com/anomalyco/blood/blob/v0.0.23/pkg/sql/clause.blood) and does not emit `IS NULL`.

## Inference: the design

### One rule, two forms

| Option | Author writes | Verdict |
|---|---|---|
| **A. Boolean function; `kardio` generates SQL from its body** | One expression | Recommended. The check is native code |
| B. Rule tree built from typed combinators | A small DSL | Fallback. Needs no parser, but is interpreted per check |
| C. Rule as a string in a derive attribute | A string | Rejected: poor editor support |

Kardio already parses route and job declarations, so option A extends an existing mechanism.

```blood
// SKETCH, not compiled. app/policies/post.blood
fn Post.can_read(p: Post, a: Actor) -> bool {
    p.published || p.owner_id == a.id || a.role == .Editor
}
```

The generator resolves actor-only parts first and returns `All`, `None` or `Where(sql.Query)`. These must be distinct cases: an empty query means "no `WHERE`", which would fail open.

**v1 fragment:** boolean fields, comparisons, `&&`, `||`, `!`, `match` on enums, `Option` tests, and membership in a list held by the actor. Anything else is "check-only": it still guards single records, but using it for a list is a `kardio check` error until the author supplies the SQL form.

### Why the two forms agree

SQL has [three truth values](https://www.postgresql.org/docs/current/functions-logical.html), and `WHERE` treats UNKNOWN as false. Replacing UNKNOWN with false commutes with `AND` and `OR`, but not with `NOT`. So:

1. Push every `NOT` down to the comparisons.
2. Make each comparison agree on its own. For example, `!=` on a nullable column gains `OR col IS NULL`, as [EF Core does](https://learn.microsoft.com/en-us/ef/core/querying/null-comparisons).
3. Agreement of the whole rule follows by induction.

This is an argument, not a machine-checked proof. Generated differential tests should back it, using [`pkg/verify`](https://github.com/anomalyco/blood/blob/v0.0.23/pkg/verify/README.md).

| Hazard | v1 rule |
|---|---|
| Floats | Excluded: PostgreSQL treats [NaN as equal to NaN](https://www.postgresql.org/docs/current/datatype-numeric.html) |
| Text patterns | Excluded: SQLite `LIKE` [ignores ASCII case](https://www.sqlite.org/lang_expr.html) |
| Text ordering | Excluded: depends on collation |
| Time | `now` is a value passed to both forms, never SQL `now()` |
| Joins | Use actor facts (`team_ids`) first; `EXISTS` later |

### What the author writes

| Task | By hand | Files touched |
|---|---|---|
| Define a rule | One function, one expression | 1 |
| New resource | Nothing: `kardio gen resource` writes an owner-only policy | 0 |
| Guard an action | A parameter type instead of `id: u64` | 0 extra |
| Filter a list | A parameter type | 0 extra |
| Test the role matrix | Nothing: review a generated snapshot | 0 written, 1 reviewed |
| Override | A hand-written SQL form or manual `require` | 1 |

```blood
// SKETCH, not compiled
fn update_post(post: kardio.Can<Update, Post>, body: kardio.Json<PostInput>) -> ...
fn list_posts(posts: kardio.Visible<Post>, page: PageParams) -> ...
```

The generated wrapper loads the record with the rule in the same query, so there is no extra round trip. `Can` has private fields, so app code cannot forge it. If signatures stay in both the route table and the action file, each guard costs two edits; one should be generated from the other.

A snapshot shows that access changed, not that it is right. Sensitive rules still need hand-written expectations.

### What can be checked statically

| Check | Mechanism |
|---|---|
| Mutating route has a guard | `kardio check`; `public` must be explicit |
| No unscoped tenant query | Generated operations require `Can`, `Visible` or an explicit system scope; raw SQL is only reported |
| New role not handled | Exhaustive `match`, unless `_` is used |
| Shadowed rules | Cannot occur: rules only grant, and order is irrelevant |
| Always-true or always-false rules | Simple cases in v1; full analysis needs a solver, as in Cedar |
| Who can do what | `kardio map`: all / none / condition, per role and action |
| Why denied | Generated trace of the failed comparisons; dev and logs only |

### High load

- **Checks:** a check on a loaded record is a few comparisons, so caching decisions is unnecessary. Load actor facts once per request instead.
- **Lists:** one query with the rule in `WHERE`. Index the columns used in rules.
- **Sessions:** store the user ID and an access version, not permissions. A role change bumps the version.
- **Writes:** put the rule in the `UPDATE` itself through [`where_query`](https://github.com/anomalyco/blood/blob/v0.0.23/pkg/sql/update.blood), closing the gap between check and write.
- **New enemy problem:** [Zanzibar](https://www.usenix.org/system/files/atc19-pang.pdf) defines it as applying old permissions to new content. Reading permissions and content in one primary-database snapshot avoids it. Replicas, caches and open sockets bring it back, so channels must recheck when the version changes.

### Model fit

RBAC and ABAC cover v1: roles and attributes are both plain fields. Simple ReBAC works through actor facts. Deep or recursive sharing belongs in OpenFGA or SpiceDB.

## Recommendation

| Stage | Scope |
|---|---|
| Phase 3 | Model metadata, plus an entry point that accepts an extra `sql.Query` filter |
| Phase 5, core | `require`, default deny, `Can`, `Visible`, route checks (AUTHZ-01..03) |
| Phase 5, optional package | SQL generation, agreement tests, matrix, explain |
| Phase 4 or later | `linq.sql` accepts the same filter; not a blocker |
| Phase 8 | Admin uses the same rules for lists, buttons and actions (ADMIN-05) |
| Later | `EXISTS` relations, field masking, RLS generation, solver analysis, external engines |

**Opting out:** without the package, apps write policy functions and SQL filters by hand; the core guards still apply. An external engine implements one service returning a decision or a list plan (`All`, `None`, `Where`, `Ids`).

### Testable requirements

1. A rule is one pure Blood function; no registration is needed.
2. A resource without a rule denies every action.
3. A mutating route without a guard or explicit `public` fails `kardio check`.
4. `Can` and `Visible` cannot be constructed in app code.
5. For every rule in the fragment, the check and the SQL agree on generated rows, including NULLs, on SQLite and PostgreSQL.
6. A rule outside the fragment cannot filter a list without a supplied SQL form, and that form gets the same agreement test.
7. `None` returns no rows without querying; it never becomes an empty filter.
8. Listing N records runs no per-record permission query.
9. Updates and deletes include the rule in their `WHERE`.
10. Denied records return 404 by default; 403 is opt-in.
11. `kardio map --json` lists role, action and condition for each resource.
12. A changed access matrix fails the tests until the snapshot is accepted.
13. Actions, jobs, channels, hub and admin call the same rule.
14. Removing the optional package leaves the core guards working.

### Risks

- The generator must understand part of Blood's expression syntax and follow its changes.
- A bug in generated SQL is a security bug, so requirement 5 must gate releases.
- `OR`-heavy rules may use indexes poorly.
- Raw SQL bypasses everything except RLS.

## Not verified

- That the sketches compile, including marker types in `Can<Update, Post>`.
- That `pkg/verify` closures can run database queries; its published signatures declare no services.
- Any performance figure for Kardio.
- SpiceDB and Cerbos behaviour beyond their documentation.

## Questions for the owner

1. Is reading function bodies in `kardio` acceptable, or is the typed combinator form preferred?
2. Should the guards be core and only SQL generation optional, as proposed?
3. Is 404 the right default for denied records?
4. Should v1 exclude joins and rely on actor facts?
5. When does Kardio move to Blood 0.0.24, which `linq` needs?
