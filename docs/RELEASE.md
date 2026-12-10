# Release pipeline

amatoken uses [semantic-release](https://semantic-release.gitbook.io/) with
shared release composites from
[`Bedatty-Engineering/modules-hub@tier-1`](https://github.com/Bedatty-Engineering/modules-hub).
Versions and changelogs come from **Conventional Commits**. Stable release
assets are built before publication and attached while the GitHub Release is
still a draft, so immutable releases include all four binaries and checksums.

## Branch model

| Branch | Channel | Tag format |
|---|---|---|
| `main` | `latest` (stable) | `vX.Y.Z` |
| `dev`  | `alpha` (prerelease) | `vX.Y.Z-alpha.N` |

A merge to `dev` produces an alpha; a merge to `main` produces (or promotes to)
a stable release. The `v<MAJOR>` floating tag (e.g. `v1`) is updated only on
stable releases on `main`.

## Commit conventions

Release type is decided from commit type:

| Type | Effect |
|---|---|
| `feat:` | minor bump |
| `fix:` / `perf:` / `refactor:` | patch bump |
| `<type>!:` or `BREAKING CHANGE:` footer | major bump |
| `docs:` / `style:` / `test:` / `chore:` / `ci:` | no release |

Use `feat(scope): …` to give the changelog a section.

## Files in the repo

| Path | Purpose |
|---|---|
| `release.config.js` | semantic-release config with branch-aware plugin selection. |
| `package.json` + `package-lock.json` | semantic-release toolchain (devDeps only — not shipped). |
| `.github/workflows/validate.yml` | Caller — invokes `modules-hub` PR/push validation for hygiene and workflow checks. |
| `.github/workflows/release.yml` | Local release workflow for `main` / `dev`; reuses `modules-hub` composites and installs Go before semantic-release prepares stable assets. |
| `.github/workflows/build.yml` | Triggers when a GitHub Release is published and pushes the multi-arch Docker image to GHCR. |
| `scripts/build-release-assets.sh` | Builds the four cross-platform binaries and SHA-256 files during semantic-release `prepare`. |
| `CHANGELOG.md` | Generated and committed by semantic-release. |

## One-time setup (repo admin)

The release workflow uses the shared `REPOSITORY_OPERATOR` bot secret and two GPG
secrets configured under **Settings → Secrets and variables → Actions**:

### `GPG_PRIVATE_KEY` + `GPG_PASSPHRASE`

semantic-release commits the changelog, and the release composite signs that
commit so the release tag/commit show as **Verified** in GitHub.

Generate a key dedicated to this bot identity:

```bash
gpg --batch --gen-key <<EOF
%echo Generating amatoken release key
Key-Type: ed25519
Key-Curve: ed25519
Key-Usage: sign
Subkey-Type: ed25519
Subkey-Curve: ed25519
Subkey-Usage: sign
Name-Real: amatoken-release
Name-Email: amatoken-release@users.noreply.github.com
Expire-Date: 2y
Passphrase: <pick-something>
%commit
EOF

# Export armored private key
gpg --armor --export-secret-keys amatoken-release@users.noreply.github.com > /tmp/release.key

# Export armored public key and add it to the GitHub account used for release signing.
gpg --armor --export amatoken-release@users.noreply.github.com
```

Push to repo secrets:

```bash
gh secret set GPG_PRIVATE_KEY --repo Bedatty-Engineering/amatoken < /tmp/release.key
gh secret set GPG_PASSPHRASE  --repo Bedatty-Engineering/amatoken --body "<the-passphrase>"
shred -u /tmp/release.key
```

> The public key must be attached to `bedatty-bot` so release commits show as
> Verified.

### Branch protection

If `main` has branch protection enabled, allow the bot user to bypass required
status checks for the changelog commit, or exclude `[skip ci]` commits from
the protected paths. Otherwise the post-release commit will be rejected.

## How a release happens

1. PR is merged to `dev` or `main`.
2. `release.yml` checks out with the bot token, imports the GPG key, installs Go,
   and invokes the shared `modules-hub` release composites.
3. For a stable release, semantic-release builds `linux/{amd64,arm64}` and
   `darwin/{amd64,arm64}` binaries plus SHA-256 files during `prepare`.
4. The GitHub plugin creates a draft, uploads the generated files, then
   publishes the release. The floating `v<major>` tag is updated afterward.
5. Publishing triggers `build.yml`, which builds and pushes the multi-arch image
   to `ghcr.io/Bedatty-Engineering/amatoken`.

## Local sanity check (no publish)

To verify the toolchain installs correctly without releasing:

```bash
npm ci
npx semantic-release --dry-run --no-ci
```

`--dry-run` prints what *would* be released and exits cleanly.
