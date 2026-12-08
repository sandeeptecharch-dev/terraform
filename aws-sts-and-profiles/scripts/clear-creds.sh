#!/usr/bin/env bash
# Go back to your normal profile. Usage: source scripts/clear-creds.sh
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_PROFILE
echo "Temporary credentials cleared."
aws sts get-caller-identity --profile terraform
