#!/bin/bash

PATH=${1:-"/"}
THRESHOLD=${2:-80}

# Get disk usage percentage (without the % sign)
USAGE=$(df -h "$PATH" | awk 'NR==2 {print $5}' | sed 's/%//')

echo "Disk usage for $PATH: ${USAGE}%"

if [ "$USAGE" -ge "$THRESHOLD" ]; then
    echo "WARNING: Disk usage (${USAGE}%) exceeds threshold (${THRESHOLD}%)"
    exit 1
else
    echo "OK: Disk usage is within acceptable range"
    exit 0
fi
