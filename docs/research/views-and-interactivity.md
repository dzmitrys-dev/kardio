# Views, interactivity and drop-in JavaScript

Research note, 2026-12-27, Blood 0.0.24. **[I]** marks inference. Code marked *compiled* was built and run.
All other code is a sketch.

## Short answer

- **Default:** full HTML pages over HTTP. A small Kardio script updates parts of a page by requesting the same routes. Without JavaScript, links and forms still work.
- **Script:** write our own, with Idiomorph embedded. Target: 10 KB gzipped [I]. If the prototype fails, embed htmx 4 behind the same Blood helpers.
- **LiveView style:** not in v1. Live updates send a "refresh" signal, and the browser fetches the page again.
- **Rendering modes:** server (default), static, client. Deferred parts and islands are components, not modes.
- **Scaffold:** `gen resource` writes four view files the app owns. Fields, controls and pagination stay in the library.
- **"Native Blood" means HTML from `pkg/html`.** Blood's own UI toolkit paints on a canvas, so it does not fit
  public pages or the admin panel today.
- **Admin:** same components, no Alpine.
- **Plan:** split Phase 5 into 5, 5.1 and 5.2.

## Why today's views look like this

- Phase 1 apps are deliberately stdlib-only (D-05), so templates push strings and cannot use `pkg/html`.
- `gen resource` writes one placeholder view, a `get` and a `create` action. It writes no list, form, edit or delete.

## Can Blood's own UI toolkit draw the pages?

Blood has a UI toolkit, `pkg/ui`, and it runs in a browser through `pkg/ui/web`. I built a small app with a
heading, a paragraph, a field and a button, and ran it in headless Chromium.

