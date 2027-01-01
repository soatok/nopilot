#!/usr/bin/bash

case "$MODE" in
  close)
    gh api --method PATCH \
      "repos/$GITHUB_REPOSITORY/pulls/$PR_NUMBER" \
      -f state=closed --silent
    ;;
  fail)
    echo "::error::Copilot reviews are prohibited."
    exit 1
    ;;
  *)
    echo "::error::Invalid enforcement mode."
    exit 1
    ;;
esac
