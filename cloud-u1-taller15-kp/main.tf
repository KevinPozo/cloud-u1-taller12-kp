# Configuracion del proveedor de AWS
provider "aws" {
  region = var.region
}

# 1. Security Group para las instancias EC2 (Puerto 22 - SSH)
resource "aws_security_group" "mi-sg-efs-instancias-14" {
  name        = "mi-security-group-terraform-kp-efs-instancias"
  description = "Security group para conexion SSH a las instancias"
  vpc_id      = "vpc-0478126e7e1a4196b"

}

# 2. Security Group para EFS / NFS (Puerto 2049)
resource "aws_security_group" "mi-sg-efs-14" {
  name        = "mi-security-group-terraform-kp-efs"
  description = "Security group para el trafico NFS de EFS"
  vpc_id      = "vpc-0478126e7e1a4196b"

}

#Reglas SG Instancias
#Entrada
#Entrada SSH
resource "aws_vpc_security_group_ingress_rule" "entrada_ssh_instancias" {
  security_group_id = aws_security_group.mi-sg-efs-instancias-14.id
  ip_protocol = "tcp"
  from_port = 22
  to_port = 22
  cidr_ipv4 = "0.0.0.0/0"
}
#Salida
#Salida a EFS 2049
resource "aws_vpc_security_group_egress_rule" "salida_efs" {
  security_group_id = aws_security_group.mi-sg-efs-instancias-14.id
  ip_protocol = "tcp"
  from_port = 2049
  to_port = 2049
  #Destino
  referenced_security_group_id = aws_security_group.mi-sg-efs-14.id
}

#Salida a Internet all traffic
resource "aws_vpc_security_group_egress_rule" "salida_internet" {
  security_group_id = aws_security_group.mi-sg-efs-instancias-14.id
  ip_protocol = "-1"
  #Destino
  cidr_ipv4 = "0.0.0.0/0"
}


#Reglas SG EFS
#Entrada
#Regla entrada EFS 2049
resource "aws_vpc_security_group_ingress_rule" "entrada_efs" {
  security_group_id = aws_security_group.mi-sg-efs-14.id
  ip_protocol = "tcp"
  from_port = 2049
  to_port = 2049
  #Origen
  referenced_security_group_id = aws_security_group.mi-sg-efs-instancias-14.id
}
#Salida
#No se requiere reglas de salida

data "aws_subnets" "vpc_subnets" {
  filter {
    name   = "vpc-id"
    values = ["vpc-0478126e7e1a4196b"]
  }
}

resource "aws_efs_file_system" "mi_efs" {
  creation_token = "mi-efs-taller14-kp"

  tags = {
    Name = "mi-efs-taller14-kp"
  }
}

resource "aws_efs_mount_target" "mi_efs_mount" {
  for_each        = toset(data.aws_subnets.vpc_subnets.ids)
  file_system_id  = aws_efs_file_system.mi_efs.id
  subnet_id       = each.value
  security_groups = [aws_security_group.mi-sg-efs-14.id]
}

resource "aws_instance" "instancias_efs" {
  count                  = var.cantidad_instancias
  ami                    = var.ami_id
  instance_type          = var.tipo_instancia
  key_name               = var.nombre_llave
  vpc_security_group_ids = [aws_security_group.mi-sg-efs-instancias-14.id]

  tags = {
    Name = "instancia-efs-${count.index + 1}"
  }
}