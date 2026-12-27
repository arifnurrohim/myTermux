#!/usr/bin/env bash

# Update device info shown by rxfetch.
# Usage: deviceinfo.sh {phone|os|email|kernel}

RXFETCH_FILE="${RXFETCH_FILE:-${HOME}/.local/bin/rxfetch}"

function fail() {
  echo "Error: $*" >&2
  exit 1
}

[[ -f "${RXFETCH_FILE}" ]] || fail "rxfetch not found: ${RXFETCH_FILE}"

function escapeSed() {
  printf '%s' "$1" | sed -e 's/[\\&|]/\\&/g'
}

function replaceLine() {
  local pattern="$1"
  local replacement="$2"

  grep -qE "^[[:space:]]*${pattern}=" "${RXFETCH_FILE}" || fail "Pattern '${pattern}=' not found in ${RXFETCH_FILE}"

  local escaped
  escaped="$(escapeSed "${replacement}")"
  sed -i -E "s|^[[:space:]]*${pattern}=.*|  ${pattern}=\"${escaped}\"|" "${RXFETCH_FILE}"
}

function setPhone() {
  local value
  read -r -p "Phone name (e.g. POCO F6): " value
  [[ -n "${value}" ]] || { echo "Cancelled."; return 1; }
  replaceLine "model" "${value}"
  echo "rxfetch phone set to: ${value}"
}

function setOs() {
  local value
  read -r -p "OS name (e.g. Android 16): " value
  [[ -n "${value}" ]] || { echo "Cancelled."; return 1; }
  replaceLine "os" "${value}"
  echo "rxfetch OS set to: ${value}"
}

function setEmail() {
  local email user domain
  while :; do
    read -r -p "Email (user@domain, empty to cancel): " email
    [[ -n "${email}" ]] || { echo "Cancelled."; return 1; }

    if [[ "${email}" =~ ^([^@[:space:]]+)@([^@[:space:]]+)$ ]]; then
      user="${BASH_REMATCH[1]}"
      domain="${BASH_REMATCH[2]}"
      replaceLine "codename" "${user}"
      replaceLine "client_base" "${domain}"
      echo "rxfetch email set to: ${user}@${domain}"
      return 0
    fi

    echo "Invalid email, use format user@domain"
  done
}

function setKernel() {
  local value
  read -r -p "Kernel (empty = actual device kernel): " value

  if [[ -z "${value}" ]]; then
    value='$(uname -r 2>/dev/null)'
    replaceLine "kernel" "${value}"
    echo "rxfetch kernel set to actual device kernel: $(uname -r 2>/dev/null)"
  else
    replaceLine "kernel" "${value}"
    echo "rxfetch kernel set to: ${value}"
  fi
}

case "${1:-}" in
  phone)
    setPhone
  ;;
  os)
    setOs
  ;;
  email)
    setEmail
  ;;
  kernel)
    setKernel
  ;;
  *)
    echo "Usage: $0 {phone|os|email|kernel}" >&2
    exit 1
  ;;
esac
