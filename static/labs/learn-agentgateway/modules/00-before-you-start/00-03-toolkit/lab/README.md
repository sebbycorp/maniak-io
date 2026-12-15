# Lab 0.3: Course toolkit

**Goal:** every tool installed and `.env` filled in.

## Steps

1. Clone the course:
   ```sh
   git clone https://github.com/agentgateway-course/learn-agentgateway
   cd learn-agentgateway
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
