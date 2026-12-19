host=github.com

scopes=$(gh auth status --hostname "$host" --json hosts \
  --jq ".hosts[\"$host\"][]? | select(.active) | .scopes" 2>/dev/null || true)
if [[ -z $scopes ]]; then
  gh auth login --hostname "$host" --git-protocol ssh --skip-ssh-key --scopes admin:public_key
elif [[ ", $scopes, " != *", admin:public_key, "* ]]; then
  gh auth refresh --hostname "$host" --scopes admin:public_key
fi

shopt -s nullglob
keys=("$HOME"/.ssh/id_*.pub)
if ((${#keys[@]} == 0)); then
  echo "No ~/.ssh/id_*.pub keys found; run rebuild first." >&2
  exit 1
fi

machine=$(scutil --get LocalHostName)
# gh ssh-key add skips keys already on the account, so reruns are safe.
for key in "${keys[@]}"; do
  gh ssh-key add "$key" --title "$machine $(basename "$key" .pub)"
done
