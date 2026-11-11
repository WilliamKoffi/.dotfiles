#!/bin/bash

# opencode with MCP servers on demand, read from the same shelf as claude:mcp
# (~/.claude/mcp/<name>.json). opencode has no per-session config flag, so the
# servers are injected into the global config's mcp map and the previous config
# is restored when it exits; other opencode sessions see them meanwhile. A
# server the config already knows is replaced for the run, then put back. No
# exec, so the EXIT trap runs. Words are server names, everything from the
# first dash goes to opencode:
#   opencode:mcp                       list the servers
#   opencode:mcp neon railway -c       resume with Neon and Railway

shelf="$HOME/.claude/mcp"
config="$HOME/.config/opencode/opencode.json"

if [[ $# -eq 0 ]]; then
    for file in "$shelf"/*.json; do
        basename "$file" .json
    done
    exit
fi

files=()
while [[ $# -gt 0 && $1 != -* ]]; do
    if [[ ! -f "$shelf/$1.json" ]]; then
        echo "unknown server: $1 — run opencode:mcp to list them" >&2
        exit 1
    fi
    files+=("$shelf/$1.json")
    shift
done

# ${VAR} placeholders in the shelf files expand from the environment.
expand='def x: gsub("\\$\\{(?<v>[A-Za-z_][A-Za-z0-9_]*)\\}"; env[.v] // "");'

# claude-format -> opencode-format:
#   command/args -> command (one array), env -> environment,
#   url/headers stay, stdio -> local, sse/http -> remote
convert="$expand with_entries(.value = (
    if .value.url then
        { type: \"remote\", enabled: true, url: (.value.url | x),
          headers: (.value.headers // {}
              | with_entries(.value |= (.value | x))) }
    else
        { type: \"local\", enabled: true,
          command: ([.value.command | x] + [.value.args // [] | .[] | x]),
          environment: (.value.env // {}
              | with_entries(.value |= (.value | x))) }
    end))"

servers=$(jq -s --args 'map(.mcpServers) | add // {}' "${files[@]}" \
    | jq "$convert") || exit 1

backup=$(mktemp)
cp "$config" "$backup"
trap 'cp "$backup" "$config" && rm -f "$backup"' EXIT

jq --argjson servers "$servers" \
    'reduce ($servers | keys[]) as $n (.; .mcp[$n] = $servers[$n])' \
    "$config" > "$config.tmp" || exit 1
mv "$config.tmp" "$config"

opencode "$@"
