#!/bin/bash
DATA=$(cat | tee /tmp/agy-title.json)

TITLE=$(echo "$DATA" | jq -r '.conversation_title // ""')
DIR=$(basename "$(echo "$DATA" | jq -r '.workspace.current_dir // ""')")

if [ -n "$TITLE" ] && [ "$TITLE" != "null" ]; then
  echo "$TITLE"
else
  echo "Antigravity ($DIR)"
fi
