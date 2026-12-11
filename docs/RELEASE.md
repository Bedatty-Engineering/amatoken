# Release pipeline

amatoken uses [semantic-release](https://semantic-release.gitbook.io/) through
the reusable workflows in
[`modules-hub`](https://github.com/Bedatty-Engineering/modules-hub), pinned to
`tier-1`. Versions and changelogs come from **Conventional Commits**. The shared
release workflow publishes tags and notes; this repository's build workflow
attaches binaries and publishes the container image.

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
| `.github/workflows/release.yml` | Caller — uses shared release, stable backmerge, and changelog workflows. |
| `.github/workflows/build.yml` | Triggers when a GitHub Release is published, checks out the release tag, builds binaries, uploads them to the GitHub Release, and pushes the Docker image to GHCR. |
| `CHANGELOG.md` | Updated by the shared workflow after a stable release. |

## One-time setup (repo admin)

The release workflow needs these secrets configured under
**Settings → Secrets and variables → Actions**:

### 1. `REPOSITORY_OPERATOR`

This token must authenticate as `bedatty-bot` and have write access to this
repository's contents, issues, pull requests, tags, and releases. The reusable
release, backmerge, and changelog workflows use it for automated repository
changes.

```bash
gh secret set REPOSITORY_OPERATOR --repo Bedatty-Engineering/amatoken --body "$YOUR_PAT"
```

### 2. `GPG_PRIVATE_KEY` + `GPG_PASSPHRASE`

The shared release workflow signs stable changelog commits so they show as
**Verified** in GitHub.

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

# Export armored public key (add this to bedatty-bot under Settings → SSH and
# GPG keys → New GPG key)
gpg --armor --export amatoken-release@users.noreply.github.com
```

Push to repo secrets:

```bash
gh secret set GPG_PRIVATE_KEY --repo Bedatty-Engineering/amatoken < /tmp/release.key
gh secret set GPG_PASSPHRASE  --repo Bedatty-Engineering/amatoken --body "<the-passphrase>"
shred -u /tmp/release.key
```

> The public key must be attached to `bedatty-bot`, which owns the
> `REPOSITORY_OPERATOR` token; otherwise commits won't show as Verified even
> though they're signed.

### 3. (Optional) Branch protection

If `main` has branch protection enabled, allow the bot user to bypass required
status checks for the changelog commit, or exclude `[skip ci]` commits from
the protected paths. Otherwise the post-release commit will be rejected.

## How a release happens

1. PR is merged to `dev` or `main`.
2. `release.yml` calls the shared semantic-release workflow on the matching
   branch and publishes an alpha prerelease or stable release with emoji-based
   notes.
3. After a new stable release, the shared backmerge workflow syncs `main` into
   `dev` as `bedatty-bot`. `update-changelog.yml` formats the release notes and
   adds the stable entry to `CHANGELOG.md`.
4. The published release triggers `build.yml`, which:
   - builds for `linux/{amd64,arm64}` and `darwin/{amd64,arm64}`
   - uploads `amatoken-<os>-<arch>` + `amatoken-<os>-<arch>.sha256` to the release
   - builds and pushes a multi-arch image to `ghcr.io/Bedatty-Engineering/amatoken`

## Local sanity check (no publish)

To verify the toolchain installs correctly without releasing:

```bash
npm ci
npx semantic-release --dry-run --no-ci
```

`--dry-run` prints what *would* be released and exits cleanly.
