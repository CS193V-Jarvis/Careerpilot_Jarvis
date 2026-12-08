#!/usr/bin/env bash
# Runs the quality suites on both AIs, graded by the judge, and saves one results folder per AI:
#   results/<label>-apple   Apple Intelligence on this Mac (needs macOS 26 with Apple Intelligence on)
#   results/<label>-claude  Claude, through the agent function run on this computer
#                           (server/agent/scripts/local.ts: same tasks and checks, no Neon needed)
#
#   evals/scripts/run-quality.sh [label]
#   RUNS=1 evals/scripts/run-quality.sh          # cheaper: one run per case
#   SUITES=coach,interviewer evals/scripts/run-quality.sh
#
# Billed to ANTHROPIC_API_KEY: Claude's answers and every judge call. Set it in your shell first, or
# put it in ENV_FILE. With RUNS=3: about 190 answers per AI and about 380 judge calls in all.
set -euo pipefail
cd "$(dirname "$0")/.."
LABEL="${1:-quality-$(date +%Y-%m-%d)}"
RUNS="${RUNS:-3}"
SUITES="${SUITES:-assistant,brief,coach,interviewer,draft_quality,job_reader,cover_letter}"

if [ -z "${ANTHROPIC_API_KEY:-}" ] && [ -n "${ENV_FILE:-}" ]; then
  set -a; . "$ENV_FILE"; set +a
fi
[ -n "${ANTHROPIC_API_KEY:-}" ] || { echo "Set ANTHROPIC_API_KEY (or ENV_FILE=path/to/env)."; exit 1; }

swift build -c release

export AGENT_TOKEN="local-$RANDOM$RANDOM"
(cd .. && node server/agent/scripts/local.ts) &
server=$!
trap 'kill $server 2>/dev/null' EXIT
for _ in $(seq 30); do
  curl -s -o /dev/null http://127.0.0.1:8790/ && break
  sleep 1
done

.build/release/CareerPilotEvals --backend apple --suite "$SUITES" --runs "$RUNS" --judge --label "$LABEL-apple"
AGENT_URL=http://127.0.0.1:8790 .build/release/CareerPilotEvals --backend agent --suite "$SUITES" --runs "$RUNS" --judge --label "$LABEL-claude"
echo "Done: results/$LABEL-apple and results/$LABEL-claude"
