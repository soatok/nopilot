#!/usr/bin/env bash
set -euo pipefail

if [[ "$MODE" != close && "$MODE" != fail ]]; then
  echo "::error::Invalid enforcement mode."
  exit 1
fi

: "${PR_NUMBER:?Nopilot requires a pull request}"

if [[ "$ACTION" == review_requested ]]; then
  reviewer_ids="${REVIEWER_ID:-}"
else
  reviewer_ids=$(gh api --paginate \
    "repos/$GITHUB_REPOSITORY/issues/$PR_NUMBER/events?per_page=100" \
    --jq '.[] | select(.event == "review_requested") | .requested_reviewer.id')
fi

grep -Fxq '175728472' <<< "$reviewer_ids" || exit 0

if [[ "$MODE" == close ]]; then
  gh api --method PATCH \
    "repos/$GITHUB_REPOSITORY/pulls/$PR_NUMBER" \
    -f state=closed --silent
else
  echo "::error::Copilot reviews are prohibited."
  exit 1
fi
