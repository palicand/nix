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
if command -v prefetch-npm-deps >/dev/null; then
  DEPS_HASH=$(prefetch-npm-deps "$WORK/pkg/package-lock.json")
else
  DEPS_HASH=$(nix shell --inputs-from "$SCRIPT_DIR/../.." nixpkgs#prefetch-npm-deps \
    --command prefetch-npm-deps "$WORK/pkg/package-lock.json")
fi
[[ "$DEPS_HASH" =~ ^sha256-[A-Za-z0-9+/]{43}=$ ]] || { echo "Invalid npm dependency hash" >&2; exit 1; }

sed \
  -e "s|^  version = \".*\";|  version = \"$VERSION\";|" \
  -e "s|hash = \"sha512-[^\"]*\";|hash = \"$HASH\";|" \
  -e "s|npmDepsHash = .*;|npmDepsHash = \"$DEPS_HASH\";|" "$DEFAULT_NIX" > "$WORK/default.nix"
cp "$WORK/pkg/package-lock.json" "$SCRIPT_DIR/package-lock.json"
cp "$WORK/default.nix" "$DEFAULT_NIX"

echo "Updated cf to $VERSION"
