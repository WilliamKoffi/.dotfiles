#!/bin/bash

source "$(dirname "$(readlink -f "$0")")/library:log.sh"

# opencode with MCP servers on demand, read from the same shelf as claude:mcp
# (~/.claude/mcp/<name>.json). opencode has no per-session config flag, so the
# servers are injected into the global config's mcp map and the previous config
# is restored when it exits; other opencode sessions see them meanwhile. A
# server the config already knows is replaced for the run, then put back. No
# exec, so the EXIT trap runs. Words are server names, everything from the
# first dash goes to opencode:
#   opencode:mcp                       list the servers
#   opencode:mcp neon railway -c       resume with Neon and Railway
#   OPENCODE_MCP_VERBOSE=1 opencode:mcp neon    say what each step does

shelf="$HOME/.claude/mcp"
config="$HOME/.config/opencode/opencode.json"

# Progress goes to stderr, so the listing on stdout stays pipeable.
verbose() { [[ -n ${OPENCODE_MCP_VERBOSE:-} ]] && print_message info "$*" >&2; }

if [[ $# -eq 0 ]]; then
    for file in "$shelf"/*.json; do
        basename "$file" .json
    done
    exit
fi

files=()
names=()
while [[ $# -gt 0 && $1 != -* ]]; do
    if [[ ! -f "$shelf/$1.json" ]]; then
        print_message error "unknown server: $1 — run opencode:mcp to list them"
        exit 1
    fi
    files+=("$shelf/$1.json")
    names+=("$1")
    shift
done

verbose "servers from $shelf: ${names[*]}"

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

servers=$(jq -s 'map(.mcpServers) | add // {}' "${files[@]}" \
    | jq "$convert") || exit 1
verbose "converted to opencode format: $(jq -r 'keys | join(", ")' <<<"$servers")"

backup=$(mktemp)
cp "$config" "$backup"
verbose "backed up $config to $backup"

restore() {
    cp "$backup" "$config" && rm -f "$backup"
    verbose "restored $config"
}
trap restore EXIT

jq --argjson servers "$servers" \
    'reduce ($servers | keys[]) as $n (.; .mcp[$n] = $servers[$n])' \
    "$config" > "$config.tmp" || exit 1
mv "$config.tmp" "$config"
verbose "injected into the .mcp map of $config"

verbose "launching: opencode $*"
opencode "$@"
