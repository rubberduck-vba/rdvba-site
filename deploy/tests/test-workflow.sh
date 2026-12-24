#!/usr/bin/env bash
# Tries what a deployment does before it reaches a server: with no secret it stops with a notice, and nothing after it runs. Production
# refuses a draft too.
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.."
workflow=.github/workflows/deploy.yml
failures=0

# same <what> <expected> <found>
same() {
    if [[ $2 == "$3" ]]; then
        echo "ok      $1"
    else
        printf 'FAILED  %s\n        expected: %s\n        found:    %s\n' "$1" "$2" "$3"
        failures=$((failures + 1))
    fi
}

# check <NAME=value...>: its exit code, the step's output, and the start of what it says
check() {
    local output status=0 said
    output=$(mktemp)
    said=$(env -i PATH="$PATH" GITHUB_OUTPUT="$output" "$@" bash deploy/check-secrets.sh staging) || status=$?
    echo "$status $(cat "$output") ${said%% *}"
}

# --- the secrets

host=DEPLOY_HOST=server.example
port=DEPLOY_PORT=2222
key=DEPLOY_KEY=invented
known=DEPLOY_KNOWN_HOSTS=invented
same 'with no secret, a notice and no failure' '0 ready=false ::notice' "$(check)"
same 'a secret that is not there is an empty variable' '0 ready=false ::notice' "$(check DEPLOY_HOST= DEPLOY_PORT= DEPLOY_KEY= DEPLOY_KNOWN_HOSTS=)"
same 'with every secret, it goes on' '0 ready=true ' "$(check "$host" "$port" "$key" "$known")"
same 'with a secret forgotten, it fails' '1  ::error' "$(check "$host" "$port" "$key")"

# --- the drafts

# drafts <the page's first line>: the check's exit code and what it says, for a release with that page
drafts() {
    local folder status=0 said
    folder=$(mktemp -d)
    mkdir -p "$folder/release/wwwroot/en/privacy"
    printf '%s\n<p>Invented.</p>\n' "$1" >"$folder/release/wwwroot/en/privacy/index.html"
    echo '<p>Invented.</p>' >"$folder/release/wwwroot/index.html"
    tar --create --gzip --file "$folder/release.tar.gz" --directory "$folder/release" .
    said=$(bash deploy/check-drafts.sh "$folder/release.tar.gz") || status=$?
    rm -r -- "$folder"
    echo "$status $said"
}

mark=$(sed -n "s/^const mark = '\(.*\)';\r\?$/\1/p" frontend/src/drafts.ts)
same 'a release with no draft goes on' '0 ' "$(drafts '<main>')"
same 'one with a draft is refused, by the mark of the front end' '1 ::error title=Not deployed::Production takes no draft: ./wwwroot/en/privacy/index.html.' "$(drafts "$mark")"
same 'and so is a file that is not a release' 'refused' "$(bash deploy/check-drafts.sh deploy/README.md >/dev/null 2>&1 && echo taken || echo refused)"

# --- the workflow

same 'it has two triggers' 'workflow_dispatch workflow_run' "$(yq '.on | keys | sort | join(" ")' "$workflow")"
same 'it gives no permission but to its jobs' '{}' "$(yq --output-format=json --indent=0 '.permissions' "$workflow")"
same 'its secrets are the four' 'DEPLOY_HOST DEPLOY_KEY DEPLOY_KNOWN_HOSTS DEPLOY_PORT' \
    "$(grep -oE 'secrets\.[A-Z_]+' "$workflow" | sort -u | sed 's/secrets\.//' | paste -sd' ')"
for job in staging production; do
    export job
    same "$job: nothing runs before the secrets are looked for" 'secrets' "$(yq '.jobs[strenv(job)].steps[1].id' "$workflow")"
    same "$job: each step after that is skipped without them" "steps.secrets.outputs.ready == 'true'" \
        "$(yq '.jobs[strenv(job)].steps[2:] | map(.if) | unique | join(", ")' "$workflow")"
    same "$job: it uses the environment of its name" "$job" "$(yq '.jobs[strenv(job)].environment' "$workflow")"
done
same 'staging keeps a release only after its deployment' 'Deploy, Keep what staging runs, Offer it to production' \
    "$(yq '.jobs.staging.steps[-3:] | map(.name) | join(", ")' "$workflow")"
same 'and production takes only what staging kept' 'deployed deployed' \
    "$(yq '[.jobs.staging.steps[-1].with.name, (.jobs.production.steps[] | select(.uses == "actions/download-artifact*") | .with.name)] | join(" ")' "$workflow")"
same 'production looks for drafts right before its deployment' 'Refuse a draft, Deploy' "$(yq '.jobs.production.steps[-2:] | map(.name) | join(", ")' "$workflow")"
# shellcheck disable=SC2016 # the ${{ is GitHub's, and is looked for as it is
same 'no command is written with a value in it' '0' "$(yq '[.jobs[].steps[].run | select(. != null) | select(contains("${{"))] | length' "$workflow")"

[[ $failures -eq 0 ]] || { echo "$failures failed."; exit 1; }
echo 'Everything passed.'
