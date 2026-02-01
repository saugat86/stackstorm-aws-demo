# StackStorm AWS Demo Guide

Complete guide for setting up and demonstrating StackStorm automation use cases on AWS.

## Quick Start

### 1. Deploy Infrastructure

```bash
# Configure deployment
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your settings

# Deploy
terraform init
terraform apply

# Get connection info
terraform output
```

### 2. Access StackStorm

```bash
# SSH to instance
ssh -i your-key.pem ubuntu@<PUBLIC_IP>

# Access StackStorm CLI
docker exec -it st2-client bash

# Login
st2 login st2admin -p 'Ch@ngeMe'

# Verify installation
st2 --version
st2 action list
```

### 3. Install Demo Pack

```bash
# Copy demo pack to the instance
scp -i your-key.pem -r packs/demo_pack ubuntu@<PUBLIC_IP>:/tmp/

# SSH to instance and install
ssh -i your-key.pem ubuntu@<PUBLIC_IP>
docker cp /tmp/demo_pack st2-client:/opt/stackstorm/packs/

# Inside st2-client container
docker exec -it st2-client bash
cd /opt/stackstorm/packs/demo_pack

# Make scripts executable
chmod +x actions/scripts/*.sh
chmod +x actions/scripts/*.py

# Install Python dependencies if needed
pip install boto3

# Register the pack
st2ctl reload --register-all

# Verify installation
st2 action list --pack=demo_pack
```

---

## Demo Scenarios

### Demo 1: Basic Actions (5 minutes)

**Objective**: Show simple automation actions.

```bash
# 1. Check disk usage
st2 run demo_pack.check_disk_usage threshold=80

# 2. Send a notification
st2 run demo_pack.send_notification \
  message="Hello from StackStorm!" \
  severity=info \
  channels='["log"]'

# 3. Dry run cleanup
st2 run demo_pack.cleanup_temp_files dry_run=true

# Show execution history
st2 execution list -n 5
```

**Talking Points**:
- Actions are reusable building blocks
- Can be written in any language (Python, Bash, etc.)
- Easy to test individually
- All executions are tracked

### Demo 2: Disk Space Auto-Remediation (10 minutes)

**Objective**: Demonstrate automated problem detection and remediation.

**Setup**:
```bash
# Create a large file to trigger threshold
docker exec st2-client bash -c "dd if=/dev/zero of=/tmp/largefile bs=1M count=1000"

# Verify disk usage is high
docker exec st2-client df -h /tmp
```

**Execute Workflow**:
```bash
# Run the remediation workflow
st2 run demo_pack.disk_space_remediation \
  threshold=70 \
  auto_cleanup=true

# Watch execution in real-time
st2 execution tail <execution-id>

# View workflow steps
st2 execution get <execution-id> -k tasks
```

**Talking Points**:
- Workflows chain multiple actions
- Conditional logic (if disk high, then cleanup)
- Notifications at each step
- Automatic retry and error handling
- Can run on schedule (show rule)

```bash
# Show the rule
st2 rule get demo_pack.disk_space_monitor
```

### Demo 3: AWS Health Monitoring (10 minutes)

**Objective**: Show cloud infrastructure automation.

**Prerequisites**:
```bash
# Configure AWS credentials
docker exec -it st2-client bash
aws configure
# Enter your AWS credentials
```

**Execute**:
```bash
# Check health of your StackStorm instance
INSTANCE_ID=$(curl -s http://169.254.169.254/latest/meta-data/instance-id)

st2 run demo_pack.aws_check_instance_health \
  instance_ids="[\"${INSTANCE_ID}\"]" \
  region=us-east-1

# Run full monitoring workflow
st2 run demo_pack.aws_instance_health_monitor \
  instance_ids="[\"${INSTANCE_ID}\"]" \
  region=us-east-1 \
  auto_restart=false
```

**Talking Points**:
- Integrate with cloud provider APIs
- Monitor infrastructure health
- Automatic recovery from failures
- Multi-step workflows with verification
- Can extend to other AWS services (RDS, ELB, etc.)

### Demo 4: Incident Response (15 minutes)

**Objective**: Show complex workflow orchestration with branching logic.

**Execute Different Incident Types**:

```bash
# 1. Disk Full Incident
st2 run demo_pack.incident_response \
  incident_type=disk_full \
  severity=warning \
  affected_resource="/dev/sda1" \
  description="Disk usage at 95%"

# Watch the workflow execute
st2 execution get <execution-id>

# 2. Instance Down Incident
st2 run demo_pack.incident_response \
  incident_type=instance_down \
  severity=critical \
  affected_resource="${INSTANCE_ID}" \
  description="Instance failed health check"

# 3. Security Alert
st2 run demo_pack.incident_response \
  incident_type=security_alert \
  severity=critical \
  affected_resource="${INSTANCE_ID}" \
  description="Suspicious login detected"

# 4. High CPU Incident
st2 run demo_pack.incident_response \
  incident_type=high_cpu \
  severity=warning \
  affected_resource="web-server-01" \
  description="CPU at 95% for 10 minutes"
```

