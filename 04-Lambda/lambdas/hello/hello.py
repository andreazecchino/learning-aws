import json
from typing import Any


def handler(event: dict[str, Any] | None, context: Any) -> dict[str, Any]:
    """
    Handles an AWS Lambda invocation, returning a personalized greeting.

    Args:
        event: The input event data from the AWS Lambda trigger.
        context: The Lambda context object.

    Returns:
        A dictionary representing the HTTP response, including status code and body.
    """
    params = (event or {}).get("queryStringParameters", {})
    name = params.get("name", "world")
    print(f"Hello {name} from CloudWatch")
    return {
        "statusCode": 200,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps({"message": f"Hello {name}"}),
    }
