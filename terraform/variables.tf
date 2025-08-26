variable "project_name" {
  description = "Prefixo para nomeação de recursos"
  type        = string
  default     = "cloudfit"
}

variable "region" {
  description = "Região AWS"
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "Tipo da instância EC2"
  type        = string
  default     = "t3.micro"
}

variable "create_bucket" {
  description = "Se true, cria um bucket S3 opcional"
  type        = bool
  default     = false
}