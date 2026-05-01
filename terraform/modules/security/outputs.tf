output "ealb_sg_id" {
  value = aws_security_group.ealb.id
}

output "fe_sg_id" {
  value = aws_security_group.fe.id
}

output "ialb_sg_id" {
  value = aws_security_group.ialb.id
}

output "be_sg_id" {
  value = aws_security_group.be.id
}

output "rds_sg_id" {
  value = aws_security_group.rds.id
}

output "vpce_sg_id" {
  value = aws_security_group.vpce.id
}

output "bastion_sg_id" {
  value = aws_security_group.bastion.id
}

output "migration_sg_id" {
  value = aws_security_group.migration.id
}
