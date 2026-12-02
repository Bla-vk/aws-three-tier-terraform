# Self-signed certificate for the HTTPS listener (lab use).
# Browsers will warn that it is not trusted, so test with: curl -k
# The private key is stored in the Terraform state, which is private and encrypted in S3.

resource "tls_private_key" "alb" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_self_signed_cert" "alb" {
  private_key_pem       = tls_private_key.alb.private_key_pem
  validity_period_hours = 720
  allowed_uses          = ["key_encipherment", "digital_signature", "server_auth"]

  subject {
    common_name  = "three-tier.lab.local"
    organization = "Three Tier Lab"
  }
}

resource "aws_acm_certificate" "alb" {
  private_key      = tls_private_key.alb.private_key_pem
  certificate_body = tls_self_signed_cert.alb.cert_pem
}