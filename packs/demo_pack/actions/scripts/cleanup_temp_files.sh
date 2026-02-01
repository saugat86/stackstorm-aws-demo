#!/bin/bash

DRY_RUN=${1:-"false"}

echo "Starting temporary file cleanup..."

TEMP_DIRS=(
    "/tmp"
    "/var/tmp"
)

TOTAL_FREED=0

for DIR in "${TEMP_DIRS[@]}"; do
    if [ -d "$DIR" ]; then
        echo "Checking $DIR..."

        # Find files older than 7 days
        if [ "$DRY_RUN" = "true" ]; then
            echo "[DRY RUN] Would delete files older than 7 days in $DIR"
            find "$DIR" -type f -mtime +7 -ls 2>/dev/null | head -10
        else
            # Actually delete files
            BEFORE=$(du -sb "$DIR" 2>/dev/null | awk '{print $1}')
            find "$DIR" -type f -mtime +7 -delete 2>/dev/null
            AFTER=$(du -sb "$DIR" 2>/dev/null | awk '{print $1}')
            FREED=$((BEFORE - AFTER))
            TOTAL_FREED=$((TOTAL_FREED + FREED))
            echo "Freed $((FREED / 1024 / 1024)) MB from $DIR"
        fi
    fi
done

if [ "$DRY_RUN" = "true" ]; then
    echo "Dry run completed. No files were deleted."
else
    echo "Cleanup completed. Total space freed: $((TOTAL_FREED / 1024 / 1024)) MB"
fi

exit 0
