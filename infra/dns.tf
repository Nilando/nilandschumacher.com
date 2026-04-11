data "aws_route53_zone" "blog_hosted_zone" {
  name         = "nilandschumacher.com"
  private_zone = false
}

resource "aws_route53_record" "cloudfront_alias" {
  zone_id = data.aws_route53_zone.blog_hosted_zone.id
  name    =  "blog.nilandschumacher.com"
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.blog-distribution.domain_name
    zone_id                = aws_cloudfront_distribution.blog-distribution.hosted_zone_id
    evaluate_target_health = false
  }
}
