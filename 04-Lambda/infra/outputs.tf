output "invoke_url" {
  description = "Endpoint to invoke the Lambda function"
  value       = "${aws_apigatewayv2_stage.http_stage.invoke_url}/hello"
}
