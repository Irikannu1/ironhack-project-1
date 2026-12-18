# Server addresses and public application URLs.
output "web_public_ip" {
  description = "Public IP address of the web server"
  value       = aws_instance.web_server.public_ip
}

output "web_private_ip" {
  description = "Private IP address of the web server"
  value       = aws_instance.web_server.private_ip
}

output "worker_private_ip" {
  description = "Private IP address of the worker server"
  value       = aws_instance.worker_server.private_ip
}

output "data_private_ip" {
  description = "Private IP address of the data server"
  value       = aws_instance.data_server.private_ip
}

output "vote_url" {
  description = "URL of the voting application"
  value       = "http://${aws_instance.web_server.public_ip}"
}

output "results_url" {
  description = "URL of the results application"
  value       = "http://${aws_instance.web_server.public_ip}:8080"
}
