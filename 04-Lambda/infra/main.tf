# Create IAM role for Lambda
resource "aws_iam_role" "lambda_role" {
  name = "aws_lambda_role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "lambda.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

# Create IAM policy for Lambda
resource "aws_iam_policy" "lambda_policy" {
  name        = "aws_iam_policy_for_aws_lambda_role"
  description = "AWS IAM Policy for managing AWS Lambda role"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "logs:CreateLogGroup",
        "logs:CreateLogStream",
        "logs:PutLogEvents"
      ]
      Resource = "arn:aws:logs:*:*:*",
    }]
  })
}

# Role - Policy Attachment
resource "aws_iam_role_policy_attachment" "lambda_attach_policy_to_role" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = aws_iam_policy.lambda_policy.arn
}

# Zip the function code
data "archive_file" "lambda_code" {
  type        = "zip"
  source_dir  = "${path.module}/../lambdas/hello"
  output_path = "${path.module}/build/hello.zip"
  excludes    = ["__pycache__", "tests", "*.md"]
}

# Create CloudWatch log group
resource "aws_cloudwatch_log_group" "lambda_logs" {
  name              = "/aws/lambda/hello"
  retention_in_days = 3
}

# Create Lambda Function
resource "aws_lambda_function" "lambda_function" {
  filename      = "${path.module}/build/hello.zip"
  function_name = "hello"
  role          = aws_iam_role.lambda_role.arn
  handler       = "hello.handler"
  runtime       = "python3.14"
  depends_on = [
    aws_iam_role_policy_attachment.lambda_attach_policy_to_role,
    aws_cloudwatch_log_group.lambda_logs
  ]
}

# Create HTTP API Gateway
resource "aws_apigatewayv2_api" "http" {
  name          = "lambda_http_apigw"
  protocol_type = "HTTP"
}

# Set Lambda integration with HTTP API Gateway
resource "aws_apigatewayv2_integration" "http_integration" {
  api_id                 = aws_apigatewayv2_api.http.id
  integration_type       = "AWS_PROXY"
  integration_method     = "POST"
  integration_uri        = aws_lambda_function.lambda_function.invoke_arn
  payload_format_version = "2.0"
}

# Define the Route for Lambda function
resource "aws_apigatewayv2_route" "http_route" {
  api_id    = aws_apigatewayv2_api.http.id
  route_key = "GET /hello"
  target    = "integrations/${aws_apigatewayv2_integration.http_integration.id}"
}

# Deploy Stage for HTTP API Gateway
resource "aws_apigatewayv2_stage" "http_stage" {
  api_id      = aws_apigatewayv2_api.http.id
  name        = "dev"
  auto_deploy = true
}

# With Lambda permission, API Gateway can invoke Lambda function
resource "aws_lambda_permission" "lambda_permission" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.lambda_function.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.http.execution_arn}/*/*"
}
