# Lab 2.5: The local database

**Goal:** a SQLite database for request logs, analytics and, later, costs and budgets.

Start from [`start/config.yaml`](start/config.yaml) (the end of lab 2.4).

## Steps

1. Before you change anything, ask for logs:
   ```sh
   agctl standalone logs
   ```
   ```
   Error: server returned 500 Internal Server Error: request log database is not configured
   ```

2. Add the database to the top of `config.yaml`, under the schema line:
   ```yaml
   config:
     database:
       url: sqlite://./data/agw.db
   ```
   `./data` is relative to the folder you start the gateway from.

3. Create the folder, then restart the gateway. The `config:` section is only read at startup.
   ```sh
   mkdir -p data
   agentgateway -f config.yaml
   ```
   Look for `request log database schema is ready` in the log.

4. Look inside:
   ```sh
   sqlite3 data/agw.db '.tables'
   ```
   ```
   _agentgateway_request_log_migrations  request_log_payloads
   budget_usage                          request_logs
   ```
   ```sh
   sqlite3 data/agw.db 'pragma table_info(request_logs)' | cut -d'|' -f2
   ```
   Among the columns: `gen_ai_provider_name`, `gen_ai_request_model`, `gen_ai_response_model`,
   `input_tokens`, `output_tokens`, `cost`, `agentgateway_user` and `time_to_first_token_ms`.

5. Ask for logs again:
   ```sh
   agctl standalone logs
   ```
   ```
   TIME  STATUS  DURATION  PROVIDER  MODEL  TOKENS(IN/OUT)  COST  ID
   ```
   It's empty but working. Rows appear once LLM traffic flows in Part II.

> `*.db` is in `.gitignore`. The database can hold prompts and the session key, so never
> commit it.

The finished file is in [`end/config.yaml`](end/config.yaml).

## Check your work

```sh
modules/02-install-and-first-run/02-05-local-database/lab/verify.sh ~/agw-course/config.yaml
```
