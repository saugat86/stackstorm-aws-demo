#!/usr/bin/env python3

import sys
import json
from datetime import datetime

def send_notification(message, severity="info", channels=None):
    """Send notification via configured channels"""

    if channels is None:
        channels = ["log"]

    timestamp = datetime.now().isoformat()

    # Format message with severity
    severity_icons = {
        "info": "ℹ️",
        "warning": "⚠️",
        "critical": "🚨"
    }

    icon = severity_icons.get(severity, "📢")
    formatted_message = f"{icon} [{severity.upper()}] {message}"

    results = {}

    # Log channel (always available)
    if "log" in channels:
        print(f"[{timestamp}] {formatted_message}")
        results["log"] = "success"

    # Slack channel (placeholder - would use webhook)
    if "slack" in channels:
        print(f"[SLACK] Would send: {formatted_message}")
        results["slack"] = "simulated"

    # Email channel (placeholder - would use SMTP)
    if "email" in channels:
        print(f"[EMAIL] Would send: {formatted_message}")
        results["email"] = "simulated"

    return {
        "status": "success",
        "message": formatted_message,
        "channels": results,
        "timestamp": timestamp
    }

if __name__ == "__main__":
    message = sys.argv[1] if len(sys.argv) > 1 else "Test notification"
    severity = sys.argv[2] if len(sys.argv) > 2 else "info"
    channels = sys.argv[3].split(",") if len(sys.argv) > 3 else ["log"]

    result = send_notification(message, severity, channels)
    print(json.dumps(result, indent=2))
