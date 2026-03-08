# git-doc-hooks

Two git pre-commit hooks that keep your documentation honest.

## The problem

Documentation rots. You add a new API integration, rename a directory, introduce a new environment variable — and the docs stay frozen at whatever they said last month. The gap between code and docs widens silently, commit by commit.

These hooks tackle it at the source: before a commit lands.

---

## Hooks

### 1. `sync-docs` — paired file enforcer

Ensures that designated documentation files are always committed together. If you update `CLAUDE.md`, you must also update `copilot-instructions.md` (or any other pair you define). The commit is blocked until both are staged.

Useful when you maintain the same documentation in multiple formats (e.g. AI context files, READMEs, wiki pages).

**Configuration** — create a `.docpairs` file in your repo root:

```
CLAUDE.md copilot-instructions.md
README.md docs/README.md
```

Each line is a pair. If one file is staged without the other, the commit is blocked.

---

### 2. `ai-doc-check` — AI-powered doc freshness check

Uses an LLM CLI to analyse the staged diff and determine whether your primary documentation file needs updating. If the AI detects a structural change worth documenting, the commit is blocked with a specific list of what to update.

It ignores noise (bug fixes, refactors, style changes) and only flags things that actually matter for docs: new directories, new APIs, new environment variables, changed architecture, new background jobs.

**How it works:**

```
git commit
  → .ts/.tsx/... files staged?
      → pipe diff + current doc into LLM CLI
          → NO  → commit proceeds
          → YES → blocked, shows what needs updating
```

**Configuration** — create a `.ai-doc-check` file in your repo root:

```sh
DOC_FILE=CLAUDE.md                        # doc file to check against
WATCH_EXTENSIONS=ts,tsx,js,jsx,py,go,rs  # file types that trigger the check
MAX_DIFF_CHARS=12000                      # max diff size sent to LLM
LLM_CMD=claude -p                         # LLM CLI command
```

All settings are optional — sensible defaults are used if the file is absent.

---

## Requirements

- Git
- For `ai-doc-check`: an LLM CLI that accepts a prompt via stdin and prints the response to stdout
  - Default: [Claude Code CLI](https://claude.ai/code) (`claude -p`)
  - Compatible with any CLI that follows the same interface

---

## Install

```sh
# From your repo root:
sh /path/to/ai-git-doc-hooks/install.sh

# Options:
sh install.sh --sync-only   # install only sync-docs
sh install.sh --ai-only     # install only ai-doc-check
sh install.sh --force       # overwrite existing hook without prompting
```

The installer:
1. Creates `.githooks/pre-commit` with the selected hooks
2. Runs `git config core.hooksPath .githooks` to activate them
3. Creates `.docpairs` and `.ai-doc-check` example config files

### Manual install

Copy the hook scripts into your `.githooks/` directory and make them executable:

```sh
mkdir -p .githooks
cp hooks/sync-docs hooks/ai-doc-check .githooks/
chmod +x .githooks/sync-docs .githooks/ai-doc-check
git config core.hooksPath .githooks
```

If you already have a `pre-commit` hook, append the scripts to it rather than replacing it.

### Team setup

Commit `.githooks/`, `.docpairs`, and `.ai-doc-check` to your repo. New team members run:

```sh
git config core.hooksPath .githooks
```

Or add it as a one-liner setup script:

```json
// package.json
"scripts": {
  "setup:hooks": "git config core.hooksPath .githooks"
}
```

---

## Skipping the check

```sh
git commit --no-verify
```

---

## Example output

**sync-docs:**
```
  sync-docs: 'CLAUDE.md' was modified but 'copilot-instructions.md' was not.
  These files must be committed together.

  To skip this check: git commit --no-verify
```

**ai-doc-check:**
```
  ai-doc-check: analysing staged changes against CLAUDE.md...

  Staged changes may require updates to CLAUDE.md:
    - New Facebook Graph API integration added 
    - New secrets: NEW_SECRET_1, NEW_SECRET_2
    - New directory: functions/src/facebook/

  To skip this check: git commit --no-verify
```

---

## LLM CLI compatibility

The `ai-doc-check` hook pipes a prompt to the configured LLM command via stdin:

```sh
printf '%s' "$PROMPT" | $LLM_CMD
```

This works with any CLI that reads from stdin and writes to stdout. To use a different model or provider, set `LLM_CMD` in `.ai-doc-check`:

```sh
LLM_CMD=claude -p                  # Claude Code (default)
LLM_CMD=llm -m gpt-4o             # Simon Willison's llm CLI
LLM_CMD=ollama run llama3          # local model via Ollama
```
