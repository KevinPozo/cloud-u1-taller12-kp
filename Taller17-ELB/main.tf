provider "aws" {
  region = var.region
}

resource "aws_security_group" "mi-sg-ec2" {
  name        = "mi-security-group-terraform-ec2"
  description = "security group para mi instancia terraform"
  vpc_id      = var.vpc_id
}

resource "aws_security_group" "mi-sg-elb" {
  name        = "mi-security-group-terraform-elb"
  description = "security group para mi load balancer de terraform"
  vpc_id      = var.vpc_id
}

# --- Reglas de ENTRADA - SG ELB ---
resource "aws_vpc_security_group_ingress_rule" "entrada_http_elb" {
  security_group_id = aws_security_group.mi-sg-elb.id
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

# --- Reglas de SALIDA - SG ELB ---
resource "aws_vpc_security_group_egress_rule" "salida_elb_a_ec2" {
  security_group_id            = aws_security_group.mi-sg-elb.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.mi-sg-ec2.id
}

# --- Reglas de ENTRADA - SG EC2 ---
resource "aws_vpc_security_group_ingress_rule" "entrada_http_desde_elb" {
  security_group_id            = aws_security_group.mi-sg-ec2.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.mi-sg-elb.id
}

resource "aws_vpc_security_group_ingress_rule" "entrada_ssh_ec2" {
  security_group_id = aws_security_group.mi-sg-ec2.id
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = "0.0.0.0/0"
}

# --- Reglas de SALIDA - SG EC2 ---
resource "aws_vpc_security_group_egress_rule" "salida_internet_ec2" {
  security_group_id = aws_security_group.mi-sg-ec2.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}
//Crear el ALB
  resource "aws_lb" "mi-alb" {
    tags = {
      Name = "mi-alb-terraform"
    }
    name               = "mi-alb-terraform"
    //false es un balanceador publico, true es un balanceador interno
    internal           = false
    load_balancer_type = "application"
    ip_address_type    = "ipv4"
    security_groups    = [aws_security_group.mi-sg-elb.id]
    subnets            = ["subnet-067cc818a55b87b47","subnet-087f486189810f184","subnet-08923e9f24d3f6747","subnet-0d4b459e1b32d4111","subnet-04d08b3be3a849c04","subnet-0d6e03ef15c41f8aa"]
  }
//Crear el target group
  resource "aws_lb_target_group" "mi-target-group" {
    name     = "mi-target-group-terraform"
    port     = 80 //protocolo con el que se comunica las instancias EC2
    protocol = "HTTP"
    protocol_version = "HTTP1"
    target_type = "instance"
    //VPC donde se encuentran las instnacias EC2
    vpc_id   = var.vpc_id
    load_balancing_algorithm_type = "round_robin"
    //Health check
    health_check {
      //habilitar health check
      enabled             = true
      //protocolo de health check
      protocol            = "HTTP"
      port = 80
      healthy_threshold   = 2 //numero de respuestas exitosas para considera la instancia saludable
      unhealthy_threshold = 2 //numero de respuestas fallidas para considera la instancia no saludable
      timeout             = 5
      interval            = 30
      path                = "/"
      matcher = "200"
    }
    tags = {
      Name = "mi-target-group-terraform"
    }
  }
  //Asociar las instancias al target group
  resource "aws_lb_target_group_attachment" "mi-target-group-attachment" {
    count            = 3
    //identificador ARN del target group
    target_group_arn = aws_lb_target_group.mi-target-group.arn
    //identificador de la instancia EC2 que se asociara al target group
    target_id        = aws_instance.instancias_elb[count.index].id
    //puerto donde estan escuchando las instancias EC2, debe ser el mismo que el del target group
    port             = 80
  }
  //Creacion del listener del ALB
  //Donde va a estar escuchando el balanceador
  resource "aws_lb_listener" "mi-listener" {
    load_balancer_arn = aws_lb.mi-alb.arn
    //Puerto donde esta escuchando el listener
    port              = 80
    protocol          = "HTTP"
    default_action {
      type             = "forward"
      target_group_arn = aws_lb_target_group.mi-target-group.arn
    }
  }

resource "aws_instance" "instancias_elb" {
  count                  = var.cantidad_instancias
  ami                    = var.ami_id
  instance_type          = var.tipo_instancia
  key_name               = var.nombre_llave
  vpc_security_group_ids = [aws_security_group.mi-sg-ec2.id]
  user_data              = <<-EOT
    #!/bin/bash
    dnf update -y
    dnf install -y httpd
    systemctl enable --now httpd

    # Declarar las variables
    IP=$(hostname -I)
    USUARIO=$(whoami)
    HOSTNAME=$(hostname)
    FECHA=$(date)

    # Pagina HTML (quitamos las comillas simples de EOF)
    cat > /var/www/html/index.html <<EOF
    <!DOCTYPE html>
    <html lang="es">
    <head>
    <meta charset="UTF-8">
    <title>Mi primera instancia EC2</title>
    </head>
    <body>
    <h1>Bienvenidos a AWS</h1>
    <h1>IP: $IP</h1>
    <h1>Usuario: $USUARIO</h1>
    <h1>Hostname: $HOSTNAME</h1>
    <h1>Fecha: $FECHA</h1>
    </body>
    </html>
    EOF
  EOT

  tags = {
    Name = "instancia-elb-${count.index + 1}"
  }
}