| Question | Finding |
|---|---|
| How it draws | WebGPU or Canvas 2D. The page has no text: `innerText` was empty and browser search found nothing |
| Search engines | Get no text from the app |
| Screen readers | Saw only the field and the button ([#7685](https://github.com/anomalyco/blood/issues/7685) is open) |
| Other open bugs | Multi-line editor ([#2815](https://github.com/anomalyco/blood/issues/2815)), touch scrolling ([#5880](https://github.com/anomalyco/blood/issues/5880)), Ctrl shortcuts ([#5878](https://github.com/anomalyco/blood/issues/5878)), images ([#5875](https://github.com/anomalyco/blood/issues/5875)), data from the page ([#2380](https://github.com/anomalyco/blood/issues/2380)) |
| Size | About 1 MB, 350 KB gzipped |
| Plans for HTML output | None found |

So views are server-rendered HTML in Blood, through `pkg/html`. That is typed Blood code with no second template
language, and it works today. Check the toolkit again when those bugs are closed.

**Blood in the browser as WebAssembly works as an island.** An email validator is 12 KB gzipped, and a page renderer
53 KB. The same view function gave the same HTML on the server and in WebAssembly (run in Node, not in a page). There is
no DOM package, so an island needs some JavaScript glue. This is an option for later, not part of a phase.

**A view in `pkg/html`** (compiled):

```blood
pub fn index(posts: Vec<Post>) -> html.Html {
    let rows = html.each(posts) { p => html"""
        <li><a href="/posts/${p.id}">${p.title}</a>${html.when(!p.published) { => html" <em>draft</em>" }}</li>
        """ }
    let list = if posts.is_empty() { html"<p>No posts yet.</p>" } else { html"<ul>$rows</ul>" }
    layout("Posts", html"""
    <h1>Posts</h1>
    $list
    <a href="/posts/new">New post</a>
    """)
}
```

A `<script>` in a title was escaped in text and in attributes, and a `javascript:` link became `about:invalid`. A page
with 100 rows took 269 allocations.

## Findings

**Scaffolds**
- Rails writes [17 files](https://guides.rubyonrails.org/command_line.html), including `_form` and `_post` partials.
- Phoenix `gen.live` writes [three views](https://phoenix.hexdocs.pm/Mix.Tasks.Phx.Gen.Live.html): index, show and one form. Shared controls sit in one components file, which 1.8 [cut to the main building blocks](https://www.phoenixframework.org/blog/phoenix-1-8-released).
- Django 6.0 added [named partials](https://docs.djangoproject.com/en/6.0/releases/6.0/) that can be rendered alone.

**HTML over HTTP**
- Turbo can [refetch a page and morph the changes](https://turbo.hotwired.dev/handbook/page_refreshes). thoughtbot found that morphing [breaks JavaScript editors and reopens closed elements](https://thoughtbot.com/blog/turbo-morphing-woes), and advises against it as a global default.
- [htmx 4.0](https://four.htmx.org/announcements/2026-08-28-htmx-4.0.0-is-released) shipped in August 2026. It stays on the npm `next` tag until early 2027.
- Laravel Precognition runs [validation but not the controller](https://laravel.com/docs/precognition). Unpoly has [a similar mode](https://unpoly.com/up-validate).

**State on the server**
- Blazor Server needs [about 250 KB per minimal circuit](https://learn.microsoft.com/en-us/aspnet/core/blazor/host-and-deploy/server/?view=aspnetcore-10.0). Its Azure and Kubernetes guidance uses session affinity.
- LiveView figures are anecdotal: [40 KB](https://forum.elixirforum.com/t/the-costs-of-liveview/35874) at best, [100 KB–1 MB](https://elixirforum.com/t/how-do-i-reduce-ram-usage-with-phoenix-liveview-socket/45663) in one app.
- LiveView [may lose state on deploy](https://phoenix-live-view.hexdocs.pm/deployments.html). Its docs advise keeping state in the URL or database.
- LiveView keeps SEO because the [first render is normal HTML](https://phoenix-live-view.hexdocs.pm/Phoenix.LiveView.html). Kardio gets this by default.

**SEO**
- Google calls server or pre-rendering [still a great idea](https://developers.google.com/search/docs/crawling-indexing/javascript/javascript-seo-basics), because not all bots run JavaScript. It finds links only in `<a href>`.
- Vercel found that [GPTBot and ClaudeBot do not run JavaScript](https://vercel.com/blog/the-rise-of-the-ai-crawler). That data is from 2024. A [2026 log study](https://tygartmedia.com/do-ai-crawlers-render-javascript-server-log-white-paper/) mostly agrees, but it is self-published.

**Browser features**
- [Invoker commands](https://developer.mozilla.org/en-us/docs/web/api/invoker_commands_api) open dialogs without script. They work in all major browsers since December 2025.
- [Popover](https://developer.mozilla.org/en-US/docs/Web/API/Popover_API) works since January 2025. [`:user-invalid`](https://developer.mozilla.org/en-US/docs/Web/CSS/:user-invalid) is widely available.
- [Cross-document view transitions](https://caniuse.com/cross-document-view-transitions) reach about 90% of users.
- [Customizable select](https://caniuse.com/customizable-select) and [speculation rules](https://developer.mozilla.org/en-US/docs/Web/API/Speculation_Rules_API) are not universal. Use them only as extras.

**Blood**
- [`pkg/html`](https://github.com/anomalyco/blood/blob/v0.0.24/pkg/html/README.md) escapes by context and rejects values inside `on*` attributes.
- `html"..."` hides errors: a malformed template returns empty HTML. `html.strict"..."?` reports them. Kardio should use only the strict form [I].
- Plain `Html` is refused inside `<select>`, so options need a library component.

## Comparison

Cells without a source above are [I].

| | (a) HTML over HTTP | (b) Live server state | (c) SPA | (d) Islands | (e) Blood wasm island |
|---|---|---|---|---|---|
| Author code | Low | Lowest for rich state | High, two languages | Medium | Unknown |
| Without JS, SEO | Works | First render only | Needs SSR | Page works, island does not | Needs SSR |
| Server cost per idle user | None; one SSE connection if live | Memory per tab | None | None | None |
| Latency | One request per action | One round trip per event | Local | Local | Local after download |
| Offline | No | No | Possible | Partly | Possible |
| Deploy or restart | Nothing to lose | State lost or restored | Version mismatch | Asset mismatch | Asset mismatch |
| Tests | In-memory HTTP | Needs a session harness | Browser | Browser for the island | Unknown |
| Many servers | Any server | Affinity or state store | Any server | Any server | Any server |
| Security | Normal request checks | [Recheck on mount and event](https://phoenix-live-view.hexdocs.pm/security-model.html) | API checks | Props are public | Code is public |

For scale, Leptos reports [24 KB to 355 KB of uncompressed wasm](https://book.leptos.dev/islands.html) for tiny apps.

## Recommended design

### Interactivity

1. A handler always returns a full page.
2. A helper marks a link or form as updating a **region**, an element with an `id`.
3. The script fetches the same URL, picks that region and morphs it.
4. Later, the server may skip the layout for such requests, with a correct `Vary` header.

Normal navigation stays native, with view transitions. This avoids most of the history, scroll and script problems of a client router [I].

| Case | Author writes | Without JS |
|---|---|---|
| Live validation | Nothing; `ui.fields` does it | Errors after submit |
| Search, filter, pagination | `region: "posts"` | Normal GET |
| Inline edit | Link to the edit page with a region | Edit page |
| Dependent select | `refresh_on: f.country` | "Update" button |
| Dialog, toast | `ui.dialog`, flash message | Page, flash message |
| Sortable | `ui.sortable` | Up and down buttons |
| Upload progress | `ui.file` | Normal upload |
| Optimistic change | `ui.toggle` only | Submit button |
| Live update | `ui.live(topic)` (Phase 9) | Reload |

Live validation decodes and validates the field but never calls the handler. Database checks such as uniqueness run on submit.

### Which script

| Option | Size | Licence | Strict CSP |
|---|---|---|---|
| [Idiomorph 0.9](https://github.com/bigskysoftware/idiomorph) | [12 KB min](https://data.jsdelivr.com/v1/packages/npm/idiomorph@0.9.0?structure=flat); 4.1 KB gzipped claimed | [0BSD](https://registry.npmjs.org/idiomorph/latest) | Not checked |
| [htmx 4.0](https://four.htmx.org/docs) | [36.7 KB min](https://data.jsdelivr.com/v1/packages/npm/htmx.org@4.0.0?structure=flat) | [0BSD](https://registry.npmjs.org/htmx.org/next) | Yes, without `hx-on`, filters and `js:` |
| Turbo 8 | [204 KB unminified](https://data.jsdelivr.com/v1/packages/npm/@hotwired/turbo@8.0.23?structure=flat) | [MIT](https://registry.npmjs.org/@hotwired/turbo/latest) | Not checked |
| [Datastar](https://data-star.dev/) | 12.5 KB claimed | Not checked | [Needs its nonce mode](https://data-star.dev/reference/security) |

Our own script fits because authors call typed Blood helpers, not a second attribute language [I]. htmx remains a drop-in choice.

### LiveView-style mode

Not now. At 250 KB each, 10,000 open tabs need about 2.5 GB. A deploy also drops them all at once.

"Rerun the view and diff it" already happens over HTTP, with state in the URL and form. Holding state on the server would also need:

- a serialisable state type and typed events;
- ordered events per connection, each using a worker;
- a [static/dynamic split](https://phoenix-live-view.hexdocs.pm/assigns-eex.html) in `pkg/html`;
- recovery after reconnect, and access checks on every event.

Decide after Phase 10, as an optional package, if real screens cannot be built otherwise.

### Rendering modes

The handler's return type sets the mode, so the route table does not change.

| Return type | Meaning | `kardio check` |
|---|---|---|
| `kardio.Html` (default) | Rendered per request | Metadata required if indexable |
| `kardio.StaticHtml` | Rendered at build | `needs` must be empty |
| `kardio.ClientHtml` | Empty shell plus script | Always `noindex`, never in the sitemap |

- `ui.defer(route)` shows a fallback and loads the part with a second GET, like Astro's [server islands](https://docs.astro.build/en/guides/server-islands/). It suits synchronous handlers. Chunked streaming can wait.
- `ui.island(...)` mounts a JavaScript component.

**SEO rules**
- An indexable route may not return `ClientHtml`.
- Title, description, canonical and JSON-LD are in the first HTML.
- Main heading and text may not sit only in a deferred part or island. A generated test renders the page to check this.
- Links are real `<a href>`. Missing records return 404, not an empty 200.
- Static pages cannot carry a fresh CSP nonce, so they use external scripts or hashes [I].

### Sketches (not compiled)

```toml
[views]
theme = "default"            # tokens come from app/assets/app.css

[assets.modules]
chart = { file = "vendor/chart.js", version = "4.5.0" }  # hash is recorded
```

```text
get    "/posts"          => list_posts
get    "/posts/new"      => new_post
post   "/posts"          => create_post
get    "/posts/:id"      => get_post
get    "/posts/:id/edit" => edit_post
patch  "/posts/:id"      => update_post
delete "/posts/:id"      => delete_post
```

HTML forms cannot send PATCH or DELETE, so `ui.form` posts a hidden method field.

```blood
// app/views/posts/index.blood
pub fn index(page: kardio.Page<app.Post>, q: str) -> html.Html fails { html.Error } {
    let rows = html.each(page.items, item)?
    app.views.layout("Posts", html.strict"""
        <h1>Posts</h1>
        ${ui.link_button(routes.new_post(), "New post")}
        ${ui.search(routes.list_posts(), q, region: "posts")}
        <section id="posts">
            ${ui.list(rows, empty: "No posts yet")}
            ${ui.pagination(page)}
        </section>
    """?)
}

// app/views/posts/form.blood: used by new and edit
pub fn form(f: kardio.Form<app.Post>) -> html.Html fails { html.Error } {
    app.views.layout(f.title(), ui.form(f, ui.fields(f)))
}

// app/actions/create_post.blood
pub fn create_post(f: kardio.Form<app.Post>) -> kardio.Html
    needs { kardio.Db } fails { kardio.DbError, html.Error }
{
    match f.value() {
        .Ok(input) => {
            let post = kardio.Db.insert_post(input)?
            kardio.redirect(routes.get_post(post.id), flash: "Post created")
        }
        .Err(_) => kardio.invalid(app.views.posts.form(f)?)   // 422, input kept
    }
}
```

## Generated files

`kardio gen resource Post` creates 14 files and updates the route table:

| Files | Content |
|---|---|
| `app/models/post.blood`, one migration | Fields and rules |
| `app/actions/`: `list_posts`, `get_post`, `new_post`, `create_post`, `edit_post`, `update_post`, `delete_post` | One handler each |
| `app/views/posts/`: `index`, `show`, `form`, `item` | Pages and the row partial |
| `tests/post_tests.blood` | CRUD, 422, 404, empty list, CSRF, last page |

- `kardio new` also writes `app/views/layout.blood` and `app/assets/app.css`.
- **In the library:** controls, field errors, flash, pagination, empty state, delete dialog, error pages, base CSS and script. `kardio eject ui.pagination` copies one of them into the app.

**Adding a field.** `kardio gen field Post subtitle:str` changes the model and writes a migration. `ui.fields(f)` shows the field at once. If the author lists fields by hand, Kardio prints a patch and never overwrites. Ejected files keep their original for a three-way merge.

## Components and design

- One CSS file with custom properties for colour, space, radius and type. Dark mode follows the system and can be switched.
- Every control has a label, linked error text, visible focus and keyboard use.
- **Tailwind is optional**, through its [standalone CLI](https://tailwindcss.com/blog/standalone-cli), which needs no Node.js. Components do not depend on it.
- Admin adds only a denser theme and a table layout.

## Drop-in JavaScript

| Level | Support | Not promised |
|---|---|---|
| 1. Script or web component | Files in `app/assets`, copied locally, an [import map with integrity](https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/script/type/importmap), CSP nonce | npm dependency resolution |
| 2. Island | `ui.island("Chart", props)`. The module exports `mount(element, props)`. Small adapters for React, Vue and Svelte. Morphing skips islands. | Server rendering of these components |
| 3. Full SPA | Vite: [dev server tags, then the build manifest](https://vite.dev/guide/backend-integration), embedded in the binary. An OpenAPI client, or an optional Inertia package. | SPA pages that rank in search |

- Inertia's [protocol is open to any backend](https://laravel.com/inertia/docs/the-protocol). Its server rendering needs a Node server, which breaks the single binary.
- Vite needs Node.js on the developer's machine and in CI, never in production.
- `kardio gen types ts` writes TypeScript types for models and island props. It checks that props contain no secret fields.

## Replacing Alpine in the admin

The Alpine CSP build also [forbids arrow functions, globals and property assignments](https://alpinejs.dev/advanced/csp) in expressions, so most logic would be separate JavaScript anyway.

| Alpine use | Replacement |
|---|---|
| Menus, dropdowns | `popover` |
| Modals, two-step danger actions | `<dialog>` with invoker commands; script fallback for older browsers |
| Collapsible sections | `<details name>` |
| Tabs | Links with a region |
| Filters, sorting, search | GET form with a region |
| Touched-field errors | `:user-invalid` plus live validation |
| Busy and disabled submits | Kardio script |
| Bulk selection | Checkboxes in one form; script adds "select all" and a count |
| Foreign key combobox | `<k-combobox>` element with server search; plain select without JS |
| Three-state nullable, enums | Radio group or select |
| JSON field | Textarea with server validation; editor as an island |
| Toasts | Flash region with `role="status"` |
| Charts | Server SVG plus a data table |
| Live cards | `ui.live` |

Borrow server-side patterns from `sqlx-admin`, not its Alpine code.

## Phase plan

Phase 5 holds 25 requirements, which is too many for one phase.

**Phase 5: Views, forms, components and SEO.** `WEB-01..07`, `SEO-01..04`, `SEC-04`, `I18N-01`, `DX-03`.
*Goal: a generated resource is usable and indexable with no JavaScript.*
1. A generated resource supports create, list, edit and delete with JavaScript off.
2. Adding a field changes only the model and a migration, and the form shows it.
3. Invalid input returns 422 with values kept and errors linked to fields.
4. `kardio check` rejects an indexable `ClientHtml` route.
5. Generated pages pass an automated accessibility check in light and dark themes.

**Phase 5.1: Interactivity and drop-in JavaScript.** `WEB-08..13`.
*Goal: common interactions need no app JavaScript.*
1. Every case in the interactivity table except live updates works with no app script, and has its stated fallback.
2. Pages work under a CSP without `unsafe-eval` or `unsafe-inline`.
3. The script stays within its size budget in CI.
4. Morphing keeps focus, typed text, open dialogs and islands.
5. A React island and a web component work from local files.

**Phase 5.2: Mail, storage, cache and limits.** The other 16 requirements of today's Phase 5, unchanged. It needs Phase 5, not 5.1. Phase 6 needs 5 and 5.2.

**Phase 9** adds `HUB-06`. The hub sends only a topic signal, which also fits the 8 KB `NOTIFY` limit. Each browser refetches with its own access rights.
1. A change appears in a second browser without app JavaScript.
2. A burst of 100 changes causes a bounded number of refetches per browser.
3. After a restart, pages reconnect and catch up.

**Phase 10** adds `ADMIN-09` and removes Alpine from `ADMIN-01`, `ADMIN-03`, `ADMIN-08`, SPEC §4.12 and `PROJECT.md`. Criterion: the admin adds no second UI library, and its basic CRUD works without JavaScript.

**Phase 12** adds `API-04` and `API-05`. Criterion: a Vite SPA ships inside the release binary.

**Now, in Phase 2:** once generated apps depend on Kardio, move the two string-built templates to `html.strict`.

## Draft requirements

| ID | Requirement |
|---|---|
| WEB-04 | `gen resource` writes the files above, and they pass check, test and lint |
| WEB-05 | Inputs, limits and errors come from the model; a new field needs no view edit by default |
| WEB-06 | Library components have tokens, dark mode and accessible controls, and can be ejected one at a time |
| WEB-07 | Views use `html.strict`; check reports string-built HTML, the lenient form and `raw_trusted` |
| WEB-08 | Links and forms can update a region through the same routes, and work without JS |
| WEB-09 | Live validation reuses model rules and never runs the handler |
| WEB-10 | Deferred parts load by GET with a fallback |
| WEB-11 | The browser script has a size budget and needs no `unsafe-eval` |
| WEB-12 | Local JS modules get an import map, integrity hashes and nonces |
| WEB-13 | Islands take typed props and survive morphing |
| SEO-04 | The return type sets the rendering mode, and check enforces the SEO rules |
| HUB-06 | A live region refetches on a topic signal, with merging and random delay |
| ADMIN-09 | Admin uses the shared components, without Alpine |
| API-04 | Vite works in dev, and its build is embedded in release |
| API-05 | Inertia is an optional package without server rendering |
| LIVE-01 (v2) | Decide on server-held view state after Phase 10 |

## Refusals

- A client-side router by default.
- Server-held UI state by default.
- Node.js in production.
- A second template language.
- Loading scripts from a CDN by default.

## Risks and prototypes

| Risk | Prototype or limit |
|---|---|
| Our script grows into a framework | Build search, live validation and dialog first. Over 10 KB gzipped, or failing focus and history tests: use htmx 4. |
| A signal makes thousands of browsers refetch together | Load test with random delay, merged signals and 304 responses |
| Form derivation is not possible in Blood | Derive a form with a refined `Email` field before planning Phase 5 |
| The combobox is hard to make accessible | Test with a screen reader; keep the select fallback |
| Script tests need a browser | Run them in Kardio's CI; app tests stay in memory |
| Seven action files is much code | Measure with `DX-04`; consider library-served CRUD later |

## Not verified

- The Blood sketches in "Recommended design", including `kardio.Form`, named arguments and typed route helpers.
- Gzipped sizes, except the libraries' own claims.
- Memory per idle SSE connection in Blood.
- Browser support for the import map `integrity` key.
- WebGPU drawing, phones, Firefox and Safari for `pkg/ui/web`; WebAssembly islands inside a real page.
- Not studied in depth: Unpoly layers, Hotwire Native, Qwik, Dioxus, maud, Flux, Avo, Backpex. ActiveAdmin 4 was [still in beta](https://github.com/activeadmin/activeadmin/releases) on the page checked.
