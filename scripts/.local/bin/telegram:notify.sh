#!/bin/bash
# Send a Telegram message through a bot.
#   telegram:notify.sh "text"          send the text
#   ... | telegram:notify.sh           Claude Code hook: read the hook JSON on stdin
# Credentials live outside the repo, in ~/.config/telegram/env:
#   TELEGRAM_BOT_TOKEN=123:abc
#   TELEGRAM_CHAT_ID=123456789

source "$(dirname "$(readlink -f "$0")")/library:log.sh"

env_file="${XDG_CONFIG_HOME:-$HOME/.config}/telegram/env"
[ -r "$env_file" ] && source "$env_file"
if [ -z "$TELEGRAM_BOT_TOKEN" ] || [ -z "$TELEGRAM_CHAT_ID" ]; then
    print_message error "TELEGRAM_BOT_TOKEN or TELEGRAM_CHAT_ID missing in $env_file"
    exit 1
fi

if [ $# -gt 0 ]; then
    text="$*"
else
    text=$(jq -r '"✅ \(.cwd | split("/") | last) — \(.hook_event_name // "done")\n\n\((.last_assistant_message // .message // "") | .[0:3000])"')
fi

curl -fsS --max-time 10 -o /dev/null \
    "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
    --data-urlencode "chat_id=${TELEGRAM_CHAT_ID}" \
    --data-urlencode "text=${text}" \
    || { print_message error "Telegram send failed"; exit 1; }
