#!/bin/sh
# agent-packages on this computer, from https://tecelon.github.io/releases: the latest release, or VERSION.
# It lays a repository's packages out for each agent harness it finds there:
#   agent-packages load <folder>
set -eu
FROM='https://tecelon.github.io/releases'
VERSION="${VERSION:-$(curl -fsSL "$FROM/releases/latest" 2>/dev/null | sed -n 's/.*"version":"\([^"]*\)".*/\1/p')}"
[ -n "$VERSION" ] || { echo "no release to install agent-packages from at $FROM: none is published there" >&2; exit 1; }
none() {
  echo "no agent-packages binary in release $VERSION: $FROM/releases/$VERSION has no $1 (a release from before agent-packages, or one kept where its binaries are not: set VERSION to a later release, or install from the site its releases are published to)" >&2
  exit 1
}
[ "$(uname -s)" = Linux ] || { echo "agent-packages is released for Linux, not $(uname -s)" >&2; exit 1; }
case "$(uname -m)" in
  x86_64 | amd64) ARCH=x86_64 ;;
  aarch64 | arm64) ARCH=aarch64 ;;
  *) echo "agent-packages is released for x86_64 and aarch64, not $(uname -m)" >&2; exit 1 ;;
esac
BIN="$HOME/.local/bin"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
curl -fsSL -o "$TMP/agent-packages" "$FROM/releases/$VERSION/agent-packages-linux-$ARCH" 2>/dev/null || none "agent-packages-linux-$ARCH"
curl -fsSL -o "$TMP/sums" "$FROM/releases/$VERSION/agent-packages.sha256" 2>/dev/null || none agent-packages.sha256
WANT="$(sed -n "s/^\([0-9a-f]*\)  agent-packages-linux-$ARCH\$/\1/p" "$TMP/sums")"
GOT="$(sha256sum "$TMP/agent-packages" | cut -d' ' -f1)"
[ -n "$WANT" ] && [ "$WANT" = "$GOT" ] || { echo "agent-packages-linux-$ARCH of $VERSION is not what $VERSION's checksum says" >&2; exit 1; }
mkdir -p "$BIN"
chmod 755 "$TMP/agent-packages"
mv "$TMP/agent-packages" "$BIN/agent-packages"
echo "agent-packages $VERSION, in $BIN"
case ":$PATH:" in *":$BIN:"*) ;; *) echo "$BIN is not on PATH: add it to run agent-packages" ;; esac
