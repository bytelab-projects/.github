#!/usr/bin/env bash
# Controlla i link http(s) dei file Markdown. Segnala i link rotti come
# avvisi di GitHub Actions ed esce sempre 0: un sito esterno lento o giu'
# non deve bloccare una PR del profilo.
set -u

broken=0
total=0

while IFS= read -r file; do
  while IFS= read -r url; do
    total=$((total + 1))
    code=$(curl -sS -o /dev/null -w '%{http_code}' -L --max-time 15 --retry 2 \
      -A 'Mozilla/5.0 (compatible; link-check)' "$url" 2>/dev/null)
    code=${code:-000}
    case "$code" in
      2??|3??) echo "ok   $code $url" ;;
      # LinkedIn risponde 999 a qualunque client automatico: non verificabile
      999) echo "skip $code $url (blocco anti-bot)" ;;
      *)
        broken=$((broken + 1))
        echo "::warning file=$file::link non raggiungibile ($code): $url"
        ;;
    esac
  done < <(grep -oE 'https?://[^) ">]+' "$file" | sort -u)
done < <(git ls-files '*.md')

echo "Link controllati: $total, non raggiungibili: $broken"
exit 0
