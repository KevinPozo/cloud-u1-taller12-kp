output "instancias_ids" {
  value = aws_instance.instancias_elb[*].id
}

output "instancias_public_ip" {
  value = aws_instance.instancias_elb[*].public_ip
}
