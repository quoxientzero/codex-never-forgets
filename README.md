# codex-never-forgets

**Codex forgets everything when you close the session. This fixes that.**

Every conversation you have with [OpenAI Codex](https://developers.openai.com/codex/) is full of decisions, debugging context, and the reasoning that got you to a working answer. Close the session and it's gone — the next one starts from zero.

`codex-never-forgets` gives Codex a searchable memory:

- **Exports** every Codex session to clean markdown — drops tool calls and reasoning, keeps the human/assistant conversation, with YAML frontmatter (session id, date, branch, files touched, topics, `agent: codex`).
- **Indexes** everything with [QMD](https://github.com/tobi/qmd) — keyword, semantic, and hybrid search.
- **`/recall`** lets Codex load context from any past session before starting new work.
- **Periodic auto-capture** via cron/launchd — Codex has no clean "session ended" signal, so a lightweight scheduled backfill (with mtime dedup) keeps the vault current without re-indexing on every turn.

It writes into the **same** `~/.claude/vault/sessions/` vault that [claude-never-forgets](https://github.com/menkesu/claude-never-forgets) uses, so if you run both agents, **one `/recall` searches across Claude *and* Codex** — the `agent:` field tells them apart.

---

## How it works

It walks `$CODEX_HOME/sessions/**/rollout-*.jsonl` (default `~/.codex/sessions`), handling the older flat schema, the current `response_item` schema, and `event_msg` fallbacks (for `codex exec` / review-mode sessions). User/assistant text is kept; reasoning and tool calls are dropped. `files_touched` is mined from `apply_patch`/tool-call arguments. Dedup is **mtime-based**, so re-running backfill only rewrites sessions that actually changed.

Captures sessions from **all Codex surfaces** that write to `$CODEX_HOME/sessions/` — CLI, Desktop, and SDK — distinguishable by the `slug`/originator field.

## Install

```bash
git clone https://github.com/quoxientzero/codex-never-forgets.git
cd codex-never-forgets
bash setup.sh
```

`setup.sh` installs the exporter to `~/.codex/hooks/`, backfills your existing sessions, installs the `/recall` skill, registers a launchd agent (every 30 min), and indexes the vault with QMD.

Requires Python 3.10+, Node.js, and [QMD](https://github.com/tobi/qmd) (`npm install -g @tobilu/qmd`).

### Manual

```bash
mkdir -p ~/.codex/hooks
cp codex-export.py ~/.codex/hooks/
python3 ~/.codex/hooks/codex-export.py --backfill   # defaults to $CODEX_HOME/sessions
qmd update && qmd embed
cp -r recall ~/.codex/skills/recall
```

Then point a `StartInterval` launchd agent (or cron) at `codex-export.py --backfill` — see [`examples/`](examples/).

## Recall

Once indexed, ask Codex things like *"recall what we decided about auth"* or *"find the session where we fixed the export dedup."* The `/recall` skill runs `qmd` and reads the top hits.

---

## Credits

This stands on two pieces of prior work:

- **[claude-never-forgets](https://github.com/menkesu/claude-never-forgets)** by **Udi Menkes** — the original idea, the vault + QMD architecture, and the `/recall` pattern this mirrors.
- **[zm2231/claude-never-forgets](https://github.com/zm2231/claude-never-forgets)** by **Lil Zain** — wrote `codex-export.py`, the Codex schema handling, and the unified-vault approach. This repo packages that Codex work as a standalone, Codex-focused tool.

`codex-never-forgets` is the Codex-only distillation, maintained by [Zain Haseeb](https://github.com/quoxientzero).

## License

MIT — see [LICENSE](LICENSE).
