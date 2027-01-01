#!/bin/sh
# todo.sh init [name] [projects|clients|dominium] | todo.sh add "task" | todo.sh status [all]
set -eu

home=${TODO_HOME:-$HOME/lab/temp/todos}
root=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
link=$root/todo.md

die() { echo "todo: $*" >&2; exit 1; }

init() {
	name=${1:-$(basename "$root")}
	kind=${2:-projects}
	case $kind in
	projects) rel=details/projects/$name.md section=Projects ;;
	clients) rel=details/clients/$name.md section=Clients ;;
	dominium) rel=details/dominium/$name.md section=Dominium ;;
	*) die "unknown kind: $kind" ;;
	esac
	case $name in */* | .*) die "bad name: $name" ;; esac
	[ -d "$home/details" ] || die "no todo folder at $home"
	file=$home/$rel

	if [ -L "$link" ]; then
		echo "Already linked: $link -> $(readlink "$link")"
		return
	fi
	mkdir -p "$(dirname "$file")"
	if [ -e "$link" ]; then
		[ -e "$file" ] && die "$link and $file both exist. Merge them first."
		mv "$link" "$file"
	elif [ ! -e "$file" ]; then
		printf '# %s\n\n## Overview\n%s tasks.\n\n## TODOs\n' "$name" "$name" >"$file"
	fi
	ln -s "$file" "$link"
	echo "Linked: $link -> $file"

	# The newest TODO.<date>.md is the overview.
	index=
	for f in "$home"/TODO.[0-9]*.md; do [ -e "$f" ] && index=$f; done
	[ -n "$index" ] || return 0
	rg -qF "](./$rel)" "$index" && return 0
	line="- [ ] [$name](./$rel)"
	tmp=$(mktemp)
	awk -v h="## $section" -v l="$line" '
		{ print }
		$0 == h && !done { print l; done = 1 }
		END { if (!done) printf "\n%s\n%s\n", h, l }
	' "$index" >"$tmp"
	cat "$tmp" >"$index"
	rm "$tmp"
	echo "Added to $(basename "$index"), section $section."
}

# Add one task after the last line of "## TODOs". The text must be already corrected.
add() {
	[ -e "$link" ] || die "no todo.md in $root. Run init."
	[ -n "${1:-}" ] || die 'usage: todo.sh add "task"'
	tmp=$(mktemp)
	TASK="- [ ] $*" awk '
		{ line[NR] = $0 }
		/^## / { inside = ($0 == "## TODOs"); if (inside) at = NR }
		inside && !/^[ \t]*$/ { at = NR }
		END {
			for (i = 1; i <= NR; i++) { print line[i]; if (i == at) print ENVIRON["TASK"] }
			if (!at) printf "\n## TODOs\n%s\n", ENVIRON["TASK"]
		}
	' "$link" >"$tmp"
	cat "$tmp" >"$link" # keeps the symlink
	rm "$tmp"
	printf 'Added: - [ ] %s\n' "$*"
}

# One loader line per file. [x] is done. [ ] and [-] are not done.
bar() {
	awk -v label="$2" '
		/^[ \t]*- \[[ xX-]\]/ {
			total++
			if ($0 ~ /^[ \t]*- \[[xX]\]/) done++
			else if ($0 ~ /^[ \t]*- \[-\]/) dash++
		}
		END {
			pct = total ? int(done * 100 / total) : 0
			for (i = 0; i < 20; i++) b = b (i < int(pct / 5) ? "█" : "░")
			printf "%s %3d%%  %d/%d done, %d marked [-]  %s\n", b, pct, done, total, dash, label
		}
	' "$1"
}

status() {
	if [ "${1:-}" != all ] && [ -e "$link" ]; then
		bar "$link" "$(basename "$root")"
		rg '^\s*- \[[ -]\]' "$link" || true
		return
	fi
	[ "${1:-}" = all ] || die "no todo.md in $root. Run init, or status all."
	fd -e md . "$home/details" | sort | while read -r f; do
		rel=${f#"$home"/details/}
		bar "$f" "${rel%.md}"
	done
}

cmd=${1:-status}
[ $# -gt 0 ] && shift
case $cmd in
init) init "$@" ;;
add) add "$@" ;;
status) status "$@" ;;
*) die "usage: todo.sh init [name] [kind] | add \"task\" | status [all]" ;;
esac
