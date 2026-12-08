#!/usr/bin/env bash
# Get temporary credentials from STS and export them into THIS shell.
# Usage (note the "source", so the exports stay in your shell):
#   source scripts/assume-role.sh dev
#   source scripts/assume-role.sh prod 123456     # prod needs your 6-digit MFA code
#
# Needs: aws CLI v2, jq. Base profile "terraform" must exist.

ENV_NAME="${1:?usage: source assume-role.sh <dev|staging|prod> [mfa-code]}"
MFA_CODE="${2:-}"
BASE_PROFILE="${BASE_PROFILE:-terraform}"

ACCOUNT_ID=$(aws sts get-caller-identity --profile "$BASE_PROFILE" --query Account --output text) || return 1
ROLE_NAME="Terraform${ENV_NAME^}Role"            # dev -> TerraformDevRole
ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/${ROLE_NAME}"

ARGS=(--role-arn "$ROLE_ARN" --role-session-name "cli-${ENV_NAME}-$(date +%s)" \
      --duration-seconds 3600 --profile "$BASE_PROFILE" --output json)

if [[ -n "$MFA_CODE" ]]; then
  USER_NAME=$(aws sts get-caller-identity --profile "$BASE_PROFILE" --query Arn --output text | awk -F/ '{print $NF}')
  ARGS+=(--serial-number "arn:aws:iam::${ACCOUNT_ID}:mfa/${USER_NAME}" --token-code "$MFA_CODE")
fi

CREDS=$(aws sts assume-role "${ARGS[@]}") || return 1

export AWS_ACCESS_KEY_ID=$(echo "$CREDS"     | jq -r .Credentials.AccessKeyId)
export AWS_SECRET_ACCESS_KEY=$(echo "$CREDS" | jq -r .Credentials.SecretAccessKey)
export AWS_SESSION_TOKEN=$(echo "$CREDS"     | jq -r .Credentials.SessionToken)
unset AWS_PROFILE

echo "Assumed $ROLE_ARN"
echo "Expires: $(echo "$CREDS" | jq -r .Credentials.Expiration)"
aws sts get-caller-identity
