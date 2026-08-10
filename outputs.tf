output "bucket_name" {
  value = aws_s3_bucket.static_bucket.id
}
 
output "s3_website_endpoint" {
  description = "Raw S3 endpoint - useful to test before DNS propagates"
  value       = aws_s3_bucket_website_configuration.website.website_endpoint
}
 
output "site_url" {
  description = "The custom domain that should serve the site once DNS resolves"
  value       = "http://${aws_route53_record.www.name}"
}