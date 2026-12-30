output "instance_ips" {
  value = { for k, v in aws_instance.servers : k => v.public_ip }
}

output "jenkins_url" {
  value = "http://${aws_instance.servers["jenkins"].public_ip}:8080"
}

output "ecr_urls" {
  value = { for k, v in aws_ecr_repository.repos : k => v.repository_url }
}