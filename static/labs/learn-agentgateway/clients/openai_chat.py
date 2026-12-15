"""Lesson 4.2: the OpenAI Python SDK, pointed at agentgateway.

    pip install openai
    python3 clients/openai_chat.py              # one answer
    python3 clients/openai_chat.py --stream     # streamed, token by token

The only change from a normal OpenAI app is base_url. The app holds no provider key:
the gateway has it.
"""
import os
import sys

from openai import OpenAI

client = OpenAI(
    base_url=os.environ.get("GATEWAY_URL", "http://localhost:4000") + "/v1",
    api_key="not-a-provider-key",  # the SDK needs a value; the gateway holds the real key
)
model = os.environ.get("GATEWAY_MODEL", "course-chat")
question = "In one sentence, what does an AI gateway do?"

if "--stream" in sys.argv:
    stream = client.chat.completions.create(
        model=model,
        messages=[{"role": "user", "content": question}],
        stream=True,
        stream_options={"include_usage": True},
    )
    for chunk in stream:
        if chunk.choices and chunk.choices[0].delta.content:
            print(chunk.choices[0].delta.content, end="", flush=True)
        if chunk.usage:
            print(f"\n[{chunk.usage.total_tokens} tokens]")
else:
    response = client.chat.completions.create(
        model=model,
        messages=[{"role": "user", "content": question}],
    )
    print(response.choices[0].message.content)
    print(f"[model: {response.model}, {response.usage.total_tokens} tokens]")
