# StackStorm Demo Pack

A comprehensive demonstration pack showcasing StackStorm's automation capabilities with real-world use cases.

## Overview

This pack demonstrates:
- **Event-driven automation**: Respond to events automatically
- **Workflow orchestration**: Chain multiple actions with conditional logic
- **Cloud integration**: AWS infrastructure automation
- **Incident response**: Automated problem detection and remediation
- **Scheduled tasks**: Time-based automation
- **Webhook integration**: External system integration

## Pack Contents

### Actions

| Action | Description | Type |
|--------|-------------|------|
| `check_disk_usage` | Check disk usage against threshold | Shell |
| `cleanup_temp_files` | Clean temporary files | Shell |
| `send_notification` | Send multi-channel notifications | Python |
| `aws_check_instance_health` | Check EC2 instance health | Python |
| `aws_restart_instance` | Restart EC2 instance | Python |

### Workflows

| Workflow | Description |
|----------|-------------|
| `disk_space_remediation` | Monitor disk usage and auto-cleanup |
| `aws_instance_health_monitor` | Monitor and restart unhealthy EC2 instances |
| `incident_response` | Multi-type incident response workflow |

### Rules

| Rule | Trigger | Description |
|------|---------|-------------|
| `disk_space_monitor` | Interval (15 min) | Periodic disk space check |
| `aws_health_monitor` | Interval (5 min) | Periodic AWS health check |
| `webhook_incident_handler` | Webhook | Handle external incidents |

### Aliases (ChatOps)

- `check disk` - Check disk usage
- `cleanup disk` - Clean temporary files
- `check aws health` - Check EC2 instances

## Installation

### Prerequisites

- StackStorm 3.8+ installed
- Python 3.8+
- For AWS actions: AWS credentials configured

### Install Pack

```bash
# Copy pack to StackStorm packs directory
cp -r demo_pack /opt/stackstorm/packs/

# Install Python dependencies
cd /opt/stackstorm/packs/demo_pack
pip install -r requirements.txt

# Make scripts executable
chmod +x actions/scripts/*

# Register pack
st2ctl reload --register-all

# Verify installation
st2 action list --pack=demo_pack
```

## Quick Start

### 1. Test Basic Actions

```bash
# Check disk usage
st2 run demo_pack.check_disk_usage threshold=80

# Send notification
st2 run demo_pack.send_notification \
  message="Hello from StackStorm" \
  severity=info

# Cleanup temp files (dry run)
st2 run demo_pack.cleanup_temp_files dry_run=true
```

### 2. Run Workflows

```bash
# Disk space remediation
st2 run demo_pack.disk_space_remediation \
  threshold=80 \
  auto_cleanup=true

# View workflow execution
st2 execution get <execution-id>
```

### 3. Enable Automated Rules

```bash
# Enable disk space monitoring (runs every 15 min)
st2 rule enable demo_pack.disk_space_monitor

# Verify rule is active
st2 rule get demo_pack.disk_space_monitor
```

## Use Cases

### Use Case 1: Disk Space Auto-Remediation

**Scenario**: Automatically detect and fix disk space issues.

**How it works**:
1. Timer triggers every 15 minutes
2. Checks disk usage
3. If over threshold, cleans temp files
4. Sends notifications
5. Verifies cleanup success

**Enable**:
```bash
st2 rule enable demo_pack.disk_space_monitor
```

**Manual execution**:
```bash
st2 run demo_pack.disk_space_remediation threshold=80 auto_cleanup=true
```

### Use Case 2: AWS Health Monitoring

**Scenario**: Monitor EC2 instances and restart unhealthy ones.

**Prerequisites**:
```bash
# Configure AWS credentials
aws configure
```

**Test**:
```bash
st2 run demo_pack.aws_check_instance_health \
  instance_ids='["i-1234567890abcdef0"]' \
  region=us-east-1
```

**Enable automated monitoring**:
```bash
# Edit rule to enable
st2 rule get demo_pack.aws_health_monitor
# Set enabled: true and auto_restart as needed
```

### Use Case 3: Incident Response

**Scenario**: Automated response to different incident types.

**Supported types**:
- `disk_full` - Automatic cleanup
- `instance_down` - Restart instance
- `high_cpu` - Investigate and alert
- `security_alert` - Isolate and notify

**Trigger manually**:
```bash
st2 run demo_pack.incident_response \
  incident_type=disk_full \
  severity=warning \
  affected_resource="/dev/sda1" \
  description="Disk usage at 95%"
```

**Trigger via webhook**:
```bash
curl -X POST http://st2-server:9101/api/v1/webhooks/incident \
  -H "Content-Type: application/json" \
  -d '{
    "type": "high_cpu",
    "severity": "warning",
    "resource": "web-server-01",
    "description": "CPU at 95%"
  }'
```

## Configuration

### Pack Config

Create `/opt/stackstorm/configs/demo_pack.yaml`:

