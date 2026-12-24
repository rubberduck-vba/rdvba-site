#!/usr/bin/env bash
# Refuses a release that has a page whose text is still a draft. Staging takes one, so that it can be read there. Production doesn't.
# usage: check-drafts.sh <release.tar.gz>
set -euo pipefail

folder=$(mktemp -d)
trap 'rm -rf -- "$folder"' EXIT
tar --extract --gzip --file "$1" --directory "$folder"

# frontend/src/drafts.ts has the same mark. grep's 1 is "nothing found", and any other failure stops this script.
drafts=$(cd -- "$folder" && grep -rlF -- '<!-- draft -->' . | sort) || [[ $? -eq 1 ]]
if [[ -n $drafts ]]; then
    echo "::error title=Not deployed::Production takes no draft: ${drafts//$'\n'/, }."
    exit 1
fi
