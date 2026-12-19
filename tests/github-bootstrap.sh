#!/usr/bin/env bash
# usage: github-bootstrap.sh <github-bootstrap binary>
set -euo pipefail

bootstrap_bin=$1
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export HOME=$work

mkdir -p "$work/bin" "$work/.ssh"
cat >"$work/bin/gh" <<'EOF'
#!/bin/sh
echo "$*" >>"$HOME/calls"
if [ "$1 $2" = "auth status" ]; then
  [ -n "$SCOPES" ] || exit 1
  echo "$SCOPES"
fi
EOF
printf '#!/bin/sh\necho testmac\n' >"$work/bin/scutil"
chmod +x "$work/bin/gh" "$work/bin/scutil"
export PATH="$work/bin:$PATH"

touch "$HOME/.ssh/id_ed25519.pub" "$HOME/.ssh/id_ecdsa_sk.pub" "$HOME/.ssh/other.pub" "$HOME/.ssh/id_ed25519"

fail() {
  echo "FAIL: $*" >&2
  cat "$HOME/calls" >&2
  exit 1
}

# usage: check <gh scopes> <expected auth subcommand: login|refresh|none>
check() {
  : >"$HOME/calls"
  SCOPES=$1 "$bootstrap_bin" >/dev/null
  if [[ $2 == none ]]; then
    if grep -qE '^auth (login|refresh)' "$HOME/calls"; then fail "scopes '$1': unexpected auth call"; fi
  elif ! grep -qE "^auth $2 .*--scopes admin:public_key" "$HOME/calls"; then
    fail "scopes '$1': expected auth $2"
  fi
  [[ $(grep -c '^ssh-key add' "$HOME/calls") == 2 ]] || fail "scopes '$1': expected 2 uploads"
  grep -qx "ssh-key add $HOME/.ssh/id_ed25519.pub --title testmac id_ed25519" "$HOME/calls" ||
    fail "scopes '$1': id_ed25519 upload"
}

check "" login
check "repo, workflow" refresh
check "read:public_key, repo" refresh
check "repo, admin:public_key, workflow" none
check "admin:public_key" none

rm "$HOME"/.ssh/id_*.pub
if SCOPES=admin:public_key "$bootstrap_bin" >/dev/null 2>&1; then
  fail "expected failure without keys"
fi
