#!/bin/bash
# Builds what Cloudflare serves at watch.yugt.dev: the gallery and both VC models. The other two watches
# carry third-party photographs and stay out. A failed test stops the deployment.
#   build command:  bash scripts/pages.sh
#   deploy command: npx wrangler deploy --name movement-studio --assets dist/pages --compatibility-date 2026-12-01
set -euo pipefail
cd "$(dirname "$0")/.."

env="$(mktemp -d)"
trap 'rm -rf "$env"' EXIT
python3 -m venv "$env"
"$env/bin/pip" install -q --disable-pip-version-check numpy scipy shapely

# Explicit allowlist: new workspaces need a publication review.
sites=(vc57260 vc9600c)
for site in "${sites[@]}"; do
  npm run build -w "$site"
  PY="$env/bin/python" npm test -w "$site"
done

out=dist/pages
rm -rf "$out"
GALLERY_SLUGS="${sites[*]}" npm run build:gallery -- --outDir "$out"
git rev-parse HEAD >"$out/version.txt"
for site in "${sites[@]}"; do
  grep -Fq "href=\"./$site/\"" "$out/index.html"
  for file in index.html parts.html cover.webp elm.js cad-nominal.json cad-nominal.bin; do
    test -s "$out/$site/$file" || { echo "Missing $site/$file" >&2; exit 1; }
  done
  printf '/%s/assets/*\n  Cache-Control: public, max-age=31536000, immutable\n' "$site" >>"$out/_headers"
done

big="$(find "$out" -type f -size +25600k)"
if [ -n "$big" ]; then
  echo "Over the 25 MiB limit of Cloudflare: $big" >&2
  exit 1
fi
echo "PAGES READY: $(find "$out" -type f | wc -l) files, $(du -sh "$out" | cut -f1)"
