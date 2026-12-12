# shellcheck shell=bash

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
export ROOT_DIR

load_bootstrap() {
  # shellcheck source=common/bootstrap.sh
  source "$ROOT_DIR/common/bootstrap.sh"
  set +euo pipefail
}
