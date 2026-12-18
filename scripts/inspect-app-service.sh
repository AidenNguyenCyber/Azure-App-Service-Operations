#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 3 || $# -gt 4 ]]; then
    printf 'Usage: bash %s RESOURCE_GROUP APP_NAME PLAN_NAME [SLOT_NAME]\n' "$0" >&2
    exit 2
fi

if ! command -v az >/dev/null 2>&1; then
    printf 'Azure CLI is required. Run this in Bash with an authenticated Azure CLI session.\n' >&2
    exit 127
fi

resource_group="$1"
app_name="$2"
plan_name="$3"
slot_name="${4:-staging}"

case "$resource_group$app_name$plan_name$slot_name" in
    *'<'*|*'>'*)
        printf 'Replace angle-bracket placeholders with the actual lab resource names.\n' >&2
        exit 2
        ;;
esac

printf '\nActive subscription\n'
az account show --query name --output tsv --only-show-errors

printf '\nApp Service plan\n'
az appservice plan show \
    --resource-group "$resource_group" \
    --name "$plan_name" \
    --query '{Name:name,Sku:sku.name,AutomaticScaling:elasticScaleEnabled,MaximumBurst:maximumElasticWorkerCount}' \
    --output json --only-show-errors

printf '\nProduction app\n'
az webapp show \
    --resource-group "$resource_group" \
    --name "$app_name" \
    --query '{Name:name,State:state,DefaultHostName:defaultHostName}' \
    --output json --only-show-errors

printf '\nProduction runtime configuration\n'
az webapp config show \
    --resource-group "$resource_group" \
    --name "$app_name" \
    --query '{Runtime:linuxFxVersion,AlwaysOn:alwaysOn}' \
    --output json --only-show-errors

printf '\nDeployment slot: %s\n' "$slot_name"
az webapp show \
    --resource-group "$resource_group" \
    --name "$app_name" \
    --slot "$slot_name" \
    --query '{Name:name,State:state,DefaultHostName:defaultHostName}' \
    --output json --only-show-errors

printf '\nSlot runtime configuration\n'
az webapp config show \
    --resource-group "$resource_group" \
    --name "$app_name" \
    --slot "$slot_name" \
    --query '{Runtime:linuxFxVersion,AlwaysOn:alwaysOn}' \
    --output json --only-show-errors
