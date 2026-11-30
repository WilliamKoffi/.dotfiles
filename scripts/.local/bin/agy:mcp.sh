#!/bin/bash

source "$(dirname "$(readlink -f "$0")")/library:log.sh"

# agy with MCP servers on demand, read from the same shelf as claude:mcp
# (~/.claude/mcp/<name>.json). agy has no per-session config flag, so the
# servers are added to its global config and removed again when it exits;
# other agy sessions see them meanwhile. A server agy already knows is left
# as it is. Words are server names, everything from the first dash goes to agy:
#   agy:mcp                        list the servers
#   agy:mcp browser-use -c         resume with browser-use

shelf="$HOME/.claude/mcp"

if [[ $# -eq 0 ]]; then
    for file in "$shelf"/*.json; do
        basename "$file" .json
    done
    exit
fi

files=()
while [[ $# -gt 0 && $1 != -* ]]; do
    if [[ ! -f "$shelf/$1.json" ]]; then
        print_message error "unknown server: $1 — run agy:mcp to list them"
        exit 1
    fi
    files+=("$shelf/$1.json")
    shift
done

# Arguments for `agy mcp add`, NUL separated, with ${VAR} expanded from the env.
args_for='
def x: gsub("\\$\\{(?<v>[A-Za-z_][A-Za-z0-9_]*)\\}"; env[.v] // "");
.mcpServers[$name] as $s
| if $s.url then
    ($s.headers // {} | to_entries[] | "-H", "\(.key): \(.value | x)"),
    $name, ($s.url | x)
  else
    ($s.env // {} | to_entries[] | "-e", "\(.key)=\(.value | x)"),
    $name, "--", ($s.command | x), ($s.args // [] | .[] | x)
  end
| . + "\u0000"'

known=$(agy mcp list | awk 'NR > 1 { print tolower($1) }')
added=()
trap 'for name in "${added[@]}"; do agy mcp remove "$name" >/dev/null; done' EXIT

for file in "${files[@]}"; do
    for name in $(jq -r '.mcpServers | keys[]' "$file"); do
        grep -qx "${name,,}" <<< "$known" && continue
        mapfile -d '' args < <(jq -j --arg name "$name" "$args_for" "$file")
        agy mcp add "${args[@]}" >/dev/null || exit 1
        added+=("$name")
    done
done

agy "$@"
