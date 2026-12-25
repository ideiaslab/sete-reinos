#!/usr/bin/env bash
# Baixa o build publicado do jogo para montar o APK sem precisar das fontes.
set -euo pipefail

SITE=${1:-https://eu-queria-criar-um-sion7g.freebuff.site}
OUT=${2:-site}

rm -rf "$OUT"
mkdir -p "$OUT"
curl -fsSL "$SITE/" -o "$OUT/index.html"

grep -oE '(src|href)="[^"]+\.(js|css|png|svg|webp)"' "$OUT/index.html" |
  sed -E 's/.*="([^"]+)"/\1/' |
  while read -r p; do
    case "$p" in
      http*) url="$p" ;;
      *) url="${SITE%/}/${p#./}" ;;
    esac
    mkdir -p "$OUT/$(dirname "${p#/}")"
    curl -fsSL "$url" -o "$OUT/${p#/}"
  done

find "$OUT" -type f | sort
