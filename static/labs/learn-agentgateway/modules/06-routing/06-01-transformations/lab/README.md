# Lab 6.1: Transformations

**Goal:** the gateway caps `max_tokens`, whatever the client asks for.

Start from your lesson 5.5 config (or `start/config.<your path>.yaml`), with the policy
webhook from lesson 5.3 running.

## Steps

1. Add a transformation to the `course-chat` model:
   ```yaml
       transformation:
         max_tokens: "min(llmRequest.max_tokens, 500)"
   ```

2. Ask for far more tokens than the cap:
   ```sh
   curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
     -d '{"model":"course-chat","max_tokens":10000,"messages":[{"role":"user","content":"Write a long story"}]}' \
     | jq '.usage.completion_tokens'
   ```
   The answer uses at most 500 completion tokens.

3. Send a request without `max_tokens`. It still works. The expression can't be evaluated
   without the field, so the gateway leaves the field out. **Any transformation that fails
   removes its field without an error**, so test new expressions in **Tools → CEL
   Playground** first.

## Check your work

```sh
modules/06-routing/06-01-transformations/lab/verify.sh ~/agw-course/config.yaml
```
The check starts the Module 5 webhook itself, so stop yours first.
