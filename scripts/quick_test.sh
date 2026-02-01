#!/bin/bash
# Quick test script to verify demo pack functionality

echo "Testing StackStorm Demo Pack..."
echo "================================"

# Test basic action
echo ""
echo "1. Testing disk usage check..."
st2 run demo_pack.check_disk_usage threshold=80

# Test notification
echo ""
echo "2. Testing notification..."
st2 run demo_pack.send_notification \
  message="Test notification from demo pack" \
  severity=info \
  channels='["log"]'

# Test cleanup (dry run)
echo ""
echo "3. Testing cleanup (dry run)..."
st2 run demo_pack.cleanup_temp_files dry_run=true

# Test workflow
echo ""
echo "4. Testing disk remediation workflow..."
st2 run demo_pack.disk_space_remediation \
  threshold=80 \
  auto_cleanup=false

# List recent executions
echo ""
echo "5. Recent executions:"
st2 execution list --pack=demo_pack -n 10

echo ""
echo "================================"
echo "Test complete! Check the execution results above."
