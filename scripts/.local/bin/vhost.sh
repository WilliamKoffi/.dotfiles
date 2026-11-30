#!/bin/bash
# vhost.sh
# Description: Serves the current directory through FrankenPHP (Caddy + PHP) as
#              http://<folder>.k3i. Writes <config dir>/Caddyfile.d/<domain>.caddyfile,
#              maps the domain to 127.0.0.1 in /etc/hosts, validates, then reloads
#              FrankenPHP, starting it first if it is stopped (it is not enabled at
#              boot). Any failure restores every file it touched.
#
# Environment overrides (mainly for testing):
#   CADDYFILE   main Caddyfile (default: --config of frankenphp.service, else /etc/frankenphp/Caddyfile)
#   HOSTS_FILE  hosts file (default: /etc/hosts)

set -euo pipefail
source "$(dirname "$(readlink -f "$0")")/library:log.sh"

TLD="k3i"
SERVICE="frankenphp"
HOSTS_FILE="${HOSTS_FILE:-/etc/hosts}"

ok()   { print_message success "$*"; }
warn() { print_message warning "$*" >&2; }
die()  { print_message error "$*"; exit 1; }

confirm() {
    local answer
    read -rp "$1 [y/N] " answer || true
    [[ "$answer" == [yY]* ]]
}

usage() {
    cat <<EOF
Usage: $(basename "$0") [--root=DIR | --proxy=PORT]

Run inside a project directory to serve it at http://<folder>.$TLD

  --root=DIR     serve DIR (relative to the project) instead of the project
                 folder: public (Laravel), dist (Vite), .output/public (Nuxt)
  --proxy=PORT   forward to a server already listening on 127.0.0.1:PORT
                 (Laravel Octane, node dev servers); no files are served
EOF
}

SUBDIR="" PROXY=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --root=*)  SUBDIR="${1#*=}" ;;
        --root|--proxy) [[ $# -ge 2 ]] || die "$1 needs a value."
                   if [[ "$1" == --root ]]; then SUBDIR="$2"; else PROXY="$2"; fi; shift ;;
        --proxy=*) PROXY="${1#*=}" ;;
        -h|--help) usage; exit 0 ;;
        *)         die "Unknown argument: $1 (try --help)" ;;
    esac
    shift
done
[[ -z "$PROXY" || -z "$SUBDIR" ]] || die "--root and --proxy are mutually exclusive."
[[ -z "$PROXY" || ( "$PROXY" =~ ^[0-9]+$ && "$PROXY" -ge 1 && "$PROXY" -le 65535 ) ]] || die "--proxy needs a port number (1-65535)."

# --- Project ---
ROOT="$(pwd -P)"
NAME="$(basename "$ROOT" | tr '[:upper:]' '[:lower:]')"
[[ "$NAME" =~ ^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$ ]] \
    || die "Directory name '$(basename "$ROOT")' is not a valid hostname label (letters, digits, inner hyphens only)."

# Document root: the project folder, or --root inside it (must not escape it)
DOCROOT="$ROOT"
if [[ -n "$SUBDIR" ]]; then
    DOCROOT="$(realpath -e -- "$ROOT/$SUBDIR" 2>/dev/null)" || die "--root=$SUBDIR: no such directory in $ROOT (build it first?)."
    [[ -d "$DOCROOT" && "$DOCROOT" == "$ROOT"/* ]] || die "--root=$SUBDIR must be a directory inside the project."
elif [[ -z "$PROXY" && -f "$ROOT/artisan" ]]; then
    warn "Laravel project: serving the project folder exposes .env and vendor/. Use --root=public (or --proxy=PORT for Octane)."
fi
[[ "$DOCROOT" != *'"'* ]] || die "Project path contains a double quote: $DOCROOT"
DOMAIN="$NAME.$TLD"

# --- FrankenPHP layout ---
if [[ -z "${CADDYFILE:-}" ]]; then
    CADDYFILE="$(systemctl show -p ExecStart "$SERVICE" 2>/dev/null | grep -oP -- '--config \K[^ ;]+' || true)"
    CADDYFILE="${CADDYFILE:-/etc/frankenphp/Caddyfile}"
fi
[[ -f "$CADDYFILE" ]] || die "Caddyfile not found at $CADDYFILE. Is FrankenPHP installed?"
command -v frankenphp >/dev/null || die "frankenphp binary not found in PATH."
CADDY_DIR="$(dirname "$CADDYFILE")"
SITES_DIR="$CADDY_DIR/Caddyfile.d"
SITE_FILE="$SITES_DIR/$DOMAIN.caddyfile"   # the package only imports *.caddyfile

SUDO=""
if [[ $EUID -ne 0 ]] && ! [[ -w "$CADDY_DIR" && -w "$CADDYFILE" && -w "$HOSTS_FILE" ]]; then
    SUDO="sudo"
    sudo -v || die "Root privileges are required to edit $CADDY_DIR and $HOSTS_FILE."
fi

# --- PHP: php_server (PHP + static files) only when the docroot has PHP files ---
PHP=0
[[ -z "$PROXY" && -n "$(find "$DOCROOT" -maxdepth 2 -name '*.php' -print -quit 2>/dev/null)" ]] && PHP=1

if [[ -n "$PROXY" ]]; then
    SITE_CONFIG="http://$DOMAIN {
    reverse_proxy 127.0.0.1:$PROXY
}"
else
    SITE_CONFIG="http://$DOMAIN {
    root * \"$DOCROOT\"
    $( ((PHP)) && echo php_server || echo file_server )
}"
fi

print_message info "Project: $NAME"
print_message info "Domain: $DOMAIN"
if [[ -n "$PROXY" ]]; then print_message info "Proxy: 127.0.0.1:$PROXY"; else print_message info "DocumentRoot: $DOCROOT"; fi
((PHP)) && print_message info "PHP: FrankenPHP (php_server)"
echo

# --- Preflight: settle every conflict before touching anything ---
WRITE_SITE=1
if [[ -f "$SITE_FILE" ]]; then
    if [[ "$(cat "$SITE_FILE")" == "$SITE_CONFIG" ]]; then
        WRITE_SITE=0
    else
        warn "$SITE_FILE already exists with different content:"
        diff <(cat "$SITE_FILE") <(printf '%s\n' "$SITE_CONFIG") >&2 || true
        confirm "Overwrite it?" || die "Aborted; nothing was changed."
    fi
fi

# Non-comment hosts lines naming the domain: "ip host..."
HOSTS_IPS="$(awk -v d="$DOMAIN" '{ sub(/#.*/, "") } { for (i = 2; i <= NF; i++) if ($i == d) print $1 }' "$HOSTS_FILE" | sort -u)"
HOSTS_OTHER="$(grep -vx '127.0.0.1' <<<"$HOSTS_IPS" || true)"
[[ -z "$HOSTS_OTHER" ]] || die "$DOMAIN is already mapped to $(tr '\n' ' ' <<<"$HOSTS_OTHER")in $HOSTS_FILE. Fix it by hand; nothing was changed."

