# StackStorm AWS Demo Setup

This repository contains Terraform configuration to deploy a StackStorm demo environment on AWS EC2 using Docker Compose.

## Prerequisites

- AWS account with appropriate permissions
- AWS CLI configured with credentials
- Terraform installed (v1.0+)
- An existing EC2 key pair in your AWS account

## Architecture

This setup deploys:
- 1 EC2 instance (t3.large) running Ubuntu 22.04 LTS
- StackStorm components running in Docker containers
- Security group with necessary ports open
- Elastic IP for stable public access

StackStorm components include:
- MongoDB (database)
- RabbitMQ (message queue)
- PostgreSQL (Mistral workflow database)
- Redis (coordination)
- StackStorm services (API, Auth, Stream, Workers, etc.)
- Web UI

## Quick Start

### 1. Configure Variables

Copy the example variables file and edit it:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and set:
- `key_pair_name`: Your AWS EC2 key pair name
- `aws_region`: Your preferred AWS region
- `allowed_ssh_cidr`: Your IP address for SSH access (recommended for security)

### 2. Deploy Infrastructure

Initialize Terraform:

```bash
terraform init
```

Review the planned changes:

```bash
terraform plan
```

Apply the configuration:

```bash
terraform apply
```

Type `yes` when prompted to confirm.

### 3. Wait for Installation

The instance will take approximately 10-15 minutes to:
- Install Docker
- Download StackStorm containers
- Start all services
- Create default admin user

### 4. Access StackStorm

After deployment completes, Terraform will output:

```
stackstorm_web_ui = "https://<PUBLIC_IP>"
ssh_command = "ssh -i /path/to/your-key.pem ubuntu@<PUBLIC_IP>"
```

To view outputs again:

```bash
terraform output
```

To view the default password:

```bash
terraform output stackstorm_credentials
```

### 5. Login to StackStorm

Open your browser and navigate to the Web UI URL.

**Default Credentials:**
- Username: `st2admin`
- Password: `Ch@ngeMe`

**Note:** You may get a security warning about the SSL certificate. This is expected for the demo setup.

## Accessing the Instance

SSH into the instance:

```bash
ssh -i /path/to/your-key.pem ubuntu@<PUBLIC_IP>
```

Once connected, you can:

View running containers:
```bash
docker ps
```

View logs:
```bash
cd /opt/stackstorm
docker compose logs -f
```

Access StackStorm CLI:
```bash
docker exec -it st2-client bash
st2 login st2admin -p 'Ch@ngeMe'
st2 action list
```

## Using StackStorm

### Basic Commands

List available actions:
```bash
st2 action list
```

Execute a simple action:
```bash
st2 run core.echo message="Hello StackStorm!"
```

List installed packs:
```bash
st2 pack list
```

Install a new pack:
```bash
st2 pack install ansible
```

### Pre-installed Packs

The setup includes:
- `linux`: Linux system actions
- `git`: Git repository operations
- `aws`: AWS integration

## Demo Pack - Use Cases

This repository includes a comprehensive **demo pack** with real-world automation use cases. The demo pack showcases StackStorm's capabilities through practical examples.

### Installing the Demo Pack

After deploying the infrastructure, install the demo pack:

```bash
# Run the automated deployment script
./scripts/deploy_demo_pack.sh
```

Or manually:

```bash
# SSH to the instance
ssh -i your-key.pem ubuntu@<PUBLIC_IP>

# Copy pack to container
docker cp /path/to/demo_pack st2-client:/opt/stackstorm/packs/

# Install dependencies and register
docker exec -it st2-client bash
cd /opt/stackstorm/packs/demo_pack
pip install -r requirements.txt
st2ctl reload --register-all
```

### Demo Pack Use Cases

The demo pack includes 5 practical use cases:

#### 1. Disk Space Auto-Remediation
- Monitors disk usage every 15 minutes
- Automatically cleans temporary files when threshold exceeded
- Sends notifications at each step
- Verifies cleanup success

```bash
st2 run demo_pack.disk_space_remediation threshold=80 auto_cleanup=true
```

#### 2. AWS EC2 Health Monitoring
- Checks instance health via AWS APIs
- Automatically restarts unhealthy instances
- Verifies recovery after restart
- Escalates if issues persist

```bash
st2 run demo_pack.aws_instance_health_monitor \
  instance_ids='["i-xxxxx"]' \
  region=us-east-1 \
  auto_restart=true
```

