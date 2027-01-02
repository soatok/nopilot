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
marker='<!-- nopilot:closed -->'
prior_copilot_request=false
marker_seen=false
already_closed=false

read_pr_history() {
  local events event
  # The timeline, not the issue events, carries comment bodies. The marker
  # comment below is how a later run tells a close by Nopilot apart from a
  # close by any other workflow running under the same bot account.
  events=$(gh api --paginate \
    "repos/$GITHUB_REPOSITORY/issues/$PR_NUMBER/timeline?per_page=100" \
    --jq '.[] |
      if .event == "review_requested" then .requested_reviewer.id
      elif .event == "commented" and .user.login == "github-actions[bot]"
        and ((.body // "") | contains("<!-- nopilot:closed -->")) then "nopilot-marker"
      elif .event == "closed" and .actor.login == "github-actions[bot]" then "closed"
      else empty end')

  while IFS= read -r event; do
    if [[ "$event" == "$copilot_id" ]]; then
      prior_copilot_request=true
    elif [[ "$event" == nopilot-marker ]]; then
      marker_seen=true
    elif [[ "$event" == closed && "$marker_seen" == true ]]; then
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
  if [[ "$marker_seen" == false ]]; then
    # Best effort: a token that can close but not comment should still close.
    # Without the marker a reopened pull request may be closed once more.
    gh api --method POST \
      "repos/$GITHUB_REPOSITORY/issues/$PR_NUMBER/comments" \
      -f body="Closed by Nopilot: Copilot reviews are not accepted here. Reopen this pull request if a maintainer wants to review it anyway.

$marker" --silent \
      || echo "::warning::Nopilot could not post its close marker comment."
  fi
  gh api --method PATCH \
    "repos/$GITHUB_REPOSITORY/pulls/$PR_NUMBER" \
    -f state=closed --silent
fi
