#!/usr/bin/env bash
# Installs the Tablestone CLI into its own virtual environment and deploys a folder with it.
set -euo pipefail

if [ -z "${TABLESTONE_API_KEY:-}" ]; then
  echo "::error::api-key is empty. Create an API key on your Tablestone dashboard and add it as the repository secret TABLESTONE_API_KEY (Settings → Secrets and variables → Actions)."
  exit 2
fi
if [ ! -d "$TS_DIRECTORY" ]; then
  echo "::error::The folder '$TS_DIRECTORY' does not exist. Did you run actions/checkout first?"
  exit 2
fi

PY="$(command -v python3 || command -v python || true)"
if [ -z "$PY" ]; then
  echo "::error::Python 3 was not found on this runner. Add actions/setup-python before this step."
  exit 2
fi

VENV="${RUNNER_TEMP:-/tmp}/tablestone-cli"
"$PY" -m venv "$VENV"
BIN="$VENV/bin"
[ -d "$BIN" ] || BIN="$VENV/Scripts"          # Windows runners

PACKAGE="tablestone-cli"
[ -n "${TS_CLI_VERSION:-}" ] && PACKAGE="tablestone-cli==$TS_CLI_VERSION"
"$BIN/python" -m pip install --quiet --disable-pip-version-check --index-url "$TS_INDEX_URL" "$PACKAGE"

LOG="${RUNNER_TEMP:-/tmp}/tablestone-deploy.log"

if [ "${TS_DELETE_PREVIEW:-false}" = "true" ]; then
  if [ -z "${TS_PREVIEW:-}" ]; then
    echo "::error::delete-preview needs the preview's name in 'preview'."
    exit 2
  fi
  "$BIN/python" -m tablestone_cli preview delete "$TS_PREVIEW" | tee "$LOG"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then tail -n 1 "$LOG" >> "$GITHUB_STEP_SUMMARY"; fi
  exit 0
fi

ARGS=(deploy "$TS_DIRECTORY")
if [ -n "${TS_PREVIEW:-}" ]; then
  if [ "$TS_PRUNE" = "true" ]; then
    echo "::error::prune is for the live site. A preview always mirrors the folder, so leave prune off."
    exit 2
  fi
  ARGS+=(--preview "$TS_PREVIEW")
fi
[ "$TS_PRUNE" = "true" ] && ARGS+=(--prune --yes)
[ "$TS_DRY_RUN" = "true" ] && ARGS+=(--dry-run)

"$BIN/python" -m tablestone_cli "${ARGS[@]}" | tee "$LOG"

URL="$(grep -Eo 'https://[^ ]+' "$LOG" | tail -n 1 || true)"
if [ -n "${GITHUB_OUTPUT:-}" ]; then
  echo "url=$URL" >> "$GITHUB_OUTPUT"
fi
if [ -n "${GITHUB_STEP_SUMMARY:-}" ] && [ -n "$URL" ]; then
  {
    if [ "$TS_DRY_RUN" = "true" ]; then echo "Dry run for $URL (nothing was changed)"
    elif [ -n "${TS_PREVIEW:-}" ]; then echo "Preview deployed to $URL"
    else echo "Deployed to $URL"; fi
    echo
    echo '```'
    sed -n '2p' "$LOG"
    echo '```'
  } >> "$GITHUB_STEP_SUMMARY"
fi
