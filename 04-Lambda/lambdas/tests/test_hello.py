import json
import sys
from pathlib import Path

# Add the project root directory to the path
sys.path.insert(0, str(Path(__file__).parent.parent))

from hello import handler


def test_default_greeting():
    response = handler({}, None)
    assert response["statusCode"] == 200
    assert json.loads(response["body"]) == {"message": "Hello world"}


def test_greeting_with_name():
    event = {"queryStringParameters": {"name": "Floci"}}
    response = handler(event, None)
    assert response["statusCode"] == 200
    assert json.loads(response["body"]) == {"message": "Hello Floci"}


def test_handler_with_none_event():
    response = handler(None, None)
    assert response["statusCode"] == 200
    assert json.loads(response["body"]) == {"message": "Hello world"}
