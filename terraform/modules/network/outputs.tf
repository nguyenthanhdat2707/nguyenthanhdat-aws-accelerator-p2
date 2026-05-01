output "vpc_id" {
  value = aws_vpc.this.id
}

output "public_subnet_ids" {
  value = [for key in local.subnet_keys : aws_subnet.public[key].id]
}

output "private_app_subnet_ids" {
  value = [for key in local.subnet_keys : aws_subnet.private_app[key].id]
}

output "private_db_subnet_ids" {
  value = [for key in local.subnet_keys : aws_subnet.private_db[key].id]
}

output "private_app_subnet_id_a" {
  value = aws_subnet.private_app["a"].id
}

output "private_app_route_table_ids" {
  value = [for key in local.subnet_keys : aws_route_table.private_app[key].id]
}

output "public_route_table_id" {
  value = aws_route_table.public.id
}

output "private_db_route_table_ids" {
  value = [for key in local.subnet_keys : aws_route_table.private_db[key].id]
}
