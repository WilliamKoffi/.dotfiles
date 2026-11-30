#!/bin/bash

source "$(dirname "$(readlink -f "$0")")/library:log.sh"

# Hand one prompt to a cheaper model, headless, and print its answer.
# Callable from any main session (Claude Code, agy, opencode) through its shell.
#   ai:delegate.sh "prompt"           free tier (opencode), falls back down the chain
#   ai:delegate.sh opus "prompt"      pick a tier: free | flash | sonnet | argon | opus
#   echo "prompt" | ai:delegate.sh    prompt read from stdin
# Workers run in the current directory and may edit files there.

# Workers read the same rules as the main; stop them delegating again.
if [[ -n $AI_DELEGATE ]]; then
    print_message error "delegate: already inside a delegated worker, do the work yourself"
    exit 1
fi
export AI_DELEGATE=1

opencode_bin="$(command -v opencode || echo "$HOME/.opencode/bin/opencode")"

# Free tier order. The last one spends the agy subscription quota, not money.
free_chain=(
    opencode/deepseek-v4.1-flash-free
    opencode/glm-5.3-flash-free
    opencode/big-pickle
    agy/gemini-3.8-flash-low
)

run_model() {
    local model=$1 prompt=$2
    case $model in
        opencode/*) "$opencode_bin" run --auto -m "$model" "$prompt" ;;
        agy/*)      agy --mode accept-edits --model "${model#agy/}" -p "$prompt" ;;
        claude/*)   claude -p --permission-mode acceptEdits --model "${model#claude/}" "$prompt" ;;
        *)          print_message error "unknown model: $model"; return 1 ;;
    esac
}

# Prints the first model's answer that exits clean and non-empty.
run_chain() {
    local prompt=$1 model output
    shift
    for model in "$@"; do
        output="$(run_model "$model" "$prompt")"
        if [[ $? -eq 0 && -n $output ]]; then
            printf '%s\n' "$output"
            return 0
        fi
        print_message warning "delegate: $model failed, trying next" >&2
    done
    return 1
}

tier=free
case $1 in
    free|flash|sonnet|argon|opus) tier=$1; shift ;;
esac

prompt="$*"
[[ -z $prompt && ! -t 0 ]] && prompt="$(cat)"
if [[ -z $prompt ]]; then
    print_message error "usage: ai:delegate.sh [free|flash|sonnet|argon|opus] \"prompt\""
    exit 1
fi

# Every worker builds to the project's decisions, whatever harness runs it.
preamble="Before changing anything, read the project's entry point (AGENTS.md, else CLAUDE.md) \
and the decision register docs/decisions/README.md, then every decision that governs the paths you touch. \
Follow them over your own habits. A step that contradicts a decision: stop and report the conflict, do not pick. \
Report back each file changed and the result of the check you were given."
prompt="$preamble"$'\n\n'"$prompt"

case $tier in
    free)   run_chain "$prompt" "${free_chain[@]}" ;;
    flash)  run_chain "$prompt" agy/gemini-3.8-flash-medium ;;
    sonnet) run_chain "$prompt" claude/sonnet agy/claude-sonnet-5-5-medium ;;
    argon)  run_chain "$prompt" agy/gemini-4-argon-high ;;
    opus)   run_chain "$prompt" claude/opus agy/claude-opus-5-5-high ;;
esac
