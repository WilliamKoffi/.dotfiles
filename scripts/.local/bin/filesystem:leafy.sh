#!/bin/bash

source "$(dirname "$(readlink -f "$0")")/library:log.sh"

# Check if a directory was provided as an argument
if [ $# -eq 0 ]; then
    print_message error "Usage: $0 <directory>"
    print_message info "Prints every directory under <directory> that has no subdirectories."
    exit 1
fi

# Find directories without subdirectories
find "$1" -type d | while read -r dir; do
    # Check if the current directory has any subdirectories
    if [ -z "$(find "$dir" -mindepth 1 -type d)" ]; then
        # If no subdirectories are found, print the directory
        echo "$dir"
    fi
done

