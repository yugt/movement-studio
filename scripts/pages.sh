#!/bin/bash
# Builds what Cloudflare Pages serves: the 57260 only, under /vc57260/. The other two watches
# carry third-party photographs and stay out. A failed test stops the deployment.
#   build command: bash scripts/pages.sh      output directory: dist/pages
set -euo pipefail
cd "$(dirname "$0")/.."

env="$(mktemp -d)"
trap 'rm -rf "$env"' EXIT
python3 -m venv "$env"
"$env/bin/pip" install -q --disable-pip-version-check numpy scipy shapely

npm run build -w vc57260
PY="$env/bin/python" npm test -w vc57260

out=dist/pages
rm -rf "$out"
mkdir -p "$out"
cp -RL movements/vc57260/dist/site "$out/vc57260"
echo '/ /vc57260/ 302' >"$out/_redirects"
printf '/vc57260/assets/*\n  Cache-Control: public, max-age=31536000, immutable\n' >"$out/_headers"

big="$(find "$out" -type f -size +25600k)"
if [ -n "$big" ]; then
  echo "Over the 25 MiB limit of Cloudflare Pages: $big" >&2
  exit 1
fi
echo "PAGES READY: $(find "$out" -type f | wc -l) files, $(du -sh "$out" | cut -f1)"
