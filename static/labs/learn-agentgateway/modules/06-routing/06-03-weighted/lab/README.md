# Lab 6.3: Weighted routing

**Goal:** send 90% of traffic to `large` and 10% to `small`, and compare them in the logs.

## Steps

1. Add a virtual model:
   ```yaml
     - name: ab
       routing:
         weighted:
           targets:
           - model: large
             weight: 90
           - model: small
             weight: 10
   ```

2. Send 40 requests and count which model answered:
   ```sh
   for i in $(seq 40); do
     curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
       -d '{"model":"ab","messages":[{"role":"user","content":"hi"}]}' | jq -r .model
   done | sort | uniq -c
   ```
   Each request is picked at random, so expect roughly 36 and 4, not exactly.

3. Compare the two sides from the request log:
   ```sh
   sqlite3 data/agw.db "select gen_ai_response_model, count(*), round(avg(duration_ms)) from request_logs where json_extract(attributes_json, '$.\"agw.ai.original_model\"') = 'ab' group by 1"
   ```

## Check your work

```sh
modules/06-routing/06-03-weighted/lab/verify.sh ~/agw-course/config.yaml
```
