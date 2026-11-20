#!/bin/bash
# UserPromptSubmit hook: run the tutor:language correction on the free tier and
# hand it to Claude as context, so the delegation cannot be skipped.
# Fails open: on any error Claude falls back to the skill's own delegation.
[[ -n $AI_DELEGATE ]] && exit 0                 # workers never delegate
prompt=$(jq -r '.prompt // empty') || exit 0
[[ -z $prompt || $prompt == /* ]] && exit 0     # nothing to correct, or a slash command

# Correct only what the user typed: drop pasted blocks and fenced code/logs.
prompt=$(printf '%s' "$prompt" | perl -0pe 's/<pasted_content\b[^>]*>.*?<\/pasted_content>//gs; s/^```.*?^```[^\n]*\n?//gms')
[[ -z ${prompt//[[:space:]]/} ]] && exit 0      # nothing typed besides the paste

out=$(printf '%s' "Do not read or touch any files. Output only the correction markdown block, nothing else.
Detect the language of the message below. Under a heading written in that language (e.g. '### Corrected Version'), rewrite the message in correct, natural form of that same language; never translate. If there are spelling or grammar mistakes, add short, polite notes in that language. If languages are mixed, correct in the dominant one and note the borrowed words.

Message:
${prompt:0:4000}" | ~/.local/bin/ai:delegate.sh free 2>/dev/null) || exit 0
[[ -z $out ]] && exit 0

jq -n --arg c "$out" '{hookSpecificOutput: {hookEventName: "UserPromptSubmit", additionalContext: ("<tutor-correction>\n" + $c + "\n</tutor-correction>")}}'
