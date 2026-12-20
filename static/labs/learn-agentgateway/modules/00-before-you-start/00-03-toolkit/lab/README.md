# Lab 0.3: Course toolkit

**Goal:** every tool installed and `.env` filled in.

## Steps

1. Download the course labs and make the folder its own git root:
   ```sh
   curl -L https://github.com/sebbycorp/maniak-io/archive/refs/heads/main.tar.gz | tar -xz
   mv maniak-io-main/static/labs/learn-agentgateway learn-agentgateway
   rm -rf maniak-io-main
   cd learn-agentgateway
   git init
   ```
2. Create your settings file and add a session key:
   ```sh
   cp .env.example .env
   echo "SESSION_KEY=$(openssl rand -hex 32)" >> .env
   ```
   Then set `COURSE_PROVIDER` in `.env` to the path you chose in 0.2.
3. Check that git ignores it:
   ```sh
   git status          # .env is not listed
   ```
4. Open the repo in VS Code. `.vscode/settings.json` turns on agentgateway schema
   validation for `config.yaml` files. Install the YAML extension (Red Hat) if VS Code suggests it.

## Check your work

```sh
tools/doctor.sh
```
