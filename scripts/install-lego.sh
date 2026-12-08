#!/bin/sh
# Installs the pinned lego release to $HOME/lego (the path certs-renew.sh
# calls). Run once when setting up the server, and again after bumping the
# pin below. Upgrading lego is a deliberate commit: new version + new sha256
# from its release's checksums.txt.
set -eu

LEGO_VERSION="5.9.0"
SHA256="996d191bd3684e812df703d8dd72cf4f8afe8965f41c5bf49da1f2df9904a793"  # linux_amd64

tarball="lego_v${LEGO_VERSION}_linux_amd64.tar.gz"
url="https://github.com/go-acme/lego/releases/download/v${LEGO_VERSION}/${tarball}"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

curl -fSL --retry 3 -o "$tmp/$tarball" "$url"
echo "$SHA256  $tmp/$tarball" | sha256sum -c -
tar -xzf "$tmp/$tarball" -C "$tmp" lego
install -m 755 "$tmp/lego" "$HOME/lego"
"$HOME/lego" --version
