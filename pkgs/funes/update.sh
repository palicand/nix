#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
default_nix="$script_dir/default.nix"
requested=${1:-}
version_pattern='[0-9]+\.[0-9]+\.[0-9]+'
endpoint=latest
if [[ -n "$requested" ]]; then
  [[ "$requested" =~ ^v?$version_pattern$ ]] || { echo "Invalid Funes version: $requested" >&2; exit 1; }
  requested=${requested#v}
  endpoint="tags/v$requested"
fi

release=$(gh api "repos/huggingface/funes/releases/$endpoint")
tag=$(jq -er 'select(.draft == false and .prerelease == false) | .tag_name' <<< "$release")
version=${tag#v}
if [[ ! "$tag" =~ ^v$version_pattern$ || ( -n "$requested" && "$version" != "$requested" ) ]]; then
  echo "Unexpected Funes release tag: $tag" >&2
  exit 1
fi

sha256=$(jq -er '
  [.assets[] | select(.name == "funes-arm64-apple-darwin") | .digest]
  | select(length == 1) | .[0] | strings
  | capture("^sha256:(?<hash>[a-f0-9]{64})$").hash
' <<< "$release") || { echo "Missing or invalid Apple Silicon release digest for $tag" >&2; exit 1; }

if [[ -z "$requested" ]] && grep -Fxq "  version = \"$version\";" "$default_nix" &&
  ! grep -Fxq "    sha256 = \"$sha256\";" "$default_nix"; then
  echo "Funes $tag digest changed. Review the release before requesting this version explicitly." >&2
  exit 1
fi

tmp=$(mktemp "$script_dir/.default.nix.XXXXXX")
trap 'rm -f "$tmp"' EXIT
sed \
  -e "s/^  version = .*/  version = \"$version\";/" \
  -e "s/^    sha256 = .*/    sha256 = \"$sha256\";/" \
  "$default_nix" > "$tmp"
chmod 644 "$tmp"
mv "$tmp" "$default_nix"
echo "Updated Funes to $version"
