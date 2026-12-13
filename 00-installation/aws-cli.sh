#!/usr/bin/env bash
exec docker run --rm -i $([ -t 0 ] && echo -t) \
  -v "$PWD:/aws" \
  -w /aws \
  --network floci-network \
  -e AWS_ENDPOINT_URL=$AWS_ENDPOINT_URL \
  -e AWS_DEFAULT_REGION=$AWS_DEFAULT_REGION \
  -e AWS_ACCESS_KEY_ID=$AWS_ACCESS_KEY_ID \
  -e AWS_SECRET_ACCESS_KEY=$AWS_SECRET_ACCESS_KEY \
  -e AWS_SESSION_TOKEN_TOKEN=${AWS_SESSION_TOKEN_TOKEN:-''} \
  -q \
  amazon/aws-cli:$AWS_DOCKER_CLI_VERSION "$@"
