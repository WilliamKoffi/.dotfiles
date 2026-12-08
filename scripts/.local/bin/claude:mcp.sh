#!/bin/bash

source "$(dirname "$(readlink -f "$0")")/library:log.sh"

# Claude Code with MCP servers on demand. Each server lives in
# ~/.claude/mcp/<name>.json; nothing loads unless named here.
# Words are server names, everything from the first dash goes to claude:
#   claude:mcp                     list the servers
#   claude:mcp neon railway -c     resume with Neon and Railway
#   claude --settings ~/.claude/telegram.json   Telegram notify and reply hooks, for when away

shelf="$HOME/.claude/mcp"

if [[ $# -eq 0 ]]; then
    for file in "$shelf"/*.json; do
        basename "$file" .json
    done
    exit
fi

configs=()
while [[ $# -gt 0 && $1 != -* ]]; do
    if [[ ! -f "$shelf/$1.json" ]]; then
        print_message error "unknown server: $1 — run claude:mcp to list them"
        exit 1
    fi
    configs+=("$shelf/$1.json")
    shift
done

exec claude --mcp-config "${configs[@]}" "$@"
