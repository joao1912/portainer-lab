output "manager_private_ip" {
  description = "IP privado do manager Swarm"
  value       = aws_instance.manager.private_ip
}

output "manager_public_ip" {
  description = "IP público do manager Swarm"
  value       = aws_instance.manager.public_ip
}

output "worker_private_ip" {
  description = "IP privado do worker Swarm"
  value       = aws_instance.worker.private_ip
}

output "worker_public_ip" {
  description = "IP público do worker Swarm"
  value       = aws_instance.worker.public_ip
}

output "swarm_worker_token_ssm" {
  description = "Token do Swarm armazenado no Parameter Store (SSM)"
  value       = "Use AWS CLI ou Console para acessar /swarm-worker-token"
}

output "security_group_id" {
  description = "ID do security group usado pelas EC2s"
  value       = aws_security_group.ec2_sg.id
}

output "manager_instance_id" {
  description = "ID da instância Manager"
  value       = aws_instance.manager.id
}

output "worker_instance_id" {
  description = "ID da instância Worker"
  value       = aws_instance.worker.id
}