**Talking Points**:
- Single workflow handles multiple incident types
- Different remediation for each type
- Escalation paths for failures
- Integration points for ticketing systems
- Notifications to appropriate teams
- Audit trail for compliance

### Demo 5: Webhook Integration (10 minutes)

**Objective**: Show event-driven automation via webhooks.

**Get Webhook URL**:
```bash
# The webhook URL is:
echo "http://$(terraform output -raw instance_public_ip):9101/api/v1/webhooks/incident"
```

**Trigger from External System**:

```bash
# From your local machine or another system
PUBLIC_IP=$(terraform output -raw instance_public_ip)

# Trigger disk full incident
curl -X POST http://${PUBLIC_IP}:9101/api/v1/webhooks/incident \
  -H "Content-Type: application/json" \
  -d '{
    "type": "disk_full",
    "severity": "critical",
    "resource": "/dev/sda1",
    "description": "Disk usage at 98%"
  }'

# Trigger security alert
curl -X POST http://${PUBLIC_IP}:9101/api/v1/webhooks/incident \
  -H "Content-Type: application/json" \
  -d '{
    "type": "security_alert",
    "severity": "critical",
    "resource": "database-server",
    "description": "Failed login attempts exceeded threshold"
  }'

# Verify execution
ssh -i your-key.pem ubuntu@${PUBLIC_IP}
docker exec st2-client st2 execution list --action=demo_pack.incident_response -n 5
```

**Talking Points**:
- Webhooks enable integration with any system
- Works with monitoring tools (CloudWatch, Prometheus, Datadog)
- CI/CD integration (GitHub, GitLab, Jenkins)
- Ticketing systems (Jira, ServiceNow)
- No polling required - truly event-driven

### Demo 6: Scheduled Automation (5 minutes)

**Objective**: Show timer-based automation.

**Show Existing Rules**:
```bash
# List all rules
st2 rule list --pack=demo_pack

# Show disk space monitoring rule
st2 rule get demo_pack.disk_space_monitor
```

**Create New Scheduled Task**:
```bash
# Create a cron-based rule for daily cleanup
cat > /tmp/daily_cleanup.yaml <<EOF
---
name: daily_cleanup
pack: demo_pack
description: Daily cleanup at 2 AM UTC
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
EOF

# Copy and register
docker cp /tmp/daily_cleanup.yaml st2-client:/opt/stackstorm/packs/demo_pack/rules/
docker exec st2-client st2ctl reload --register-rules

# Verify rule is active
docker exec st2-client st2 rule get demo_pack.daily_cleanup
```

**Talking Points**:
- Two types of timers: Interval and Cron
- Interval: Run every N minutes/hours
- Cron: Specific times/days
- Rules can be enabled/disabled dynamically
- Perfect for maintenance windows

---

## Web UI Demo

### Access Web UI

Open browser: `https://<PUBLIC_IP>`

Login: `st2admin` / `Ch@ngeMe`

### Walkthrough

1. **Dashboard**
   - Show recent executions
   - Filter by status (success/failed)
   - Quick action execution

2. **Actions Tab**
   - Browse available actions
   - Show demo_pack actions
   - Execute action from UI
   - View parameters and metadata

3. **Rules Tab**
   - View active rules
   - Show rule criteria and triggers
   - Enable/disable rules
   - Create new rule via UI

4. **History Tab**
   - View execution history
   - Filter by action/status/date
   - Click execution for details
   - View task breakdown for workflows
   - Download execution logs

5. **Inquiry (Manual Approvals)**
   - Show pending approvals
   - Approve/reject workflows
   - Useful for change management

---

## Advanced Demonstrations

### ChatOps Integration

**Setup Slack** (if time permits):

```bash
# Install Slack pack
docker exec st2-client st2 pack install slack

# Configure
docker exec st2-client st2 pack config slack
```

**Show Aliases**:
```bash
st2 action-alias list --pack=demo_pack

# Test alias execution
st2 run core.local cmd="st2 action-alias execute 'check disk'"
```

### Metrics and Monitoring

**Show Execution Statistics**:

```bash
# Total executions
st2 execution list --pack=demo_pack -n 100 | wc -l

# Success rate
SUCCESS=$(st2 execution list --pack=demo_pack --status=succeeded -n 100 | wc -l)
TOTAL=$(st2 execution list --pack=demo_pack -n 100 | wc -l)
echo "Success rate: $(echo "scale=2; $SUCCESS * 100 / $TOTAL" | bc)%"

# View execution by action
st2 execution list --pack=demo_pack -a action

# Export to JSON for analysis
st2 execution list --pack=demo_pack -n 50 -j > executions.json
```

### Pack Development Workflow

