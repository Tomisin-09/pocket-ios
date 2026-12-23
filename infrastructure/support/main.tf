# Red Moon's support form (ADR 0350): one route that emails a message to the support inbox.
#
#   app -> API Gateway (rate limit) -> Lambda (handler.py) -> SES -> the support inbox
#
# It shares an AWS account with Docket (ADR 0187 D18) and nothing else: its own state, role, DNS zone
# and logs.

locals {
  name   = "red-moon-support"
  sender = "support-form@${var.domain}"
}

# ── DNS ───────────────────────────────────────────────────────────────────────
# IONOS hosts redmoonpracticestudio.co.uk and hands `api.` to this zone with four NS records.
# A replacement zone would get new name servers, and those records would point at nothing.

resource "aws_route53_zone" "api" {
  name    = var.domain
  comment = "Red Moon's server. IONOS delegates to this zone: see infrastructure/support/README.md."

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_acm_certificate" "api" {
  domain_name       = var.domain
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_route53_record" "certificate" {
  for_each = {
    for option in aws_acm_certificate.api.domain_validation_options : option.domain_name => option
  }

  zone_id = aws_route53_zone.api.zone_id
  name    = each.value.resource_record_name
  type    = each.value.resource_record_type
  records = [each.value.resource_record_value]
  ttl     = 300
}

resource "aws_acm_certificate_validation" "api" {
  certificate_arn         = aws_acm_certificate.api.arn
  validation_record_fqdns = [for record in aws_route53_record.certificate : record.fqdn]
}

# ── The route ─────────────────────────────────────────────────────────────────
# No access log: it would hold IP addresses.

resource "aws_apigatewayv2_api" "support" {
  name                         = local.name
  protocol_type                = "HTTP"
  disable_execute_api_endpoint = true # only the address the app ships with answers
}

resource "aws_apigatewayv2_integration" "support" {
  api_id                 = aws_apigatewayv2_api.support.id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.support.invoke_arn
  payload_format_version = "2.0"
}

resource "aws_apigatewayv2_route" "support" {
  api_id    = aws_apigatewayv2_api.support.id
  route_key = "POST /v1/support"
  target    = "integrations/${aws_apigatewayv2_integration.support.id}"
}

# The limit is for everyone together, because nothing here knows one sender from another. It caps junk
# and cost. The other cap is SES's sandbox, at 200 emails a day.
resource "aws_apigatewayv2_stage" "live" {
  api_id      = aws_apigatewayv2_api.support.id
  name        = "$default"
  auto_deploy = true

  default_route_settings {
    throttling_rate_limit  = 1
    throttling_burst_limit = 10
  }
}

resource "aws_apigatewayv2_domain_name" "api" {
  domain_name = var.domain

  domain_name_configuration {
    certificate_arn = aws_acm_certificate_validation.api.certificate_arn
    endpoint_type   = "REGIONAL"
    security_policy = "TLS_1_2"
  }
}

resource "aws_apigatewayv2_api_mapping" "api" {
  api_id      = aws_apigatewayv2_api.support.id
  domain_name = aws_apigatewayv2_domain_name.api.id
  stage       = aws_apigatewayv2_stage.live.id
}

resource "aws_route53_record" "api" {
  zone_id = aws_route53_zone.api.zone_id
  name    = var.domain
  type    = "A"

  alias {
    name                   = aws_apigatewayv2_domain_name.api.domain_name_configuration[0].target_domain_name
    zone_id                = aws_apigatewayv2_domain_name.api.domain_name_configuration[0].hosted_zone_id
    evaluate_target_health = false
  }
}

# ── The function ──────────────────────────────────────────────────────────────

data "archive_file" "function" {
  type        = "zip"
  source_file = "${path.module}/handler.py"
  output_path = "${path.module}/.build/handler.zip"
}

