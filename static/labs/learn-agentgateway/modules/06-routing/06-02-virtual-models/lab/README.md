# Lab 6.2: Virtual models

**Goal:** apps ask for `fast` or `smart`; you decide which real model that means.

Set `COURSE_MODEL_SMALL` in `.env` (path A: `llama3.2:1b`, pulled in lesson 0.2; paths B
and C: a smaller model from your provider). Start from your lesson 6.1 config.

## Steps

1. Add two **internal** models under `llm.models`, using your path's provider block (see
   [`end/`](end/)). Path A:
   ```yaml
     - name: small
       visibility: internal
       provider: ollama
       params:
         model: "$COURSE_MODEL_SMALL"
     - name: large
       visibility: internal
       provider: ollama
       params:
         model: "$COURSE_MODEL"
   ```

2. Add the virtual models, at the same level as `models`:
   ```yaml
     virtualModels:
     - name: fast
       routing:
         weighted:
           targets:
           - model: small
             weight: 1
     - name: smart
       routing:
         weighted:
           targets:
           - model: large
             weight: 1
   ```

3. Check what clients can see, and what answers:
   ```sh
   curl -s localhost:4000/v1/models | jq -r '.data[].id'      # fast and smart, no small or large
   for m in fast smart; do
     curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
       -d "{\"model\":\"$m\",\"messages\":[{\"role\":\"user\",\"content\":\"hi\"}]}" | jq -r .model
   done
   ```

4. Ask for `small` directly: `model_not_found`. Internal models are only reachable
   through a virtual model.

## Check your work

```sh
modules/06-routing/06-02-virtual-models/lab/verify.sh ~/agw-course/config.yaml
```