# --- Transaction: back up each file before its first change, restore all on failure ---
WORK="$(mktemp -d)"
declare -A BACKUP=()
backup() {
    [[ -v BACKUP["$1"] ]] && return 0
    if [[ -e "$1" ]]; then
        local copy="$WORK/${#BACKUP[@]}"
        cp -p "$1" "$copy"
        BACKUP["$1"]="$copy"
    else
        BACKUP["$1"]=""
    fi
}
rollback() {
    ((${#BACKUP[@]})) || return 0
    warn "Rolling back changes..."
    local f
    for f in "${!BACKUP[@]}"; do
        if [[ -n "${BACKUP[$f]}" ]]; then
            $SUDO cp "${BACKUP[$f]}" "$f"
        else
            $SUDO rm -f "$f"
        fi
    done
}
trap 'rc=$?; ((rc)) && rollback; rm -rf "$WORK"; exit $rc' EXIT
trap 'exit 130' INT TERM HUP PIPE

# 1. Virtual host
if ((WRITE_SITE)); then
    $SUDO mkdir -p "$SITES_DIR"
    backup "$SITE_FILE"
    printf '%s\n' "$SITE_CONFIG" | $SUDO tee "$SITE_FILE" >/dev/null
    ok "Virtual host created"
else
    ok "Virtual host already up to date"
fi

# The package's Caddyfile already imports this; only add it if someone removed it
if ! grep -Eq '^[[:space:]]*import[[:space:]]+Caddyfile\.d/\*\.caddyfile[[:space:]]*$' "$CADDYFILE"; then
    backup "$CADDYFILE"
    printf '\nimport Caddyfile.d/*.caddyfile\n' | $SUDO tee -a "$CADDYFILE" >/dev/null
    ok "Added 'import Caddyfile.d/*.caddyfile' to $CADDYFILE"
fi

# 2. Hosts
if [[ "$HOSTS_IPS" == "127.0.0.1" ]]; then
    ok "Domain already registered"
else
    backup "$HOSTS_FILE"
    # Keep the previous last line intact if the file lacks a trailing newline
    { [[ -s "$HOSTS_FILE" && -n "$(tail -c1 "$HOSTS_FILE")" ]] && echo; printf '127.0.0.1\t%s\n' "$DOMAIN"; } \
        | $SUDO tee -a "$HOSTS_FILE" >/dev/null
    ok "Domain registered"
fi

# 3. Validate
if ! out="$(frankenphp validate --config "$CADDYFILE" --adapter caddyfile 2>&1)"; then
    printf '%s\n' "$out" >&2
    die "FrankenPHP configuration is invalid."
fi
ok "FrankenPHP configuration validated"

# 4. Reload, or start: the service is not enabled at boot
if systemctl is-active --quiet "$SERVICE"; then
    $SUDO systemctl reload "$SERVICE" || die "systemctl reload $SERVICE failed; the running config is unchanged."
    ok "FrankenPHP reloaded"
else
    $SUDO systemctl start "$SERVICE" || die "systemctl start $SERVICE failed (see: journalctl -u $SERVICE -n 20)."
    ok "FrankenPHP started"
fi

# The service must be able to see and read the project
SVC_USER="$(systemctl show -p User --value "$SERVICE" 2>/dev/null || true)"
if [[ "$(systemctl show -p ProtectHome --value "$SERVICE" 2>/dev/null)" == yes && "$DOCROOT" == /home/* ]]; then
    warn "$SERVICE has ProtectHome=yes and cannot see $DOCROOT; expect 404s. Set ProtectHome=false in a systemd drop-in."
elif [[ -n "$SVC_USER" && ( -n "$SUDO" || $EUID -eq 0 ) ]] && ! sudo -u "$SVC_USER" test -r "$DOCROOT/."; then
    warn "User '$SVC_USER' cannot read $DOCROOT; expect 403s. Run the service as your own user via a systemd drop-in."
fi

echo
print_message success "URL: http://$DOMAIN"
