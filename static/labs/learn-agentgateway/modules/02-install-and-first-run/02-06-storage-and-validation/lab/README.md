# Lab 2.6: Storage modes, validation and config_dump

**Goal:** know where UI and agctl changes are saved, catch config mistakes before you
start the gateway, and see the config the gateway built.

Start from [`start/config.yaml`](start/config.yaml) (the end of lab 2.5). Make a backup:
`cp config.yaml config.backup.yaml`.

## Steps

### File mode (the default)

1. Start the gateway, then add a model with agctl:
   ```sh
   agctl standalone apply -f ~/learn-agentgateway/modules/02-install-and-first-run/02-06-storage-and-validation/lab/model.yaml
   ```
   ```
   llm.model/llama3.2:3b applied
   ```
2. Open `config.yaml`. A new `llm:` block was written at the bottom.
3. Restore it: `cp config.backup.yaml config.yaml`.

### Hybrid mode

4. Add a storage mode to the `config:` section (see [`hybrid.yaml`](hybrid.yaml)) and restart:
   ```yaml
   config:
     storage:
       mode: hybrid
     database:
       url: sqlite://./data/agw.db
   ```
5. Apply the same model again, then:
   ```sh
   agctl standalone get all
   ```
   ```
   NAME         PROVIDER  MODEL       ID
   llama3.2:3b  ollama    <incoming>  llama3.2:3b
   ```
   `config.yaml` is unchanged. The model is stored in the database.
6. Remove the `storage:` block and restart. The course uses file mode.

### Validation

7. Check a config without starting the gateway:
   ```sh
   agentgateway -f config.yaml --validate-only
   ```
   ```
   Configuration is valid!
   ```
8. Try the broken one:
   ```sh
   agentgateway -f ~/learn-agentgateway/modules/02-install-and-first-run/02-06-storage-and-validation/lab/broken.yaml --validate-only
   ```
   ```
   Error: gateways.default.port: invalid type: string "four thousand", expected u16 at line 7 column 11
   ```

### config_dump

9. Open http://localhost:15000/config_dump. It shows the config the gateway built,
   with defaults filled in, starting with `"key": "bind/4000"`.

> `SESSION_KEY` must be 64 hex characters (`openssl rand -hex 32`). Anything else stops
> the gateway with `invalid session persistence key SESSION_KEY`.

## Check your work

```sh
modules/02-install-and-first-run/02-06-storage-and-validation/lab/verify.sh ~/agw-course/config.yaml
```
