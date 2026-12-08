#!/usr/bin/env bash
# Enhance build script for get.tainer.dev: assembles the docroot (site/) from
# this checkout. The pkg binaries are not in git — each version listed in
# versions.txt is downloaded from this repo's GitHub release assets and
# verified against its recorded sha256. A failed download or checksum fails
# the deploy, so the previous one keeps serving.
#
# Enhance settings that pair with this script:
#   Build command: scripts/enhance-build.sh
#   Docroot:       deploys/current/site
#
# The tainer.me/ cert bundle is renewed by lego on this server, outside the
# deploys, at $CERTS_DIR (default $HOME/tainer-me-certs). Each deploy links
# it into the docroot so https://get.tainer.dev/tainer.me/ keeps serving the
# path baked into every installed tainer.
set -euo pipefail

REPO="cyber5-io/tainer-get"
CERTS_DIR="${CERTS_DIR:-$HOME/tainer-me-certs}"

cd "$(dirname "$0")/.."

rm -rf site
mkdir -p site/releases
cp latest.json site/latest.json

while read -r version sha; do
  [ -z "$version" ] && continue
  pkg="tainer-dist-$version.pkg"
  dir="site/releases/$version"
  mkdir -p "$dir"
  url="https://github.com/$REPO/releases/download/v$version/$pkg"
  echo "fetching $pkg"
  curl -fSL --retry 3 -o "$dir/$pkg" "$url"
  echo "$sha  $dir/$pkg" | sha256sum -c -
done < versions.txt

# latest.json must point at a pkg this deploy serves.
latest=$(sed -n 's/.*"version": "\([0-9.]*\)".*/\1/p' site/latest.json | head -1)
if [ ! -f "site/releases/$latest/tainer-dist-$latest.pkg" ]; then
  echo "latest.json says $latest but versions.txt does not serve it" >&2
  exit 1
fi

if [ -d "$CERTS_DIR" ]; then
  ln -s "$CERTS_DIR" site/tainer.me
else
  echo "warning: $CERTS_DIR missing — /tainer.me/ will 404 until lego writes there" >&2
fi

# The cert-renew cron runs $HOME/certs-renew.sh; keep it in step with git.
install -m 755 scripts/certs-renew.sh "$HOME/certs-renew.sh"

echo "site/ assembled: $(ls site/releases)"