resource "aws_lambda_function" "support" {
  function_name    = local.name
  description      = "Emails a support message from the app to the support inbox, and stores nothing."
  role             = aws_iam_role.function.arn
  runtime          = "python3.14"
  architectures    = ["arm64"]
  handler          = "handler.handler"
  filename         = data.archive_file.function.output_path
  source_code_hash = data.archive_file.function.output_base64sha256
  memory_size      = 256
  timeout          = 25 # under the app's own 30 seconds

  environment {
    variables = {
      SUPPORT_INBOX = var.support_inbox
      SENDER        = "Red Moon support form <${local.sender}>"
    }
  }

  depends_on = [aws_cloudwatch_log_group.function, aws_iam_role_policy.function]
}

resource "aws_lambda_permission" "gateway" {
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.support.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.support.execution_arn}/*/POST/v1/support"
}

resource "aws_cloudwatch_log_group" "function" {
  name              = "/aws/lambda/${local.name}"
  retention_in_days = 14
}

data "aws_iam_policy_document" "assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "function" {
  name               = local.name
  assume_role_policy = data.aws_iam_policy_document.assume.json
}

data "aws_iam_policy_document" "function" {
  # One sender, one recipient. A bug, or someone who gets into the function, can't email anyone else.
  statement {
    sid       = "EmailTheSupportInboxOnly"
    actions   = ["ses:SendEmail"]
    resources = [aws_sesv2_email_identity.sender.arn, aws_sesv2_email_identity.inbox.arn]

    condition {
      test     = "StringEquals"
      variable = "ses:FromAddress"
      values   = [local.sender]
    }

    condition {
      test     = "ForAllValues:StringEquals"
      variable = "ses:Recipients"
      values   = [var.support_inbox]
    }

    # `ForAllValues` also passes when there are no recipients to compare, so require some.
    condition {
      test     = "Null"
      variable = "ses:Recipients"
      values   = ["false"]
    }
  }

  statement {
    sid       = "WriteItsOwnLog"
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
    resources = ["${aws_cloudwatch_log_group.function.arn}:*"]
  }
}

resource "aws_iam_role_policy" "function" {
  name   = local.name
  role   = aws_iam_role.function.id
  policy = data.aws_iam_policy_document.function.json
}

# ── Email ─────────────────────────────────────────────────────────────────────
# The account stays in SES's sandbox on purpose: it can only email addresses that have confirmed, and
# at most 200 a day. Don't ask Amazon to lift it (ADR 0350).

resource "aws_sesv2_email_identity" "sender" {
  email_identity = var.domain
}

resource "aws_route53_record" "dkim" {
  count = 3

  zone_id = aws_route53_zone.api.zone_id
  name    = "${aws_sesv2_email_identity.sender.dkim_signing_attributes[0].tokens[count.index]}._domainkey.${var.domain}"
  type    = "CNAME"
  records = ["${aws_sesv2_email_identity.sender.dkim_signing_attributes[0].tokens[count.index]}.dkim.amazonses.com"]
  ttl     = 300
}

# Creating this emails the inbox a link, which has to be clicked within 24 hours.
resource "aws_sesv2_email_identity" "inbox" {
  email_identity = var.support_inbox
}

# ── The alarm ─────────────────────────────────────────────────────────────────
# Any 5xx is a player whose message didn't get through, so one is enough.

resource "aws_sns_topic" "alarm" {
  name = "${local.name}-alarm"
}

# Creating this emails the address a link to confirm.
resource "aws_sns_topic_subscription" "alarm" {
  topic_arn = aws_sns_topic.alarm.arn
  protocol  = "email"
  endpoint  = var.alarm_address
}

resource "aws_cloudwatch_metric_alarm" "failing" {
  alarm_name          = "${local.name}-failing"
  alarm_description   = "A support message from Red Moon didn't send. See infrastructure/support/README.md in pocket-ios."
  namespace           = "AWS/ApiGateway"
  metric_name         = "5xx"
  statistic           = "Sum"
  period              = 300
  evaluation_periods  = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.alarm.arn]
  ok_actions          = [aws_sns_topic.alarm.arn]

  dimensions = {
    ApiId = aws_apigatewayv2_api.support.id
  }
}
