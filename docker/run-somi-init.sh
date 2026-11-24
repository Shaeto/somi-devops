#!/bin/sh

# runs all .sh scripts (under user somi) from /somi-init.d AFTER /usr/sbin/somid was started

INIT_DIR="/somi-init.d"

if [ -d "$INIT_DIR" ]; then
    for file in $(ls "$INIT_DIR"/*.sh 2>/dev/null | sort); do
        if [ -f "$file" ]; then
            echo "--> Starting custom scripts from: $file"

            sh "$file"

            if [ $? -ne 0 ]; then
                echo "FATAL: Error in $file" >&2
                exit 1
            fi
        fi
    done
fi
