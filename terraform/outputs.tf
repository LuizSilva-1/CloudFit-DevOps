output "ec2_public_ip" {
  value       = aws_instance.web.public_ip
  description = "IP público da EC2"
}

output "ec2_url" {
  value       = "http://${aws_instance.web.public_ip}"
  description = "URL para acessar a API"
}

output "bucket_name" {
  value       = try(aws_s3_bucket.this[0].bucket, null)
  description = "Nome do bucket S3 (se criado)"
}