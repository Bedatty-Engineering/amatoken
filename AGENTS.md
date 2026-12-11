<table border="0" cellspacing="0" cellpadding="0">
  <tr>
    <td><img src="https://github.com/Bedatty-Engineering.png" width="72" alt="Bedatty Engineering" /></td>
    <td><h1>amatoken agent guide</h1></td>
  </tr>
</table>

Repository guidance for agents working on amatoken, a self-hosted dashboard for AI coding-session usage and cost.

## Project boundaries

- Keep ingestion local and read only except for the documented Claude session export/import and deletion operations. Codex session history and model metadata are read-only inputs.
- Do not transmit session contents, prompts, or message records to external services. OpenRouter integration is for model pricing only.
- Keep RTK history and Codex model metadata optional; the application must continue to work when either source is unavailable.
- Preserve the single-binary Go server, embedded static UI, SQLite storage, and Docker-based installation model unless the requested change explicitly expands scope.
- Do not add real session data, secrets, or private paths from a user's machine to fixtures, logs, screenshots, or documentation.

## Architecture and implementation

- `cmd/server/` wires configuration, ingestion, storage, pricing, and HTTP serving.
- `internal/ingest/` parses and scans Claude and Codex JSONL sources; preserve idempotent ingestion and resume offsets.
- `internal/storage/` owns SQLite initialization, migrations, and persistence. Add schema changes as ordered migrations.
- `internal/pricing/` owns providers, registry rules, and cost calculation. Manual pricing must remain distinct from synced and seed data.
- `internal/httpapi/` owns routes and handlers; the UI is embedded from `internal/httpapi/static/`.
- `internal/rtkgain/` reads optional RTK telemetry without making it a startup dependency.
- Keep dependencies small and use the existing Go standard-library and package patterns where practical.

## Documentation standard

Keep `README.md` a useful entry point for users and contributors. It should explain the product, current capabilities, install/run/update/uninstall paths, local development, configuration, API surface, and repository layout. Keep safety and mount-permission notes accurate. Use Mermaid diagrams with relevant emojis when they clarify data flow or deployment. Update the README when commands, inputs, routes, data sources, or supported behavior change. Keep release mechanics in `docs/RELEASE.md` and update it alongside release workflow changes.

## Validation

Run focused Go tests for the changed package, then the full Go suite when feasible:

```bash
go test ./...
```

When changing the embedded dashboard or migrations, verify the server tests and a local/container build as appropriate. The GitHub workflows also build release binaries for Linux and macOS and publish a multi-architecture container image; do not claim release artifacts were validated by a unit test alone.

## Release and workflow rules

- Follow Conventional Commits; semantic-release derives versions and changelog sections from commit history.
- Preserve the `main` stable and `dev` alpha channel model documented in [docs/RELEASE.md](./docs/RELEASE.md).
- Keep the local release and build workflows' distinct responsibilities: release creation uses the shared modules-hub components; published releases trigger artifact and container builds.
- Check the current modules-hub tier and workflow contracts before changing reusable workflow references. Keep third-party actions pinned as already configured.
- Do not run the release workflow or publish tags/images as part of ordinary validation.

## README footer

- End the repository README with the shared Bedatty Engineering footer from [the organization README](https://github.com/Bedatty-Engineering/.github/blob/main/README.md). Keep it identical across repositories.
- Do not add a separate `Credits` section just to repeat Bedatty Engineering ownership or maintainer attribution. Keep license and copyright notices in their own section.

## Workflow naming

- Put repository maintenance in `.github/workflows/routine.yml`, including labels, stale item handling, merged-branch cleanup, and manual backmerge when the repository uses backmerge lanes.
- Keep this file as a thin caller of `modules-hub` at the repository tier.
- Do not name consumer workflows `self-*`; that prefix is reserved for `modules-hub` internal entrypoints. Name other workflows after their purpose.