**Show pack structure**:
```bash
docker exec st2-client tree /opt/stackstorm/packs/demo_pack -L 2

# Show action metadata
docker exec st2-client cat /opt/stackstorm/packs/demo_pack/actions/check_disk_usage.yaml

# Show workflow definition
docker exec st2-client cat /opt/stackstorm/packs/demo_pack/actions/workflows/disk_space_remediation.yaml
```

---

## Troubleshooting During Demo

### Common Issues

**1. Execution Failed**
```bash
# Get detailed error
st2 execution get <execution-id> -d

# Check action runner logs
docker logs st2-actionrunner
```

**2. Rule Not Triggering**
```bash
# Verify rule is enabled
st2 rule get <rule-name>

# Check rule engine logs
docker logs st2-rulesengine

# Manually trigger for testing
st2 run <action-ref>
```

**3. AWS Credentials Issues**
```bash
# Verify credentials
docker exec st2-client aws sts get-caller-identity

# Check IAM permissions
docker exec st2-client aws ec2 describe-instances --region us-east-1
```

**4. Workflow Stuck**
```bash
# Cancel execution
st2 execution cancel <execution-id>

# Re-run with updated parameters
st2 run <action-ref> <parameters>
```

---

## Presentation Tips

### Demo Flow (30-45 minutes)

1. **Introduction (5 min)**
   - What is StackStorm
   - Event-driven automation
   - Use case overview

2. **Basic Actions (5 min)**
   - Run simple actions
   - Show execution tracking

3. **Workflows (10 min)**
   - Disk space remediation demo
   - Show workflow visualization
   - Explain branching logic

4. **Cloud Integration (10 min)**
   - AWS health monitoring
   - Auto-remediation

5. **Event-Driven (10 min)**
   - Webhook integration
   - Incident response
   - Show different incident types

6. **Q&A (5-10 min)**

### Key Messages

- **Automation at Scale**: Handle repetitive tasks automatically
- **Faster Response**: Reduce MTTR from hours to minutes
- **Consistency**: Same process every time
- **Extensible**: 150+ packs available
- **Open Source**: Community-driven

### Backup Demo Ideas

If something fails:

1. **Show Web UI**: Browse actions, rules, executions
2. **Show Pack Exchange**: Browse available integrations
3. **Discuss Use Cases**: Real-world examples from docs
4. **Architecture Dive**: Explain components and how they work

---

## Post-Demo Actions

### Share Materials

```bash
# Export demo pack
docker exec st2-client tar -czf /tmp/demo_pack.tar.gz -C /opt/stackstorm/packs demo_pack

# Copy from container
docker cp st2-client:/tmp/demo_pack.tar.gz ./demo_pack.tar.gz

# Provide to attendees
```

### Provide Resources

- GitHub repository with code
- StackStorm documentation links
- Community forum
- Slack community
- Pack exchange

### Follow-up

- Schedule workshop for hands-on practice
- Provide sandbox environment
- Offer consultation for specific use cases
- Share recording (if recorded)

---

## Cleanup After Demo

```bash
# Destroy AWS resources
terraform destroy

# Verify cleanup
aws ec2 describe-instances --filters "Name=tag:Name,Values=stackstorm-demo"
```

---

## Customization for Your Demo

### Modify for Your Use Case

1. **Replace AWS with Your Cloud**
   - Azure: Use Azure pack
   - GCP: Use GCP pack
   - On-prem: Use VMware, OpenStack packs

2. **Add Your Tools**
   - Monitoring: Prometheus, Datadog, New Relic
   - Ticketing: Jira, ServiceNow
   - Communication: Slack, MS Teams, PagerDuty

3. **Industry-Specific Scenarios**
   - Financial: Compliance workflows
   - Healthcare: HIPAA audit automation
   - E-commerce: Order processing automation
   - DevOps: CI/CD pipeline orchestration

### Template for New Use Case

```yaml
---
name: your_usecase_workflow
version: 1.0
description: Your description

input:
  - param1
  - param2

tasks:
  step1:
    action: pack.action_name
    input:
      param: <% ctx().param1 %>
    next:
      - when: <% succeeded() %>
        do: step2
      - when: <% failed() %>
        do: error_handler

  step2:
    action: pack.another_action

  error_handler:
    action: demo_pack.send_notification
    input:
      message: "Workflow failed!"
      severity: "critical"
```

---

## Additional Resources

- **StackStorm Docs**: https://docs.stackstorm.com/
- **Exchange**: https://exchange.stackstorm.org/
- **GitHub**: https://github.com/StackStorm/st2
- **Forum**: https://forum.stackstorm.com/
- **Slack**: https://stackstorm.com/community-signup

## Support

For issues with this demo:
1. Check logs: `docker compose logs`
2. Verify connectivity: `st2 action list`
3. Restart services: `docker compose restart`
4. Re-deploy if needed: `terraform destroy && terraform apply`

Good luck with your demo!
