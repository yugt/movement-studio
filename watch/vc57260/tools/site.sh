#!/bin/bash
# puts the page together: web/ (source) + build/data (packed model, light, sounds) + build/vendor (three.js) -> build/site
cd "$(dirname "$0")/.." || exit 2; mkdir -p build/site/data
rsync -a --delete --exclude data --exclude vendor web/ build/site/ && rsync -a --delete build/data/ build/site/data/ && cp web/{glyphs,strike}.json build/site/data/ && rm build/site/{glyphs,strike}.json && rsync -a --delete build/vendor/ build/site/vendor/
