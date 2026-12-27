#!/usr/bin/env bash

# Encrypted backup/restore for personal credentials.
# The backup is encrypted with AES-256-CBC + PBKDF2 before being stored in git.
# The passphrase is never committed. On this device it can be kept in
# ~/.config/mytermux/credentials.pass (chmod 600) or passed via
# MYTERMUX_CRED_PASS. On a new device the script prompts for it.

CRED_REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CRED_ARCHIVE="${MYTERMUX_CRED_ARCHIVE:-${CRED_REPO_ROOT}/credentials/credentials.tar.gz.enc}"
CRED_EXTERNAL_DIR="${MYTERMUX_CRED_EXTERNAL_DIR:-/storage/emulated/0/Documents/myTermux}"
CRED_EXTERNAL_ARCHIVE="${CRED_EXTERNAL_DIR}/credentials.tar.gz.enc"
CRED_PASS_FILE="${MYTERMUX_CRED_PASS_FILE:-${HOME}/.config/mytermux/credentials.pass}"
CRED_CIPHER_ARGS=(-aes-256-cbc -salt -pbkdf2 -iter 200000 -md sha256)

CRED_PATHS=(
  .config/gh/config.yml
  .config/gh/hosts.yml
  .config/opencode/opencode.jsonc
  .config/opencode/cli.json
  .config/opencode/service.json
  .config/opencode/service-android-termux.json
  .config/opencode/package.json
  .local/share/opencode/auth.json
  .local/state/opencode/kv.json
  .local/state/opencode/model.json
  .local/state/opencode/session.json
)

function credDie() {
  echo -e "    [ ${COLOR_DANGER:-ERROR} ] > $*" >&2
  exit 1
}

function credCleanup() {
  if [[ -n "${CRED_TMP:-}" && -d "${CRED_TMP}" ]]; then
    rm -rf "${CRED_TMP}"
  fi
}

function credMakeTemp() {
  local temp_base="${TMPDIR:-${PREFIX:-/tmp}/tmp}"
  mkdir -p "${temp_base}" 2> /dev/null
  CRED_TMP="$(mktemp -d "${temp_base}/mytermux-creds.XXXXXX" 2> /dev/null)" || CRED_TMP="$(mktemp -d)" || credDie "Cannot create temporary directory."
  chmod 700 "${CRED_TMP}"
  trap credCleanup EXIT INT TERM
}

function credFindArchive() {
  if [[ -f "${CRED_EXTERNAL_ARCHIVE}" ]]; then
    printf '%s' "${CRED_EXTERNAL_ARCHIVE}"
  elif [[ -f "${CRED_ARCHIVE}" ]]; then
    printf '%s' "${CRED_ARCHIVE}"
  fi
}

function credPassphrase() {
  local confirm="${1:-0}"
  local first second

  if [[ -n "${MYTERMUX_CRED_PASS:-}" ]]; then
    CRED_PASS="${MYTERMUX_CRED_PASS}"
    return 0
  fi

  if [[ -r "${CRED_PASS_FILE}" ]]; then
    CRED_PASS="$(<"${CRED_PASS_FILE}")"
    [[ -n "${CRED_PASS}" ]] || credDie "Passphrase file is empty: ${CRED_PASS_FILE}"
    return 0
  fi

  read -r -s -p "    Credential passphrase: " first
  echo >&2
  [[ -n "${first}" ]] || credDie "Passphrase cannot be empty."

  if [[ "${confirm}" == "1" ]]; then
    read -r -s -p "    Confirm passphrase: " second
    echo >&2
    [[ "${first}" == "${second}" ]] || credDie "Passphrase does not match."
  fi

  CRED_PASS="${first}"
}

