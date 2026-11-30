#!/usr/bin/env bash
# Ask "Continue? [y/N]". Exit 0 for yes, 1 for no. Enter or a 5 s timeout means No.
# Any other key is ignored and we ask again.
while true; do
  # -r raw (no backslash escapes)  -s silent  -n1 one key  -t 5 timeout  -p prompt (to stderr)
  if ! IFS= read -r -s -n1 -t 5 -p 'Continue? [y/N] ' key; then
    echo >&2; exit 1            # timeout or EOF -> default No
  fi
  echo >&2
  case $key in
    y|Y) exit 0 ;;
    n|N|'') exit 1 ;;           # '' = Enter (read -n1 returns an empty string for newline)
  esac
done
