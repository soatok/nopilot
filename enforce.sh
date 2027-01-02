#!/usr/bin/env bash
set -euo pipefail

fail() {
  echo "::error::$1"
  exit 1
}

if [[ "$MODE" != close && "$MODE" != fail ]]; then
  fail "Invalid enforcement mode."
fi

if [[ -z "${PR_NUMBER:-}" ]]; then
  fail "Nopilot requires a pull request."
fi

copilot_id=175728472
prior_copilot_request=false
already_closed=false

read_pr_history() {
  local events event
  events=$(gh api --paginate \
    "repos/$GITHUB_REPOSITORY/issues/$PR_NUMBER/events?per_page=100" \
    --jq '.[] |
      if .event == "review_requested" then .requested_reviewer.id
      elif .event == "closed" and .actor.login == "github-actions[bot]" then "closed"
      else empty end')

  while IFS= read -r event; do
    if [[ "$event" == "$copilot_id" ]]; then
      prior_copilot_request=true
    elif [[ "$event" == closed && "$prior_copilot_request" == true ]]; then
      already_closed=true
      break
    fi
  done <<< "$events"
}

if [[ "$ACTION" == review_requested ]]; then
  if [[ "${REVIEWER_ID:-}" != "$copilot_id" ]]; then
    exit 0
  fi
  if [[ "$MODE" == close ]]; then
    read_pr_history
  fi
else
  read_pr_history
  if [[ "$prior_copilot_request" == false ]]; then
    exit 0
  fi
fi

if [[ "$MODE" == fail ]]; then
  fail "Copilot reviews are prohibited."
fi

if [[ "$already_closed" == false ]]; then
  gh api --method PATCH \
    "repos/$GITHUB_REPOSITORY/pulls/$PR_NUMBER" \
    -f state=closed --silent
fi