function credBackup() {
  credPassphrase 1

  local files=() path
  for path in "${CRED_PATHS[@]}"; do
    [[ -f "${HOME}/${path}" ]] && files+=("${path}")
  done

  (( ${#files[@]} > 0 )) || credDie "No credential files found in HOME."

  credMakeTemp

  tar -czf "${CRED_TMP}/credentials.tar.gz" -C "${HOME}" -- "${files[@]}" || credDie "Failed to archive credentials."

  mkdir -p "$(dirname "${CRED_ARCHIVE}")" || credDie "Cannot create $(dirname "${CRED_ARCHIVE}")."

  MYTERMUX_CRED_PASS="${CRED_PASS}" openssl enc "${CRED_CIPHER_ARGS[@]}" \
    -pass env:MYTERMUX_CRED_PASS \
    -in "${CRED_TMP}/credentials.tar.gz" \
    -out "${CRED_TMP}/credentials.tar.gz.enc" || credDie "Encryption failed."

  mv -f "${CRED_TMP}/credentials.tar.gz.enc" "${CRED_ARCHIVE}" || credDie "Cannot write ${CRED_ARCHIVE}."
  chmod 644 "${CRED_ARCHIVE}" 2> /dev/null

  echo -e "    [ OK ] > Encrypted credential backup saved: ${CRED_ARCHIVE} (${#files[@]} files)"

  mkdir -p "${CRED_EXTERNAL_DIR}" 2> /dev/null
  if cp -f "${CRED_ARCHIVE}" "${CRED_EXTERNAL_ARCHIVE}" 2> /dev/null; then
    chmod 600 "${CRED_EXTERNAL_ARCHIVE}" 2> /dev/null
    echo -e "    [ OK ] > External credential backup saved: ${CRED_EXTERNAL_ARCHIVE}"
  else
    echo -e "    [ WARN ] > Cannot save external credential backup to: ${CRED_EXTERNAL_ARCHIVE}"
  fi
}

function credRestore() {
  local source_archive timestamp path
  source_archive="$(credFindArchive)"

  [[ -n "${source_archive}" ]] || credDie "Credential backup not found in ${CRED_EXTERNAL_ARCHIVE} or ${CRED_ARCHIVE}"

  echo -e "    [ INFO ] > Restoring credentials from: ${source_archive}"

  credPassphrase 0
  credMakeTemp

  MYTERMUX_CRED_PASS="${CRED_PASS}" openssl enc -d "${CRED_CIPHER_ARGS[@]}" \
    -pass env:MYTERMUX_CRED_PASS \
    -in "${source_archive}" \
    -out "${CRED_TMP}/credentials.tar.gz" 2> /dev/null || credDie "Failed to decrypt backup (wrong passphrase or corrupted archive)."

  if tar -tzf "${CRED_TMP}/credentials.tar.gz" | grep -Eq '(^/|(^|/)\.\.(/|$))'; then
    credDie "Refusing to extract unsafe archive paths."
  fi

  timestamp="$(date +%Y.%m.%d-%H.%M.%S)"

  for path in "${CRED_PATHS[@]}"; do
    if [[ -e "${HOME}/${path}" || -L "${HOME}/${path}" ]]; then
      mv "${HOME}/${path}" "${HOME}/${path}.${timestamp}.backup" || credDie "Cannot back up existing ${path}."
    fi
  done

  tar -xzf "${CRED_TMP}/credentials.tar.gz" -C "${HOME}" || credDie "Failed to extract credentials."

  chmod 700 "${HOME}/.config/gh" "${HOME}/.config/opencode" "${HOME}/.local/share/opencode" "${HOME}/.local/state/opencode" 2> /dev/null
  for path in "${CRED_PATHS[@]}"; do
    [[ -f "${HOME}/${path}" ]] && chmod 600 "${HOME}/${path}"
  done

  echo -e "    [ OK ] > GitHub CLI and OpenCode credentials restored."
}

function credentialsRestore() {

  local source_archive
  source_archive="$(credFindArchive)"

  [[ -n "${source_archive}" ]] || return 0

  echo -e "\n‏‏‎‏‏‎ ‎ ‎‏‏‎  ‎🔐 Credential Backup\n"
  echo -e "    Encrypted GitHub CLI + OpenCode credentials found: ${source_archive}"
  echo -e "    Existing files will be backed up with a .backup suffix before restore.\n"

  read -r -p "    Restore credentials now? [y/N] " CRED_ANSWER

  case "${CRED_ANSWER}" in
    y|Y|yes|YES)
      credRestore
    ;;
    *)
      echo -e "    Credential restore skipped.\n"
    ;;
  esac

}

function credUsage() {
  echo "Usage: $0 {backup|restore}"
  echo ""
  echo "  backup   Encrypt current GitHub CLI + OpenCode credentials into credentials/credentials.tar.gz.enc"
  echo "           and copy it to ${CRED_EXTERNAL_DIR}/credentials.tar.gz.enc"
  echo "  restore  Prefer ${CRED_EXTERNAL_ARCHIVE} if present,"
  echo "           otherwise use the repo backup; existing files are backed up"
  echo ""
  echo "Passphrase: uses \$MYTERMUX_CRED_PASS, ~/.config/mytermux/credentials.pass, or prompts."
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  case "${1:-}" in
    backup)
      credBackup
    ;;
    restore)
      credRestore
    ;;
    *)
      credUsage
      exit 1
    ;;
  esac
fi
