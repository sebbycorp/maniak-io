# Lab 6.5: Conditional routing

**Goal:** free-tier requests go to `small`, everything else to `large`.

## Steps

1. Add a virtual model:
   ```yaml
     - name: tiered
       routing:
         conditional:
           targets:
           - model: small
             when: request.headers["x-tier"] == "free"
           - model: large
   ```
   Targets are checked in order, and the first `when` that's true wins. The last target
   has no `when`, so it catches everything else.

2. Try both:
   ```sh
   curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' -H 'x-tier: free' \
     -d '{"model":"tiered","messages":[{"role":"user","content":"hi"}]}' | jq -r .model
   curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
     -d '{"model":"tiered","messages":[{"role":"user","content":"hi"}]}' | jq -r .model
   ```

> Clients can send any header they like. For real tiers, use something they can't fake,
> like a claim in a verified token or the user behind a virtual key (Modules 8 and 10).

## Check your work

```sh
modules/06-routing/06-05-conditional/lab/verify.sh ~/agw-course/config.yaml
```
