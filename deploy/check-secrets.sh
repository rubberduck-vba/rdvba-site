#!/usr/bin/env bash
# Says whether the environment of the job has the secrets of a server, in the step's output: ready is true or false. With none, there is no server yet, and that
# is not a failure. With some of them, one was forgotten, and that is.
# usage: check-secrets.sh <environment>
set -euo pipefail

names=(DEPLOY_HOST DEPLOY_PORT DEPLOY_KEY DEPLOY_KNOWN_HOSTS)
missing=()
for name in "${names[@]}"; do
    [[ -n ${!name:-} ]] || missing+=("$name")
done

if [[ ${#missing[@]} -eq 0 ]]; then
    echo 'ready=true' >>"$GITHUB_OUTPUT"
elif [[ ${#missing[@]} -eq ${#names[@]} ]]; then
    echo 'ready=false' >>"$GITHUB_OUTPUT"
    echo "::notice title=Nothing was deployed::The environment $1 has no secrets, so it has no server. deploy/README.md names them."
else
    echo "::error title=A secret is missing::The environment $1 has no ${missing[*]}."
    exit 1
fi
