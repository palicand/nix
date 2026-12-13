#!/usr/bin/env bash
# Update cf to a specific version, or to the latest npm release.
# Usage: ./update.sh [version]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_NIX="$SCRIPT_DIR/default.nix"
VERSION="${1:-$(npm view cf version)}"
VERSION="${VERSION#v}"

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

curl -fsSL "https://registry.npmjs.org/cf/-/cf-${VERSION}.tgz" -o "$WORK/cf.tgz"
HASH="sha512-$(openssl dgst -sha512 -binary "$WORK/cf.tgz" | base64 | tr -d '\n')"

mkdir "$WORK/pkg"
tar xzf "$WORK/cf.tgz" -C "$WORK/pkg" --strip-components=1
(
  cd "$WORK/pkg"
  jq 'del(.devDependencies, .scripts)' package.json > package.json.new
  command mv -f package.json.new package.json
  npm install --package-lock-only --ignore-scripts >/dev/null
)
cp "$WORK/pkg/package-lock.json" "$SCRIPT_DIR/package-lock.json"

sed -i.bak \
  -e "s|^  version = \".*\";|  version = \"$VERSION\";|" \
  -e "s|hash = \"sha512-[^\"]*\";|hash = \"$HASH\";|" \
  -e 's|npmDepsHash = ".*";|npmDepsHash = lib.fakeHash;|' "$DEFAULT_NIX"
rm -f "$DEFAULT_NIX.bak"

# Build once with a fake hash to learn the real npm deps hash; the build is expected to fail.
BUILD_LOG=$(nix build --no-link --impure --expr \
  "(import (builtins.getFlake \"nixpkgs\") {}).callPackage $DEFAULT_NIX {}" 2>&1) || true
DEPS_HASH=$(awk '/got:/ {print $2}' <<<"$BUILD_LOG")
[[ -n "$DEPS_HASH" ]] || { echo "$BUILD_LOG" >&2; echo "Error: could not determine npmDepsHash" >&2; exit 1; }
sed -i.bak "s|npmDepsHash = .*;|npmDepsHash = \"$DEPS_HASH\";|" "$DEFAULT_NIX"
rm -f "$DEFAULT_NIX.bak"

echo "Updated cf to $VERSION"
