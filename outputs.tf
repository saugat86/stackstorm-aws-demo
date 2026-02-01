output "instance_id" {
  description = "ID of the EC2 instance"
  value       = aws_instance.stackstorm.id
}

output "instance_public_ip" {
  description = "Public IP address of the instance"
  value       = aws_eip.stackstorm_eip.public_ip
}

output "stackstorm_web_ui" {
  description = "URL for StackStorm Web UI"
  value       = "https://${aws_eip.stackstorm_eip.public_ip}"
}

output "ssh_command" {
  description = "SSH command to connect to the instance"
  value       = "ssh -i /path/to/your-key.pem ubuntu@${aws_eip.stackstorm_eip.public_ip}"
}

output "stackstorm_credentials" {
  description = "Default StackStorm credentials"
  value       = "Username: st2admin, Password: Ch@ngeMe"
  sensitive   = true
}
