# tainer-get

The release channel behind **https://get.tainer.dev**: `latest.json` (what `tainer update`
reads), the release pkgs, and the `tainer.me/` cert bundle that every installed tainer
fetches daily. This repo holds the channel *metadata*; the pkg binaries are attached to
GitHub Releases here (`vX.Y.Z` → `tainer-dist-X.Y.Z.pkg`), never committed to git.

## Layout

- `latest.json` — the channel document, served at `/latest.json`. Its pkg URLs stay on
  `https://get.tainer.dev/releases/<v>/…`; GitHub is storage, not the public surface.
  The `tainer` block is the Mac release (the name predates other platforms and every
  shipped Mac client reads it); the `linux` block carries its own version and per-arch
  deb `{url, sha256}` pairs pointing at the GitHub release assets, so a Mac release can
  ship first and Linux follow when its installers are built (publish-channel merges:
  debs at hand refresh the block, none at hand carries the standing one forward).
- `versions.txt` — `<version> <sha256>` per line: the releases a deploy downloads and
  serves. Keep the current release plus at least the previous one (a cached `latest.json`
  may point at the previous pkg for up to a day). Drop old lines freely after that.
- `scripts/enhance-build.sh` — assembles `site/` on the server at deploy time: copies
  `latest.json`, downloads + sha256-verifies each listed pkg from the release assets, and
  symlinks `tainer.me` → the lego-maintained cert dir.
- `scripts/promote` — moves the annotated `live` tag onto a release tag and force-pushes
  it, which triggers the Enhance auto-deploy.

## Releasing (driven from the tainer repo)

`make release` in `core/` builds and notarizes the pkg and regenerates `latest.json`.
Then:

1. `make publish-channel` in `core/` — updates `latest.json` + `versions.txt` here, commits
   `build: X.Y.Z`, tags `vX.Y.Z`, pushes, and uploads the pkg as the release's asset
   (`core/scripts/publish-channel.sh`).
2. Deploy when ready: `scripts/promote vX.Y.Z` — Enhance redeploys from the `live` tag.

To roll back, `scripts/promote` the previous tag (its `latest.json` points at the
previous pkg, which that deploy still serves).

## Enhance settings (get.tainer.dev)

- **Repository:** `cyber5-io/tainer-get`, ref `live` (a tag), auto-deploy on push.
- **Build command:** `scripts/enhance-build.sh`
- **Docroot:** `deploys/current/site` — only the assembled channel files; never the repo root.
- **Certs:** `scripts/certs-renew.sh` (installed to `$HOME/certs-renew.sh` by every deploy,
  run daily from the site's cron) renews the `*.tainer.me` certificate with lego and
  publishes it to `$HOME/tainer-me-certs/` (outside `deploys/`); the build script links
  that into each deploy's docroot. Its Bunny DNS key lives in `$HOME/certs-renew.env`
  (`BUNNY_API_KEY=…`), created by hand on the server — never in this public repo. lego
  itself is installed by `scripts/install-lego.sh` (pinned version + sha256; bump the pin
  to upgrade). The
  public URL `https://get.tainer.dev/tainer.me/…` must never change: it is baked into
  shipped tainers.
- No Node, no workers: this is a static site assembled at build time.

Releases older than `versions.txt` stop being served after a deploy. That only affects
a `latest.json` cached for less than a day (covered by keeping the previous version) or
someone fetching an ancient pkg URL, which shipped tainers never do.
