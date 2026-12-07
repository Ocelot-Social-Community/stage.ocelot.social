#!/usr/bin/env bash
# Decides which ocelot.social image tag stage builds on, or that it builds nothing (publish.yml).
#
# ocelot.social calls on every branch whose images are in its registry, with the branch and the
# commit. stage builds only what OCELOT_VERSION in .env asks for:
#   a branch name   (release-please--branches--master--components--ocelot-social, a fix branch)
#                   → every commit of that branch, as its immutable sha-<40 hex> tag
#   sha-<hex>       → that commit only, once (by the push of .env; by the call, if the images
#                     came only after .env was pushed)
#   anything else   (a version, a moving tag) → only by a push of this repo or by hand
# A tag given by hand (ocelot-version) is built as it is, whatever .env says.
#
# Usage: ocelot-version.sh <.env> <forced tag> <ocelot ref> <ocelot sha>   (empty strings allowed)
# Prints `build=true|false`, `version=<tag>` and `reason=<text>`, for $GITHUB_OUTPUT.
set -euo pipefail

env_file=$1
forced=$2
ref=$3
sha=$4

# The last OCELOT_VERSION= line counts; commented lines and quotes do not.
wanted=$(grep -E '^[[:space:]]*OCELOT_VERSION=' "$env_file" | tail -n 1 | cut -d= -f2- |
  tr -d "[:space:]\"'" || true)

# As docker/metadata-action makes a tag of a branch name (type=ref,event=branch).
tag_of() { printf '%s' "$1" | sed -E 's/[^a-zA-Z0-9._-]+/-/g'; }

out() {
  printf 'build=%s\nversion=%s\nreason=%s\n' "$1" "$2" "$3"
}

if [ -n "$forced" ]; then
  out true "$forced" "asked for by hand"
  exit 0
fi

if [ -z "$wanted" ]; then
  echo "no OCELOT_VERSION in ${env_file}" >&2
  exit 1
fi

if [ -z "$ref" ]; then
  # A push of this repo, or started by hand without a tag: .env as it is.
  out true "$(tag_of "$wanted")" "OCELOT_VERSION from .env"
  exit 0
fi

if ! [[ $sha =~ ^[0-9a-f]{40}$ ]]; then
  echo "ocelot-sha must be a full commit sha, got '${sha}'" >&2
  exit 1
fi

if [ "$wanted" = "$ref" ] || [ "$wanted" = "$(tag_of "$ref")" ]; then
  out true "sha-${sha}" "${ref} is the branch .env follows"
  exit 0
fi

if [[ $wanted =~ ^sha-([0-9a-f]{7,40})$ ]] && [[ $sha == "${BASH_REMATCH[1]}"* ]]; then
  out true "sha-${sha}" "${wanted} is the commit .env is pinned to"
  exit 0
fi

out false "" "${ref} at ${sha} is not what .env asks for (${wanted})"
