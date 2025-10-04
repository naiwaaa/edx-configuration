#!/usr/bin/env bash

set -o errexit
set -o errtrace
set -o nounset
set -o pipefail

trap _cleanup SIGINT SIGTERM ERR EXIT

readonly PARENT="$(
  cd "$(dirname "$0")/.."
  pwd -P
)"

readonly OPEN_EDX_ENV="${OPEN_EDX_ENV:-dev}"

readonly CONFIGS_DEV_FILE="$PARENT/configs.dev.yml"
readonly CONFIGS_PROD_FILE="$PARENT/configs.prod.yml"

readonly OVERRIDE_CONFIGS_DEV_DIR="$PARENT/override_configs.dev"
readonly OVERRIDE_CONFIGS_PROD_DIR="$PARENT/override_configs.prod"

main() {
  subcommand=

  _parse_params "$@"

  case "$subcommand" in
  prod)
    _install "$CONFIGS_PROD_FILE" "$OVERRIDE_CONFIGS_PROD_DIR"
    ;;
  dev)
    _install "$CONFIGS_DEV_FILE" "$OVERRIDE_CONFIGS_DEV_DIR"
    ;;
  esac
}

_print_usage() {
  cat <<EOF
usage: $(basename "$0") [OPTION] <SUBCOMMAND>

Install Open edX configuration.

If subcommand is not specified, the environment variable OPEN_EDX_ENV will
be used. If the environment variable is not defined, \`dev\` will be used as
the default subcommand.

Subcommands:
  prod           For production environment
  dev            For development environment

Options:
  -h, --help     Show this help and exit
EOF
}

_parse_params() {
  local param

  while [[ $# -gt 0 ]]; do
    param="$1"
    shift

    case $param in
    prod)
      subcommand="prod"
      ;;
    dev)
      subcommand="dev"
      ;;
    -h | --help)
      _print_usage
      exit 0
      ;;
    -?*)
      echo "error: unrecognized option: $param"
      exit 1
      ;;
    *)
      echo "error: unrecognized subcommand: $param"
      exit 1
      ;;
    esac
  done

  if [[ -z "$subcommand" ]]; then
    subcommand="${OPEN_EDX_ENV}"
  fi
}

_cleanup() {
  :
}

_install() {
  local -r configs_file="$1"
  local -r override_configs_dir="$2"
  local -r plugin_name=$(grep --max-count=1 "name:" "$configs_file" | awk -F ': ' '{print $2}')

  echo
  echo "Installing $plugin_name plugin..."
  tutor plugins install "$configs_file"

  echo
  echo "Enabling $plugin_name plugin..."
  tutor plugins enable "$plugin_name"

  echo
  echo "Overriding ecommerce configs..."
  tutor config save \
    --set 'ECOMMERCE_CURRENCY=USD' \
    --set 'ECOMMERCE_ENABLED_CLIENT_SIDE_PAYMENT_PROCESSORS=["stripe"]' \
    --set 'ECOMMERCE_ENABLED_PAYMENT_PROCESSORS=["stripe"]'

  for file in "$override_configs_dir"/*; do
    parameter="${file##*/}"
    value=$(cat "$file")

    echo
    echo "Setting ${parameter}='${value}' ..."
    tutor config save --set "${parameter}=${value}"
  done
}

main "$@"
