#!/usr/bin/env bash

set -o errexit
set -o errtrace
set -o nounset
set -o pipefail

trap _cleanup SIGINT SIGTERM ERR EXIT

readonly GITLAB_REGISTRY_TOKEN="${GITLAB_REGISTRY_TOKEN:-}"
readonly OPEN_EDX_ENV="${OPEN_EDX_ENV:-dev}"

readonly TUTOR_CONFIG_ROOT="$(tutor config printroot)"
readonly PRIVATE_FILE="$TUTOR_CONFIG_ROOT/env/build/openedx/requirements/private.txt"

readonly PUBLIC_DEPENDENCIES="$(
  cat <<EOF
sentry-sdk
aiocontextvars
EOF
)"

readonly PRIVATE_DEPENDENCIES="$(
  cat <<EOF
git+https://github.com/naiwaaa/edx-jupyter-notebook-xblock
EOF
)"

main() {
  # Clean private.txt
  rm -rf "$PRIVATE_FILE"

  # Add public dependencies
  echo "$PUBLIC_DEPENDENCIES" >"$PRIVATE_FILE"

  # Add private dependencies
  if [[ -n "${GITLAB_REGISTRY_TOKEN}" ]]; then
    echo "$PRIVATE_DEPENDENCIES" >>"$PRIVATE_FILE"
  else
    local level="warning"

    if [[ "$OPEN_EDX_ENV" == "prod" || "$OPEN_EDX_ENV" == "production" ]]; then
      level="error"
    fi

    echo "${level}: Failed to add private dependencies."
    echo "GitLab token is required to install private packages when building Open edX images."
    echo "Set the token by setting the \`GITLAB_REGISTRY_TOKEN\` environment variable in your shell."

    if [[ "$level" == "error" ]]; then
      exit 1
    fi
  fi
}

_print_usage() {
  cat <<EOF
usage: $(basename "$0") [OPTION]

Add public and private Python dependencies to install when building Open edX images.

Options:
  -h, --help     Show this help and exit
EOF
}

_cleanup() {
  :
}

main "$@"
