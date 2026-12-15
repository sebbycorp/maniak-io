# Learn agentgateway labs

Lab files, configs, and helper scripts for the [learn agentgateway course](https://maniak.io/articles/2026-12-15-learn-agentgateway-the-full-course/).

agentgateway v1.8.1. One `config.yaml`, three model paths (Ollama, OpenAI, Anthropic). Modules 0 through 6 are standalone. Module 14 is Kubernetes.

These files are the course labs from `sebbycorp/learn-agentgateway` on `main`. Slides, spoken scripts, and recording notes are not here. No API keys are in this tree. [env.example](env.example) has empty values. Copy it to `.env` and fill in your path:

```sh
cp env.example .env
echo "SESSION_KEY=$(openssl rand -hex 32)" >> .env
```

Config files refer to keys by name, such as `apiKey: "$OPENAI_API_KEY"`. If `SESSION_KEY` is empty, agentgateway generates one and writes it into `config.yaml`.

The videos also link [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway). This directory is the copy published on maniak.io.

## Layout

```text
modules/<module>/<lesson>/lab/
  README.md     steps for that lesson
  start/        config at the start, when the lesson has one
  end/          config you should end with
  verify.sh     prints PASS or FAIL
modules/14-kubernetes/manifests/   kind, Helm values, Gateway, routes
tools/            setup.sh, doctor.sh, and the scripts the checks use
clients/          small OpenAI and Anthropic chat examples
versions.env      pinned versions
env.example       blank .env
```

A check script finds `tools/lib.sh` from the git root of this folder. Keep the layout, and run the checks from a git checkout of this tree (or any git repo that has this directory at its root). From the install lessons on, `verify.sh` starts its own gateway, so stop yours first. Lesson 0.2 only checks that the model answers.

```sh
tools/setup.sh --user          # binary into ~/.local/bin, then .env and doctor
tools/doctor.sh
modules/02-install-and-first-run/02-03-first-config/lab/verify.sh
```

`tools/setup.sh` without `--user` installs the binary to `/usr/local/bin` and may ask for sudo.

Lesson notes on the site: [Learn agentgateway: the full course](https://maniak.io/articles/2026-12-15-learn-agentgateway-the-full-course/).
