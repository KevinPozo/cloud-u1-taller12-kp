output "efs_id" {
  value = aws_efs_file_system.mi_efs.id
}

output "efs_dns_name" {
  value = aws_efs_file_system.mi_efs.dns_name
}

output "instancias_public_ip" {
  value = aws_instance.instancias_efs[*].public_ip
}