#### 3. Incident Response Automation
- Handles multiple incident types (disk_full, instance_down, security_alert, high_cpu)
- Routes to appropriate remediation workflow
- Sends notifications to relevant teams
- Creates audit trail

```bash
st2 run demo_pack.incident_response \
  incident_type=disk_full \
  severity=warning \
  affected_resource="/dev/sda1" \
  description="Disk usage at 95%"
```

#### 4. Webhook-Based Integration
- Accepts incidents from external systems
- Triggers automated remediation workflows
- Integrates with monitoring tools (CloudWatch, Prometheus, etc.)

```bash
curl -X POST http://<PUBLIC_IP>:9101/api/v1/webhooks/incident \
  -H "Content-Type: application/json" \
  -d '{
    "type": "high_cpu",
    "severity": "warning",
    "resource": "web-server",
    "description": "CPU usage high"
  }'
```

#### 5. Scheduled Maintenance
- Daily cleanups via cron triggers
- Weekly health reports
- Automated backup tasks

### Demo Resources

- **DEMO_GUIDE.md**: Complete demonstration script with talking points
- **packs/demo_pack/USECASES.md**: Detailed use case documentation
- **packs/demo_pack/README.md**: Pack installation and configuration
- **scripts/quick_test.sh**: Quick validation script

### Quick Demo

```bash
# SSH to instance
ssh -i your-key.pem ubuntu@<PUBLIC_IP>

# Access StackStorm CLI
docker exec -it st2-client bash
st2 login st2admin -p 'Ch@ngeMe'

# Test demo pack actions
st2 run demo_pack.check_disk_usage
st2 run demo_pack.send_notification message="Test notification"

# Run a workflow
st2 run demo_pack.disk_space_remediation threshold=80 auto_cleanup=false

# View executions
st2 execution list --pack=demo_pack
```

For complete demonstration instructions, see **DEMO_GUIDE.md**.

## Ports and Access

The security group opens:
- Port 22: SSH access
- Port 80: HTTP Web UI
- Port 443: HTTPS Web UI
- Port 9100: StackStorm Auth API
- Port 9101: StackStorm API
- Port 15672: RabbitMQ Management (internal)

## Cost Considerations

Running this demo environment will incur AWS charges:
- t3.large EC2 instance
- 30 GB EBS storage
- Elastic IP (when instance is running)
- Data transfer

Estimated cost: ~$60-80/month if left running continuously.

**Remember to destroy resources when done testing!**

## Cleanup

To destroy all resources and stop incurring charges:

```bash
terraform destroy
```

Type `yes` when prompted to confirm.

## Troubleshooting

### Installation not complete

SSH into the instance and check:

```bash
sudo tail -f /var/log/cloud-init-output.log
```

Wait for the message "StackStorm installation complete!"

### Services not running

Check Docker containers:

```bash
cd /opt/stackstorm
docker compose ps
docker compose logs
```

Restart services:

```bash
docker compose restart
```

### Cannot access Web UI

Check security group rules allow your IP address.

Verify the instance is running:
```bash
terraform show | grep instance_state
```

## Customization

### Change Instance Type

Edit `variables.tf` or set in `terraform.tfvars`:

```hcl
instance_type = "t3.xlarge"
```

### Change Region

Update `terraform.tfvars`:

```hcl
aws_region = "us-west-2"
```

**Important:** Also update the AMI ID for the new region. Find Ubuntu 22.04 LTS AMI for your region at: https://cloud-images.ubuntu.com/locator/ec2/

### Add More Packs

Edit `user-data.sh` and add pack install commands:

```bash
docker exec st2-client st2 pack install ansible
docker exec st2-client st2 pack install slack
```

Or install manually after deployment via SSH.

## Security Notes

1. **Change the default password** for st2admin immediately after first login
2. Restrict `allowed_ssh_cidr` to your IP address only
3. This is a demo setup - do not use for production without proper hardening
4. Consider using AWS Systems Manager Session Manager instead of direct SSH
5. Implement proper SSL certificates for production use

## Resources

- [StackStorm Documentation](https://docs.stackstorm.com/)
- [StackStorm Exchange](https://exchange.stackstorm.org/)
- [StackStorm GitHub](https://github.com/StackStorm/st2)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)

## Support

For StackStorm issues, visit the [community forum](https://forum.stackstorm.com/) or check the official documentation.
