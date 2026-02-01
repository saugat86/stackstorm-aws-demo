#!/usr/bin/env python3

import sys
import json
import boto3
import time
from datetime import datetime

def restart_instance(instance_id, region="us-east-1", wait_for_running=True):
    """Restart an EC2 instance"""

    try:
        ec2 = boto3.client('ec2', region_name=region)

        print(f"Restarting instance {instance_id}...")

        # Reboot the instance
        response = ec2.reboot_instances(InstanceIds=[instance_id])

        result = {
            'status': 'success',
            'instance_id': instance_id,
            'action': 'restart_initiated',
            'timestamp': datetime.now().isoformat()
        }

        # Wait for instance to be running if requested
        if wait_for_running:
            print(f"Waiting for instance {instance_id} to be running...")
            waiter = ec2.get_waiter('instance_running')
            waiter.wait(InstanceIds=[instance_id])

            # Get final state
            instance_info = ec2.describe_instances(InstanceIds=[instance_id])
            state = instance_info['Reservations'][0]['Instances'][0]['State']['Name']

            result['final_state'] = state
            result['wait_completed'] = True
            print(f"Instance {instance_id} is now {state}")

        print(json.dumps(result, indent=2))
        return 0

    except Exception as e:
        error_result = {
            'status': 'error',
            'instance_id': instance_id,
            'message': str(e),
            'timestamp': datetime.now().isoformat()
        }
        print(json.dumps(error_result, indent=2))
        return 1

if __name__ == "__main__":
    instance_id = sys.argv[1] if len(sys.argv) > 1 else None
    region = sys.argv[2] if len(sys.argv) > 2 else "us-east-1"
    wait = sys.argv[3].lower() == "true" if len(sys.argv) > 3 else True

    if not instance_id:
        print(json.dumps({'status': 'error', 'message': 'instance_id is required'}))
        sys.exit(1)

    exit_code = restart_instance(instance_id, region, wait)
    sys.exit(exit_code)
