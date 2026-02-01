# StackStorm Demo Use Cases

This pack demonstrates practical automation scenarios using StackStorm. The use cases showcase event-driven automation, workflow orchestration, and incident response.

## Table of Contents

1. [Use Case 1: Disk Space Auto-Remediation](#use-case-1-disk-space-auto-remediation)
2. [Use Case 2: AWS EC2 Health Monitoring](#use-case-2-aws-ec2-health-monitoring)
3. [Use Case 3: Incident Response Automation](#use-case-3-incident-response-automation)
4. [Use Case 4: Scheduled Maintenance](#use-case-4-scheduled-maintenance)
5. [Use Case 5: Webhook-Based Integration](#use-case-5-webhook-based-integration)

---

## Use Case 1: Disk Space Auto-Remediation

**Scenario**: Automatically monitor disk usage and clean up when space runs low.

**Business Value**:
- Prevents service outages due to full disks
- Reduces manual intervention
- Proactive problem resolution

### How It Works

1. **Timer triggers** every 15 minutes (configurable)
2. **Check disk usage** against threshold (default 80%)
3. **If threshold exceeded**:
   - Send warning notification
   - Automatically clean temporary files (files older than 7 days)
   - Verify cleanup was successful
   - Send success/failure notification
4. **If still high**: Alert for manual intervention

### Commands to Test

```bash
# Manual execution
st2 run demo_pack.check_disk_usage threshold=80

# Run cleanup manually
st2 run demo_pack.cleanup_temp_files dry_run=false

# Execute full workflow
st2 run demo_pack.disk_space_remediation threshold=80 auto_cleanup=true

# Check execution history
st2 execution list --action=demo_pack.disk_space_remediation
```

### ChatOps Commands

```
!check disk
!cleanup disk
```

### Rule Configuration

Located at: `rules/disk_space_monitor.yaml`

To modify check interval:
```yaml
trigger:
  parameters:
    unit: minutes
    delta: 15  # Change this value
```

---

## Use Case 2: AWS EC2 Health Monitoring

**Scenario**: Monitor EC2 instances and automatically restart unhealthy ones.

**Business Value**:
- Automated recovery from instance failures
- Reduced downtime
- 24/7 monitoring without human intervention

### How It Works

1. **Timer triggers** every 5 minutes
2. **Check instance health** (system status checks)
3. **If unhealthy instances found**:
   - Send alert notification
   - Automatically restart instances (if enabled)
   - Wait for instances to return to running state
   - Verify health after restart
4. **If still unhealthy**: Escalate to critical alert

### Prerequisites

Configure AWS credentials:

```bash
# In the StackStorm instance
docker exec -it st2-client bash

# Configure AWS CLI
aws configure

# Or set environment variables in docker-compose.yml
AWS_ACCESS_KEY_ID=your_key
AWS_SECRET_ACCESS_KEY=your_secret
AWS_DEFAULT_REGION=us-east-1
```

### Commands to Test

```bash
# Check health of specific instances
st2 run demo_pack.aws_check_instance_health \
  instance_ids='["i-1234567890abcdef0"]' \
  region=us-east-1

# Check all instances with specific tags
st2 run demo_pack.aws_check_instance_health \
  tags='{"Environment": "production"}' \
  region=us-east-1

# Restart an instance
st2 run demo_pack.aws_restart_instance \
  instance_id=i-1234567890abcdef0 \
  wait_for_running=true

# Execute full monitoring workflow
st2 run demo_pack.aws_instance_health_monitor \
  instance_ids='[]' \
  region=us-east-1 \
  auto_restart=false
```

### Enable Automated Monitoring

Edit `rules/aws_health_monitor.yaml`:

```yaml
enabled: true  # Change from false to true

action:
  parameters:
    auto_restart: true  # Enable automatic restart
```

Then reload rules:
```bash
st2ctl reload --register-rules
```

---

## Use Case 3: Incident Response Automation

**Scenario**: Automated response to various types of incidents with appropriate remediation actions.

**Business Value**:
- Faster incident response
- Consistent handling procedures
- Reduced mean time to recovery (MTTR)

### Supported Incident Types

1. **high_cpu**: Investigate high CPU usage
2. **disk_full**: Automatic disk cleanup
3. **instance_down**: Restart failed instances
4. **security_alert**: Isolate resource and notify security team

### How It Works

1. **Incident triggered** (via webhook, sensor, or manual)
2. **Classify incident** by type
3. **Execute appropriate handler**:
   - Gather diagnostic information
   - Attempt automated remediation
   - Send notifications to relevant teams
4. **Create ticket** for tracking
5. **Log resolution** steps

### Commands to Test

```bash
# Trigger disk full incident
st2 run demo_pack.incident_response \
  incident_type=disk_full \
  severity=warning \
  affected_resource=/dev/sda1 \
  description="Disk usage at 95%"

# Trigger instance down incident
st2 run demo_pack.incident_response \
  incident_type=instance_down \
  severity=critical \
  affected_resource=i-1234567890abcdef0 \
  description="Instance not responding to health checks"

# Trigger security alert
st2 run demo_pack.incident_response \
  incident_type=security_alert \
  severity=critical \
  affected_resource=i-1234567890abcdef0 \
  description="Unauthorized SSH attempts detected"

# View workflow execution
st2 execution get <execution-id>
```

---

## Use Case 4: Scheduled Maintenance

**Scenario**: Schedule regular maintenance tasks like backups, updates, and cleanups.

### Example: Daily Cleanup Schedule

Create a new rule file `rules/daily_cleanup.yaml`:

```yaml
---
name: daily_cleanup
pack: demo_pack
description: Daily cleanup at 2 AM
enabled: true

trigger:
  type: core.st2.CronTimer
  parameters:
    timezone: UTC
    hour: 2
    minute: 0

action:
  ref: demo_pack.cleanup_temp_files
  parameters:
    dry_run: false
```

### Example: Weekly AWS Health Report

```yaml
---
name: weekly_health_report
pack: demo_pack
description: Weekly AWS health report
enabled: true

trigger:
  type: core.st2.CronTimer
  parameters:
    timezone: UTC
    day_of_week: 0  # Sunday
    hour: 9
    minute: 0

action:
  ref: demo_pack.aws_check_instance_health
  parameters:
    region: us-east-1
```

---

## Use Case 5: Webhook-Based Integration

**Scenario**: Integrate with external systems via webhooks for event-driven automation.

### How It Works

External systems (monitoring tools, CI/CD, etc.) send webhook requests to StackStorm, triggering automated workflows.

### Webhook URL Format

```
http://<stackstorm-ip>:9101/api/v1/webhooks/incident
```

### Example: Trigger Incident from External System

```bash
# Using curl
curl -X POST http://<stackstorm-ip>:9101/api/v1/webhooks/incident \
  -H "Content-Type: application/json" \
  -d '{
    "type": "high_cpu",
    "severity": "warning",
    "resource": "web-server-01",
    "description": "CPU usage above 90% for 5 minutes"
  }'

# Using Python
import requests

webhook_url = "http://<stackstorm-ip>:9101/api/v1/webhooks/incident"
payload = {
    "type": "disk_full",
    "severity": "critical",
    "resource": "/dev/sda1",
    "description": "Disk usage at 98%"
}

response = requests.post(webhook_url, json=payload)
print(response.json())
```

### Integration Examples

**1. AWS CloudWatch Integration**

Configure CloudWatch to send alerts to StackStorm webhook when CPU > 80%.

**2. Prometheus AlertManager**

```yaml
receivers:
  - name: 'stackstorm'
    webhook_configs:
      - url: 'http://<stackstorm-ip>:9101/api/v1/webhooks/incident'
```

**3. GitHub Webhooks**

Trigger deployments or testing when pull requests are merged.

**4. PagerDuty Integration**

Forward incidents from PagerDuty to StackStorm for automated remediation.

---

## Notification Channels

The demo pack supports multiple notification channels:

### 1. Log (Always Available)
Messages are logged to StackStorm logs.

### 2. Slack Integration

Configure Slack webhook in `configs/demo_pack.yaml`:

```yaml
---
slack_webhook_url: "https://hooks.slack.com/services/YOUR/WEBHOOK/URL"
```

### 3. Email Notifications

Install and configure the email pack:

```bash
st2 pack install email
st2 pack config email
```

Then configure recipients in `configs/demo_pack.yaml`:

```yaml
---
email_recipients:
  - "ops-team@example.com"
  - "oncall@example.com"
```

---

## Monitoring and Troubleshooting

### View Executions

```bash
# List recent executions
st2 execution list -n 20

# Filter by action
st2 execution list --action=demo_pack.disk_space_remediation

# Get detailed execution info
st2 execution get <execution-id>

# View execution output
st2 execution get <execution-id> -d
```

### View Active Rules

```bash
# List all rules
st2 rule list

# List rules from demo pack
st2 rule list --pack=demo_pack

# View specific rule
st2 rule get demo_pack.disk_space_monitor
```

### Debugging Workflows

```bash
# View workflow execution with full details
st2 execution get <execution-id> --detail

# Get workflow tasks
st2 execution get <execution-id> -k tasks

# Re-run failed execution
st2 execution re-run <execution-id>
```

### View Logs

```bash
# StackStorm service logs
docker compose logs -f st2api
docker compose logs -f st2actionrunner
docker compose logs -f st2rulesengine

# All logs
docker compose logs -f
```

---

## Advanced Scenarios

### Multi-Step Approval Workflow

Add manual approval steps to workflows:

```yaml
tasks:
  request_approval:
    action: core.ask
    input:
      route: "ops-channel"
      message: "Approve disk cleanup on production?"
    next:
      - when: <% succeeded() and result().response = "approved" %>
        do: cleanup_files
      - else: do
        do: notify_rejected
```

### Dynamic Action Chaining

Use Jinja templating and context variables:

```yaml
tasks:
  determine_action:
    action: core.local
    input:
      cmd: "echo <% ctx().incident_type %>"
    next:
      - publish:
          - next_action: <% switch(ctx().incident_type => ...) %>
        do: <% ctx().next_action %>
```

### Integration with External APIs

```bash
# Add HTTP actions
st2 run core.http url=https://api.example.com/status method=GET

# Chain with notifications
st2 run demo_pack.send_notification \
  message="API status: {{ result.output }}"
```

---

## Best Practices

1. **Start with Manual Execution**
   - Test actions individually before creating workflows
   - Use `dry_run` parameters where available

2. **Enable Auto-Remediation Gradually**
   - Start with notifications only
   - Monitor for false positives
   - Enable auto-remediation after validation

3. **Use Appropriate Severity Levels**
   - `info`: Routine operations
   - `warning`: Issues requiring attention
   - `critical`: Immediate action required

4. **Monitor Execution History**
   - Review executions regularly
   - Set up retention policies
   - Archive important executions

5. **Secure Webhooks**
   - Use authentication
   - Validate webhook payloads
   - Implement rate limiting

6. **Test in Non-Production First**
   - Create separate StackStorm instances
   - Use tags to differentiate environments
   - Validate workflows thoroughly

---

## Metrics and KPIs

Track automation effectiveness:

```bash
# Count executions by action
st2 execution list --action=demo_pack.* | wc -l

# Success rate
st2 execution list --status=succeeded --action=demo_pack.* | wc -l

# Average execution time
st2 execution list --action=demo_pack.disk_space_remediation -j | \
  jq '.[] | .elapsed_seconds' | awk '{sum+=$1} END {print sum/NR}'
```

### Sample Dashboard Metrics

- Total incidents handled
- Auto-remediation success rate
- Mean time to detection (MTTD)
- Mean time to recovery (MTTR)
- Manual interventions required
- Cost savings from automation

---

## Next Steps

1. **Customize Actions**: Modify scripts to match your environment
2. **Add More Workflows**: Create workflows for your specific use cases
3. **Integrate Tools**: Connect with your monitoring, ticketing, and communication tools
4. **Expand Rules**: Add more automated triggers
5. **Implement ChatOps**: Configure Slack/MS Teams for ChatOps
6. **Create Dashboards**: Build visualization dashboards for metrics

## Resources

- [StackStorm Documentation](https://docs.stackstorm.com/)
- [Workflow Language (Orquesta)](https://docs.stackstorm.com/orquesta/)
- [Rule Reference](https://docs.stackstorm.com/rules.html)
- [Action Reference](https://docs.stackstorm.com/actions.html)
- [Pack Development](https://docs.stackstorm.com/reference/packs.html)
