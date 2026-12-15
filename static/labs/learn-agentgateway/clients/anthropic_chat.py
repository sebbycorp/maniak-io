"""Lesson 4.2: the Anthropic Python SDK, pointed at the same gateway and the same model.

    pip install anthropic
    python3 clients/anthropic_chat.py

The gateway translates the Anthropic Messages format for whatever model is behind
course-chat, so this works on all three paths.
"""
import os

import anthropic

client = anthropic.Anthropic(
    base_url=os.environ.get("GATEWAY_URL", "http://localhost:4000"),
    api_key="not-a-provider-key",  # the SDK needs a value; the gateway holds the real key
)
message = client.messages.create(
    model=os.environ.get("GATEWAY_MODEL", "course-chat"),
    max_tokens=200,
    messages=[{"role": "user", "content": "In one sentence, what does an AI gateway do?"}],
)
print(message.content[0].text)
print(f"[model: {message.model}, {message.usage.input_tokens + message.usage.output_tokens} tokens]")
