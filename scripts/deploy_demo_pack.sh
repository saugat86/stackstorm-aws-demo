#!/bin/bash
set -e

echo "=========================================="
echo "StackStorm Demo Pack Deployment Script"
echo "=========================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Get instance IP from terraform
INSTANCE_IP=$(terraform output -raw instance_public_ip 2>/dev/null)

if [ -z "$INSTANCE_IP" ]; then
    echo -e "${RED}Error: Could not get instance IP from terraform output${NC}"
    echo "Make sure you have deployed the infrastructure with 'terraform apply'"
    exit 1
fi

echo -e "${GREEN}Found StackStorm instance at: ${INSTANCE_IP}${NC}"

# Find SSH key
echo ""
echo "Please provide the path to your SSH private key:"
read -r SSH_KEY

if [ ! -f "$SSH_KEY" ]; then
    echo -e "${RED}Error: SSH key not found at ${SSH_KEY}${NC}"
    exit 1
fi

# Wait for instance to be ready
echo -e "${YELLOW}Waiting for instance to be ready...${NC}"
for i in {1..30}; do
    if ssh -i "$SSH_KEY" -o ConnectTimeout=5 -o StrictHostKeyChecking=no ubuntu@"$INSTANCE_IP" "echo 'Connected'" 2>/dev/null; then
        echo -e "${GREEN}Instance is ready!${NC}"
        break
    fi
    echo -n "."
    sleep 10
done

# Create temporary directory for transfer
TEMP_DIR=$(mktemp -d)
echo -e "${YELLOW}Copying demo pack to temporary directory...${NC}"
cp -r packs/demo_pack "$TEMP_DIR/"

# Make scripts executable
chmod +x "$TEMP_DIR/demo_pack/actions/scripts/"*

# Transfer demo pack to instance
echo -e "${YELLOW}Transferring demo pack to instance...${NC}"
scp -i "$SSH_KEY" -o StrictHostKeyChecking=no -r "$TEMP_DIR/demo_pack" ubuntu@"$INSTANCE_IP":/tmp/

# Install demo pack
echo -e "${YELLOW}Installing demo pack...${NC}"
ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no ubuntu@"$INSTANCE_IP" << 'ENDSSH'
# Wait for StackStorm to be ready
echo "Waiting for StackStorm services to be ready..."
for i in {1..60}; do
    if docker exec st2-client st2 --version 2>/dev/null; then
        echo "StackStorm is ready!"
        break
    fi
    echo -n "."
    sleep 5
done

# Copy pack to container
echo "Copying pack to StackStorm container..."
docker cp /tmp/demo_pack st2-client:/opt/stackstorm/packs/

# Make scripts executable inside container
docker exec st2-client bash -c "chmod +x /opt/stackstorm/packs/demo_pack/actions/scripts/*"

# Install Python dependencies
echo "Installing Python dependencies..."
docker exec st2-client bash -c "pip install boto3 2>/dev/null || true"

# Register the pack
echo "Registering demo pack..."
docker exec st2-client st2ctl reload --register-all

# Verify installation
echo ""
echo "Verifying installation..."
docker exec st2-client st2 action list --pack=demo_pack

echo ""
echo "Installation complete!"
ENDSSH

# Cleanup
rm -rf "$TEMP_DIR"

echo ""
echo -e "${GREEN}=========================================="
echo "Demo Pack Deployed Successfully!"
echo -e "==========================================${NC}"
echo ""
echo "Next steps:"
echo "1. SSH to instance: ssh -i $SSH_KEY ubuntu@$INSTANCE_IP"
echo "2. Access StackStorm CLI: docker exec -it st2-client bash"
echo "3. Login: st2 login st2admin -p 'Ch@ngeMe'"
echo "4. Test action: st2 run demo_pack.check_disk_usage"
echo ""
echo "Web UI: https://$INSTANCE_IP"
echo "Username: st2admin"
echo "Password: Ch@ngeMe"
echo ""
echo "See DEMO_GUIDE.md for complete demonstration instructions"
echo ""
