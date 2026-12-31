#!/usr/bin/env bash

# Set custom rxfetch values. Empty input resets the selected field to the
# value read from the actual device.
# Usage: deviceinfo.sh {phone|os|email|kernel}

RXFETCH_CONFIG="${RXFETCH_CONFIG:-${HOME}/.config/mytermux/rxfetch.conf}"

function fail() {
  echo "Error: $*" >&2
  exit 1
}

function loadConfig() {
  RXFETCH_PHONE=""
  RXFETCH_OS=""
  RXFETCH_EMAIL=""
  RXFETCH_KERNEL=""

  if [ -f "${RXFETCH_CONFIG}" ]; then
    # shellcheck source=/dev/null
    source "${RXFETCH_CONFIG}"
  fi
}

function saveConfig() {
  local dir tmp
  dir="$(dirname "${RXFETCH_CONFIG}")"

  mkdir -p "${dir}" || fail "Cannot create ${dir}"
  tmp="$(mktemp "${dir}/rxfetch.conf.XXXXXX")" || fail "Cannot create temporary config file"

  {
    echo "# Custom rxfetch overrides (managed by setdevice* commands)."
    echo "# Empty or missing values fall back to the actual device."
    printf 'RXFETCH_PHONE=%q\n' "${RXFETCH_PHONE:-}"
    printf 'RXFETCH_OS=%q\n' "${RXFETCH_OS:-}"
    printf 'RXFETCH_EMAIL=%q\n' "${RXFETCH_EMAIL:-}"
    printf 'RXFETCH_KERNEL=%q\n' "${RXFETCH_KERNEL:-}"
  } > "${tmp}" || { rm -f "${tmp}"; fail "Cannot write ${RXFETCH_CONFIG}"; }

  chmod 600 "${tmp}" 2>/dev/null
  mv -f "${tmp}" "${RXFETCH_CONFIG}" || { rm -f "${tmp}"; fail "Cannot save ${RXFETCH_CONFIG}"; }
}

function currentPhone() {
  local market_name model_name brand
  market_name="$(getprop ro.product.marketname 2>/dev/null)"
  model_name="$(getprop ro.product.model 2>/dev/null)"
  brand="$(getprop ro.product.brand 2>/dev/null)"
  if [ -n "${market_name}" ]; then
    printf '%s' "${market_name}"
  elif [ -n "${model_name}" ] && [ -n "${brand}" ]; then
    case "${model_name}" in
      "${brand}"*) printf '%s' "${model_name}" ;;
      *) printf '%s %s' "${brand}" "${model_name}" ;;
    esac
  elif [ -n "${model_name}" ]; then
    printf '%s' "${model_name}"
  else
    printf '%s' "${brand:-Unknown Device}"
  fi
}

function setPhone() {
  local value
  read -r -p "Phone name (empty = device default: $(currentPhone)): " value
  loadConfig
  RXFETCH_PHONE="${value}"
  saveConfig
  if [ -n "${value}" ]; then
    echo "rxfetch phone set to: ${value}"
  else
    echo "rxfetch phone reset to device default: $(currentPhone)"
  fi
}

function setOs() {
  local value version default_os
  version="$(getprop ro.build.version.release 2>/dev/null)"
  default_os="Android ${version:-unknown}"
  read -r -p "OS name (empty = device default: ${default_os}): " value
  loadConfig
  RXFETCH_OS="${value}"
  saveConfig
  if [ -n "${value}" ]; then
    echo "rxfetch OS set to: ${value}"
  else
    echo "rxfetch OS reset to device default: ${default_os}"
  fi
}

function setEmail() {
  local email user domain default_email
  default_email="$(git config --global user.email 2>/dev/null)"
  [ -n "${default_email}" ] || default_email="${USER:-user}@localhost"

  while :; do
    read -r -p "Email (user@domain, empty = reset to: ${default_email}): " email
    if [ -z "${email}" ]; then
      loadConfig
      RXFETCH_EMAIL=""
      saveConfig
      echo "rxfetch email reset to default: ${default_email}"
      return 0
    fi

    if [[ "${email}" =~ ^([^@[:space:]]+)@([^@[:space:]]+)$ ]]; then
      user="${BASH_REMATCH[1]}"
      domain="${BASH_REMATCH[2]}"
      loadConfig
      RXFETCH_EMAIL="${email}"
      saveConfig
      echo "rxfetch email set to: ${user}@${domain}"
      return 0
    fi

    echo "Invalid email, use format user@domain"
  done
}

function setKernel() {
  local value actual_kernel
  actual_kernel="$(uname -r 2>/dev/null)"
  read -r -p "Kernel (empty = device default: ${actual_kernel}): " value
  loadConfig
  RXFETCH_KERNEL="${value}"
  saveConfig
  if [ -n "${value}" ]; then
    echo "rxfetch kernel set to: ${value}"
  else
    echo "rxfetch kernel reset to device default: ${actual_kernel}"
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
