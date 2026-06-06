# Tango Cookbook task runner. Run `just` to see recipes.
# `just` auto-loads .env into the environment of every recipe.
set dotenv-load := true

nb := "notebooks/*.ipynb"

# Show available recipes.
default:
    @just --list

# First-time setup: install deps, stub .env, register nbdime as git diff/merge driver.
setup:
    uv sync --all-groups
    @[ -f .env ] || cp .env.example .env
    uv run nbdime config-git --enable --global
    @echo "Edit .env to add your TANGO_API_KEY."

# Refresh the environment from pyproject.toml / uv.lock.
sync:
    uv sync --all-groups

# Launch JupyterLab.
lab:
    uv run jupyter lab

# Validate notebook frontmatter (title, description, tags, endpoints).
lint:
    uv run python scripts/check_frontmatter.py

# Execute every notebook end-to-end (same command CI runs).
execute:
    uv run jupyter execute --timeout=180 {{nb}}

# Re-execute every notebook in place, saving fresh outputs into the .ipynb files.
refresh:
    uv run jupyter execute --inplace --timeout=180 {{nb}}

# Run the opportunities agent example. Pass a question or use the default.
agent *question:
    uv run python examples/opportunities-agent/agent.py {{ quote(question) }}

# Run the same agent against a local OpenAI-compatible model (Ollama by default).
local-agent *question:
    uv run python examples/opportunities-agent/local_agent.py {{ quote(question) }}

# Run the saved-search watcher once. Pass flags like --seed or --dry-run.
watch *flags:
    uv run python examples/saved-search-watcher/watcher.py {{flags}}

# Brief the likely incumbent on a new opportunity (PydanticAI agent over the Tango MCP).
incumbent *notice:
    uv run python examples/incumbent-on-post/brief.py {{notice}}

# Run the deterministic-scorer invariant evals for incumbent-on-post (no LLM key needed).
incumbent-evals:
    uv run python examples/incumbent-on-post/evals.py

# Start the webhook receiver on :8000.
webhook-serve:
    uv run uvicorn examples.webhook-receiver.server:app --reload --port 8000 --host 0.0.0.0

# Register a Tango webhook endpoint + sample alert against a public callback URL.
webhook-register url:
    uv run python examples/webhook-receiver/register.py {{url}}

# webhook-worker (Cloudflare Worker → Slack). Run `npm install` in the dir first.
# Offline check: sign the sample delivery, assert parsing + Slack blocks.
webhook-worker-smoke:
    cd examples/webhook-worker && node smoke.mjs

# Local dev server with simulated KV (put secrets in a gitignored .dev.vars).
webhook-worker-dev:
    cd examples/webhook-worker && npx wrangler dev

# Deploy to your Cloudflare account (after `npm install` + `wrangler secret put`).
webhook-worker-deploy:
    cd examples/webhook-worker && npx wrangler deploy

# Register a Tango endpoint + alert against the deployed Worker URL (Node SDK).
webhook-worker-register url:
    cd examples/webhook-worker && node register.mjs {{url}}
