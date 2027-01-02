#!/usr/bin/env bash
set -euo pipefail

script="$(dirname "$0")/../enforce.sh"
export GITHUB_REPOSITORY=example/test PR_NUMBER=42 GH_TOKEN=dummy

# Run the action's real history filter against fixtures and record any close.
gh() {
  if [[ "$*" == "api --method PATCH repos/example/test/pulls/42 -f state=closed --silent" ]]; then
    echo closed
  elif [[ "$1 $2 $3 $4" == "api --paginate repos/example/test/issues/42/events?per_page=100 --jq" ]]; then
    jq -r "$5" <<< "$HISTORY" | tr -d '\r'
  else
    return 99
  fi
}
export -f gh

check() {
  local name=$1 expected=$2 result status
  local failure="1/::error::Copilot reviews are prohibited."
  export ACTION=$3 REVIEWER_ID=$4 HISTORY=$5
  for mode in close fail; do
    status=0
    result=$(MODE=$mode bash "$script") || status=$?
    case "$expected/$mode/$status/$result" in
      "allow/"*"/0/"|"fail-only/close/0/"|"block/close/0/closed") ;;
      "block/fail/$failure"|"fail-only/fail/$failure") ;;
      *) echo "Unexpected outcome for $name ($mode): $status $result" >&2; exit 1 ;;
    esac
  done
}

check "human" allow review_requested 1234 '[]'
check "similar ID" allow review_requested 1757284720 '[]'
check "team" allow review_requested "" '[]'
check "Copilot" block review_requested 175728472 '[]'
check "clean PR" allow opened "" '[]'
check "unrelated activity" allow reopened "" '[
  {"event":"review_requested","requested_reviewer":{"id":123,"login":"Copilot","type":"Bot"}},
  {"event":"review_requested","requested_team":{"id":175728472}},
  {"event":"review_requested","review_requester":{"id":175728472},"requested_reviewer":{"id":456}},
  {"event":"commented","actor":{"id":175728472},"body":"Copilot"},
  {"event":"review_request_removed","requested_reviewer":{"id":175728472}}
]'
check "Copilot request in history" block reopened "" '[
  {"event":"review_requested","requested_reviewer":{"id":175728472,"type":"Bot"}},
  {"event":"reviewed","user":{"id":175728472}}
]'

# Each array represents a separate page of issue events.
reopened='[
  {"event":"review_requested","requested_reviewer":{"id":175728472}}
]
[
  {"event":"closed","actor":{"login":"github-actions[bot]"}},
  {"event":"reopened","actor":{"login":"maintainer"}}
]'
check "reopened after auto-close" fail-only reopened "" "$reopened"
check "another Copilot request after auto-close" fail-only review_requested 175728472 "$reopened"
check "rerun after auto-close" fail-only opened "" "$reopened"
check "unrelated close before first Copilot request" block review_requested 175728472 '[
  {"event":"closed","actor":{"login":"github-actions[bot]"}},
  {"event":"reopened","actor":{"login":"maintainer"}},
  {"event":"review_requested","requested_reviewer":{"id":175728472}}
]'
