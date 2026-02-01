#!/usr/bin/env python3

import sys
import json
import boto3
from datetime import datetime

def check_instance_health(instance_ids=None, tags=None, region="us-east-1"):
    """Check health status of EC2 instances"""

    try:
        ec2 = boto3.client('ec2', region_name=region)

        # Build filters
        filters = []
        if tags:
            for key, value in tags.items():
                filters.append({'Name': f'tag:{key}', 'Values': [value]})

        # Get instances
        if instance_ids:
            response = ec2.describe_instances(InstanceIds=instance_ids)
        elif filters:
            response = ec2.describe_instances(Filters=filters)
        else:
            response = ec2.describe_instances()

        instances_health = []
        unhealthy_count = 0

        for reservation in response['Reservations']:
            for instance in reservation['Instances']:
                instance_id = instance['InstanceId']
                state = instance['State']['Name']

                # Get instance status checks
                status_response = ec2.describe_instance_status(
                    InstanceIds=[instance_id],
                    IncludeAllInstances=True
                )

                status_checks = "unknown"
                if status_response['InstanceStatuses']:
                    status_info = status_response['InstanceStatuses'][0]
                    instance_status = status_info.get('InstanceStatus', {}).get('Status', 'unknown')
                    system_status = status_info.get('SystemStatus', {}).get('Status', 'unknown')
                    status_checks = f"Instance: {instance_status}, System: {system_status}"

                is_healthy = state == 'running' and 'ok' in status_checks.lower()

                if not is_healthy:
                    unhealthy_count += 1

                instance_info = {
                    'instance_id': instance_id,
                    'state': state,
                    'status_checks': status_checks,
                    'healthy': is_healthy,
                    'private_ip': instance.get('PrivateIpAddress', 'N/A'),
                    'instance_type': instance['InstanceType']
                }

                instances_health.append(instance_info)

        result = {
            'status': 'success',
            'total_instances': len(instances_health),
            'unhealthy_count': unhealthy_count,
            'instances': instances_health,
            'timestamp': datetime.now().isoformat()
        }

        print(json.dumps(result, indent=2))

        # Exit with error if any unhealthy instances found
        return 1 if unhealthy_count > 0 else 0

    except Exception as e:
        error_result = {
            'status': 'error',
            'message': str(e),
            'timestamp': datetime.now().isoformat()
        }
        print(json.dumps(error_result, indent=2))
        return 2

if __name__ == "__main__":
    import ast

    instance_ids = ast.literal_eval(sys.argv[1]) if len(sys.argv) > 1 and sys.argv[1] != "None" else None
    tags = ast.literal_eval(sys.argv[2]) if len(sys.argv) > 2 and sys.argv[2] != "None" else None
    region = sys.argv[3] if len(sys.argv) > 3 else "us-east-1"

    exit_code = check_instance_health(instance_ids, tags, region)
    sys.exit(exit_code)
