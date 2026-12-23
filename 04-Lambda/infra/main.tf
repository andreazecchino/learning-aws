# IAM Role for Lambda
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

# IAM policy for Lambda
resource "aws_iam_policy" "iam_policy_for_lambda" {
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
resource "aws_iam_role_policy_attachment" "attach_iam_policy_for_lambda_to_lambda_role" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = aws_iam_policy.iam_policy_for_lambda.arn
}

# Zip the code
data "archive_file" "zip_the_code" {
  type        = "zip"
  source_dir  = "${path.module}/../lambdas/hello"
  output_path = "${path.module}/build/hello.zip"
  excludes    = ["__pycache__", "tests", "*.md"]
}

# CloudWatch log group
resource "aws_cloudwatch_log_group" "lambda_logs" {
  name              = "/aws/lambda/hello"
  retention_in_days = 3
}

# Lambda Function
resource "aws_lambda_function" "lambda_hello_function" {
  filename      = "${path.module}/build/hello.zip"
  function_name = "hello"
  role          = aws_iam_role.lambda_role.arn
  handler       = "hello.handler"
  runtime       = "python3.14"
  depends_on = [
    aws_iam_role_policy_attachment.attach_iam_policy_for_lambda_to_lambda_role,
    aws_cloudwatch_log_group.lambda_logs
  ]
}
