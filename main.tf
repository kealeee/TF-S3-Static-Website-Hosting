########################################
# S3 bucket - the site's storage
########################################
resource "aws_s3_bucket" "static_bucket" {
  bucket        = "${var.name_prefix}.sctp-sandbox.com"
  force_destroy = true # lets terraform destroy delete a non-empty bucket - fine for a sandbox
}
 
########################################
# Public access block - must be OPENED before a
# public bucket policy will be accepted, same as
# the "untick Block all public access" console step.
########################################
resource "aws_s3_bucket_public_access_block" "enable_public_access" {
  bucket = aws_s3_bucket.static_bucket.id
 
  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}
 
########################################
# Bucket policy - built with aws_iam_policy_document
# rather than a raw jsonencode/heredoc.
########################################
data "aws_iam_policy_document" "public_read" {
  statement {
    sid     = "PublicReadGetObject"
    effect  = "Allow"
    actions = ["s3:GetObject"]
 
    principals {
      type        = "AWS"
      identifiers = ["*"]
    }
 
    resources = ["${aws_s3_bucket.static_bucket.arn}/*"]
  }
}
 
resource "aws_s3_bucket_policy" "allow_public_access" {
  bucket = aws_s3_bucket.static_bucket.id
  policy = data.aws_iam_policy_document.public_read.json
 
  # Without this, Terraform may try to attach the policy before the
  # access block is applied, and AWS rejects a public policy while
  # public access is still blocked. Same ordering problem as the
  # console, just invisible there because you do the two steps
  # manually, one after the other.
  depends_on = [aws_s3_bucket_public_access_block.enable_public_access]
}
 
########################################
# Static website hosting config
########################################
resource "aws_s3_bucket_website_configuration" "website" {
  bucket = aws_s3_bucket.static_bucket.id
 
  index_document {
    suffix = "index.html"
  }
}
 
########################################
# Route53 alias record -> S3 website endpoint
########################################
data "aws_route53_zone" "sctp_zone" {
  name = "sctp-sandbox.com"
}
 
resource "aws_route53_record" "www" {
  zone_id = data.aws_route53_zone.sctp_zone.zone_id
  name    = "${var.name_prefix}.${data.aws_route53_zone.sctp_zone.name}"
  type    = "A"
 
  alias {
    name                   = aws_s3_bucket_website_configuration.website.website_domain
    zone_id                = aws_s3_bucket.static_bucket.hosted_zone_id
    evaluate_target_health = true
  }
}