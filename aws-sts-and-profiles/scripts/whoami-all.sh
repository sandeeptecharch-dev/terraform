#!/usr/bin/env bash
# Show which identity each profile turns into.
for p in $(aws configure list-profiles); do
  printf '%-10s ' "$p"
  aws sts get-caller-identity --profile "$p" --query Arn --output text 2>&1 | head -1
done
