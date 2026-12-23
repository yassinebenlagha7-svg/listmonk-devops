#!/usr/bin/env bash
# Static checks, the same ones CI runs: shellcheck, yamllint, kubeconform.
# Needs shellcheck, yamllint and kubeconform on PATH.
set -euo pipefail
cd "$(dirname "$0")/.."

echo "==> shellcheck"
shellcheck -x scripts/*.sh

echo "==> yamllint"
yamllint -c .yamllint.yaml kubernetes .github

echo "==> kubeconform"
kubeconform -strict -summary \
  -schema-location default \
  -schema-location 'https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json' \
  kubernetes/manifests

echo "==> offline stack tests"
python3 tests/test_stack.py -v
