output "ealb_dns_name" {
  value = aws_lb.external.dns_name
}

output "ialb_dns_name" {
  value = aws_lb.internal.dns_name
}

output "fe_target_group_arn" {
  value = aws_lb_target_group.fe.arn
}

output "be_target_group_arn" {
  value = aws_lb_target_group.be.arn
}

output "external_listener_arn" {
  value = aws_lb_listener.external_http.arn
}

output "internal_listener_arn" {
  value = aws_lb_listener.internal_http.arn
}
