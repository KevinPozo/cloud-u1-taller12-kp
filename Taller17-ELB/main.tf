provider "aws" {
  region = "us-east-1"
}
//Crear SG para EC2
resource "aws_security_group" "mi-sg-ec2" {
  name = "mi-security-group-terraform-ec2"
  description = "security group para mi instancia terraform"
  vpc_id = "vpc-0b9910fe1593bf389"
}
//Crear SG para ELB
resource "aws_security_group" "mi-sg-elb" {
  name = "mi-security-group-terraform-elb"
  description = "security group para mi load balancer de terraform"
  vpc_id = "vpc-0b9910fe1593bf389"
}