```yaml
---
# Slack webhook for notifications
slack_webhook_url: "https://hooks.slack.com/services/YOUR/WEBHOOK/URL"

# Email recipients
email_recipients:
  - "ops-team@example.com"
  - "oncall@example.com"

# Disk threshold
disk_threshold: 80

# AWS region
aws_region: "us-east-1"
```

Apply config:
```bash
st2ctl reload --register-configs
```

### AWS Credentials

```bash
# Option 1: AWS CLI
aws configure

# Option 2: Environment variables
export AWS_ACCESS_KEY_ID="your-key"
export AWS_SECRET_ACCESS_KEY="your-secret"
export AWS_DEFAULT_REGION="us-east-1"

# Option 3: IAM role (recommended for EC2)
# Attach IAM role with necessary permissions to EC2 instance
```

### Required AWS Permissions

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "ec2:DescribeInstances",
        "ec2:DescribeInstanceStatus",
        "ec2:RebootInstances"
      ],
      "Resource": "*"
    }
  ]
}
```

## Monitoring and Troubleshooting

### View Executions

```bash
# List recent executions
st2 execution list --pack=demo_pack -n 20

# Get execution details
st2 execution get <execution-id>

# Get workflow tasks
st2 execution get <execution-id> -k tasks

# Tail live execution
st2 execution tail <execution-id>
```

### View Logs

```bash
# Action runner logs
tail -f /var/log/st2/st2actionrunner.log

# Rule engine logs
tail -f /var/log/st2/st2rulesengine.log

# All logs
tail -f /var/log/st2/*.log
```

### Debugging

```bash
# Test action locally
cd /opt/stackstorm/packs/demo_pack/actions/scripts
./check_disk_usage.sh / 80

# Test Python action
python3 send_notification.py "Test message" "info" "log"

# Validate workflow
st2 action get demo_pack.disk_space_remediation -j | jq .
```

## Customization

### Add New Action

1. Create action metadata: `actions/my_action.yaml`
2. Create script: `actions/scripts/my_action.sh`
3. Make executable: `chmod +x actions/scripts/my_action.sh`
4. Register: `st2ctl reload --register-actions`

### Add New Workflow

1. Create workflow: `actions/workflows/my_workflow.yaml`
2. Use Orquesta syntax
3. Register: `st2ctl reload --register-actions`

### Add New Rule

1. Create rule: `rules/my_rule.yaml`
2. Define trigger, criteria, and action
3. Register: `st2ctl reload --register-rules`

## Examples

### Example 1: Chain Actions

```bash
# Check disk, then cleanup if needed
st2 run demo_pack.check_disk_usage threshold=80 && \
st2 run demo_pack.cleanup_temp_files dry_run=false
```

### Example 2: Workflow with Parameters

```bash
st2 run demo_pack.disk_space_remediation \
  threshold=70 \
  auto_cleanup=true
```

### Example 3: Schedule via Cron

Create `rules/custom_schedule.yaml`:

```yaml
---
name: nightly_cleanup
pack: demo_pack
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

## Integration Examples

### Prometheus AlertManager

```yaml
receivers:
  - name: 'stackstorm'
    webhook_configs:
      - url: 'http://st2-server:9101/api/v1/webhooks/incident'
        send_resolved: true
```

### AWS CloudWatch

Configure CloudWatch alarm action to trigger SNS → Lambda → StackStorm webhook.

### GitHub Actions

```yaml
- name: Notify StackStorm
  run: |
    curl -X POST http://st2-server:9101/api/v1/webhooks/incident \
      -H "Content-Type: application/json" \
      -d '{"type":"deployment","severity":"info","resource":"${{ github.repository }}"}'
```

## Best Practices

1. **Test Locally First**: Test actions before deploying
2. **Use Dry Run**: Test workflows without making changes
3. **Start Manual**: Run manually before enabling rules
4. **Monitor Executions**: Review execution history regularly
5. **Handle Errors**: Add error handlers in workflows
6. **Secure Credentials**: Use encrypted datastore for secrets
7. **Version Control**: Keep pack in git repository

## Testing

Run all tests:

```bash
# From StackStorm instance
cd /opt/stackstorm/packs/demo_pack
st2 run core.local cmd="./scripts/quick_test.sh"
```

## Contributing

To add new use cases:

1. Create action in `actions/`
2. Add workflow if needed in `actions/workflows/`
3. Create rule in `rules/`
4. Document in `USECASES.md`
5. Add tests

## License

Apache 2.0

## Support

For issues and questions:
- StackStorm Slack: https://stackstorm.com/community-signup
- Forum: https://forum.stackstorm.com/

## Resources

- [StackStorm Documentation](https://docs.stackstorm.com/)
- [Pack Development Guide](https://docs.stackstorm.com/reference/packs.html)
- [Workflow Language](https://docs.stackstorm.com/orquesta/)
- [Action Runners](https://docs.stackstorm.com/actions.html)
- [Rule Reference](https://docs.stackstorm.com/rules.html)
