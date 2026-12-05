@../AGENTS.md

## Gates (Claude Code harness)

CI (`.github/workflows/ci.yml`, jobs `test` and `evals`) runs these commands. Run them in this order.

```bash
pip install pytest && pip install git+https://github.com/OrenSegal/litmus.git@v0.2.0
python3 -m litmus.cli gate evals --baseline evals/baseline.json
python3 -m pytest skills/signal-scout/scripts/ -v
python3 evals/pipeline/run.py -v
```

- Run all gates before each commit and push. Do not merge while CI is red or running.
- Run the setup line first. Without litmus, the hook fails each commit with "No module named litmus".
- `.claude/hooks/fast-gates.sh` runs the `fast` command of `.brigade/config.yaml` (the litmus grader check) before `git commit` and `git push`. It blocks the command when the check fails. It does not run pytest or the pipeline evals (`verify`). Run them yourself.
- Change gate commands in `.brigade/config.yaml` only.
- CI runs no lint or format check. Do not add a lint rule to the hook that CI does not run.

Reasons, measured with `gh api` on 2026-12-05:
- The litmus grader check prevents the one CI failure in the last 100 workflow runs (run 37552411629, step "Grader check on hand-written example outputs").
- The merge rule keeps the current record: 0 of 34 merged PRs had a red or running check at merge.
- Running the gates before the first push reduces fix-up PRs: 7 of 34 merged PRs had a fix title within 2 days of another merge. PRs #24, #25 and #27 repeat the fixes of #18, #19, #20 and #21 on the same day.

## Numbers in documents

Each number in a doc, CHANGELOG or commit message must come from a file or a command run in the session. Put the file path or the command next to the number. Reason: commits 852acce ("Fix MCP README test claim"), a8feb63 ("correct test claims") and bcc6123 ("drop unsourced claims") corrected such numbers.
