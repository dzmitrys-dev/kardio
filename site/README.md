# Kardio site

Source of <https://dzmitrys-dev.github.io/kardio/>: a landing page and docs built with Astro and
Starlight. A push to `main` that touches `site/` publishes it.

```sh
npm ci
npm run dev      # local preview
npm run build    # build and check every local link
npm run record   # refresh recorded CLI output; needs ../kardio-bin
```

Nothing on the site is typed in by hand if it can be recorded:

- `demo/shop/` is a real Kardio app. Code samples are read from its files.
- `src/recorded/` holds real output of `kardio` for that app. CI fails if it is stale.
- `src/data/status.ts` is the one list of what works and what is planned.

After a change to the CLI, run `blood build kardio_cli.cli.main -o ./kardio-bin` in the repository root,
then `npm run record` here, and commit both.
