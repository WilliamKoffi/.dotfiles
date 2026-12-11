#!/bin/bash

# Script: xchroot
# Description: A user-friendly command-line interface for mounting and unmounting
#              Linux chroot environments. It sources a library for its core logic.

# --- Setup ---
# Get the real directory of the script, even when it runs through a symlink.
SCRIPT_PATH="$(readlink -f "${BASH_SOURCE[0]}" 2>/dev/null || echo "${BASH_SOURCE[0]}")"
SCRIPT_DIR="$(cd "$(dirname "$SCRIPT_PATH")" && pwd)"

# Source the necessary libraries for core logic and logging.
source "${SCRIPT_DIR}/library:log.sh"
source "${SCRIPT_DIR}/xchroot/lib.sh"

# --- Functions ---

# Function to display the help message.
show_help() {
    echo "Usage: $(basename "$0") [command] [OPTIONS]"
    echo ""
    echo "A helper script to easily mount and unmount Linux chroot environments."
    echo ""
    echo "Commands:"
    echo "  mount DEVICE [MOUNT_POINT]   Mounts the specified device."
    echo "                               If MOUNT_POINT is not provided, it defaults to"
    echo "                               '${DEFAULT_CHROOT_DIR}'."
    echo "                               Then opens a shell inside the chroot."
    echo ""
    echo "  enter [MOUNT_POINT]          Opens a shell inside a chroot already mounted."
    echo "                               If MOUNT_POINT is not provided, it defaults to"
    echo "                               '${DEFAULT_CHROOT_DIR}'."
    echo ""
    echo "  umount [MOUNT_POINT]         Unmounts the chroot environment."
    echo "                               If MOUNT_POINT is not provided, it defaults to"
    echo "                               '${DEFAULT_CHROOT_DIR}'."
    echo ""
    echo "  -h, --help                   Displays this help message."
    echo ""
    echo "Examples:"
    echo "  $(basename "$0") mount /dev/sda1"
    echo "  $(basename "$0") enter"
    echo "  $(basename "$0") umount /mnt/my_chroot"
}

# --- Main Script Logic ---

# The help needs no root and no dependency.
if [[ "$1" == "-h" || "$1" == "--help" ]]; then
    show_help
    exit 0
fi

# Run again through sudo by absolute path: sudo does not search ~/.local/bin.
if [[ $EUID -ne 0 ]]; then
    exec sudo "$SCRIPT_PATH" "$@"
fi

# Perform initial checks before proceeding.
check_root
check_dependencies

# Parse the main command.
case "$1" in
    mount)
        # Call the main mount function from the library.
        # Pass the device ($2) and optional mount point ($3).
        do_mount "$2" "$3"
        ;;
    enter)
        # Open a shell in a chroot already mounted ($2, optional).
        chroot_dir="${2:-$DEFAULT_CHROOT_DIR}"
        mountpoint -q "$chroot_dir" || die "${chroot_dir} is not mounted. Run 'mount' first."
        enter_chroot "$chroot_dir"
        ;;
    umount)
        # Call the main unmount function from the library.
        # Pass the optional mount point ($2).
        do_umount "$2"
        ;;
    -h|--help)
        show_help
        ;;
    "")
        # Handle case where no command is provided.
        print_message error "No command specified."
        show_help
        exit 1
        ;;
    *)
        # Handle invalid commands.
        print_message error "Invalid command: '$1'"
        show_help
        exit 1
        ;;
esac
