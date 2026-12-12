#!/bin/sh
# Init container: make sure every model in models.txt is in /models.
# Already downloaded files are skipped. A failed download is logged but does
# not block startup: the other models still work, and only requests for the
# missing one fail. Check this container's log after changing models.txt.
set -eu

hf_ok=1
pip install --quiet --no-cache-dir --root-user-action=ignore "huggingface_hub==${HF_HUB_VERSION}" \
  || { echo "WARNING: could not install huggingface_hub, only checking local files" >&2; hf_ok=0; }

failed=0
grep -Ev '^[[:space:]]*(#|$)' /config/models.txt > /tmp/models.list
while read -r repo rev file; do
  target="/models/models--$(echo "$repo" | sed 's#/#--#')/snapshots/${rev}/${file}"
  if [ -e "$target" ]; then
    echo "ok       ${repo} ${file}"
    continue
  fi
  echo "download ${repo}@${rev} ${file}"
  if [ "$hf_ok" -ne 1 ] || ! hf download "$repo" "$file" --revision "$rev" --cache-dir /models >/dev/null; then
    echo "FAILED   ${repo} ${file}" >&2
    failed=1
  fi
done < /tmp/models.list

echo "disk after sync:"
df -h /models
if [ "$failed" -ne 0 ]; then
  echo "WARNING: some downloads failed, see FAILED lines above" >&2
fi
exit 0
