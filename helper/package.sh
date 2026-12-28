#!/usr/bin/env bash

PACKAGES=(
  bat bc curl clang eza fzf git imagemagick
  inotify-tools lf make mpd mpc ncurses-utils neofetch neovim
  openssh termux-api tmux zsh
)

# Extra tools used by this configuration. These are selectable during install
# so the installer does not force optional packages onto every device.
OPTIONAL_PACKAGES=(
  cloudflared
  ffmpeg
  gping
  nodejs
  opencode
  python
  sshpass
)

OPTIONAL_DESCRIPTIONS=(
  "Cloudflare Tunnel client (dolls SSH alias)"
  "Video converter (convi alias)"
  "Ping with graph (gp alias)"
  "JavaScript runtime (repocek alias)"
  "AI coding agent (installs bun, ripgrep)"
  "Python runtime (speedtest, ubl-go)"
  "SSH password helper (loc, tal, dolls)"
)

function isPackageInstalled() {

  pkg list-installed "$1" 2> /dev/null | grep -q "^$1/"

}

function packages() {

  setCursor off

  KB_DOWNLOAD_SIZE=0
  MB_DOWNLOAD_SIZE=0

  KB_INSTALLED_SIZE=0
  MB_INSTALLED_SIZE=0

  echo -e "‏‏‎‏‏‎ ‎ ‎‏‏‎  ‎📦 Getting Information Packages"

  echo -e "
    ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓
    ┃                                 Information Packages                                ┃
    ┣━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┫
    ┃      Package Name              Version             Download           Installed     ┃
    ┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛"

  for PACKAGE in "${PACKAGES[@]}"; do

    PACKAGE_NAME=$(apt show $PACKAGE 2> /dev/null | grep Package: | awk '{print $2}')
    VERSION=$(apt show $PACKAGE 2> /dev/null | grep Version: | awk '{print $2}')

    DOWNLOAD_SIZE=$(apt show $PACKAGE 2> /dev/null | grep Download-Size: | awk '{print $2}')
    INSTALLED_SIZE=$(apt show $PACKAGE 2> /dev/null | grep Installed-Size: | awk '{print $2}')

    UNIT_DOWNLOAD_SIZE=$(apt show $PACKAGE 2> /dev/null | grep Download-Size: | awk '{print $3}')
    UNIT_INSTALLED_SIZE=$(apt show $PACKAGE 2> /dev/null | grep Installed-Size: | awk '{print $3}')

    printf  "    ┃      ${COLOR_SUCCESS}%-13s${COLOR_BASED}          ${COLOR_WARNING}%10s${COLOR_BASED}              ${COLOR_WARNING}%-4s${COLOR_BASED} %-2s             ${COLOR_WARNING}%-4s${COLOR_BASED} %-2s     ┃\n" $PACKAGE_NAME $VERSION ${DOWNLOAD_SIZE} "${UNIT_DOWNLOAD_SIZE}" ${INSTALLED_SIZE} "${UNIT_INSTALLED_SIZE}"
    echo -e "    ┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛"

    if [[ "${UNIT_DOWNLOAD_SIZE}" == "kB" && "${UNIT_INSTALLED_SIZE}" == "MB" ]]; then

      KB_DOWNLOAD_SIZE=$(echo "${KB_DOWNLOAD_SIZE} + ${DOWNLOAD_SIZE} / 1024" | bc -l | xargs -i printf "%'.1f" {})
      MB_INSTALLED_SIZE=$(echo "${MB_INSTALLED_SIZE} + ${INSTALLED_SIZE}" | bc -l | xargs -i printf "%'.1f" {})

    elif [[ "${UNIT_DOWNLOAD_SIZE}" == "MB" && "${UNIT_INSTALLED_SIZE}" == "kB" ]]; then

      MB_DOWNLOAD_SIZE=$(echo "${MB_DOWNLOAD_SIZE} + ${DOWNLOAD_SIZE}" | bc -l | xargs -i printf "%'.1f" {})
      KB_INSTALLED_SIZE=$(echo "${KB_INSTALLED_SIZE} + ${INSTALLED_SIZE} / 1024" | bc -l | xargs -i printf "%'.1f" {})

    elif [[ "${UNIT_DOWNLOAD_SIZE}" == "kB" && "${UNIT_INSTALLED_SIZE}" == "kB" ]]; then

      KB_DOWNLOAD_SIZE=$(echo "${KB_DOWNLOAD_SIZE} + ${DOWNLOAD_SIZE} / 1024" | bc -l | xargs -i printf "%'.1f" {})
      KB_INSTALLED_SIZE=$(echo "${KB_INSTALLED_SIZE} + ${INSTALLED_SIZE} / 1024" | bc -l | xargs -i printf "%'.1f" {})

    elif [[ "${UNIT_DOWNLOAD_SIZE}" == "MB" && "${UNIT_INSTALLED_SIZE}" == "MB" ]]; then

      MB_DOWNLOAD_SIZE=$(echo "${MB_DOWNLOAD_SIZE} + ${DOWNLOAD_SIZE}" | bc -l | xargs -i printf "%'.1f" {})
      MB_INSTALLED_SIZE=$(echo "${MB_INSTALLED_SIZE} + ${INSTALLED_SIZE}" | bc -l | xargs -i printf "%'.1f" {})

    fi

  done

  TOTAL_DOWNLOAD_SIZE=$(echo "${KB_DOWNLOAD_SIZE} + ${MB_DOWNLOAD_SIZE}" | bc -l | xargs -i printf "%'.1f" {})
  TOTAL_INSTALLED_SIZE=$(echo "${KB_INSTALLED_SIZE} + ${MB_INSTALLED_SIZE}" | bc -l | xargs -i printf "%'.1f" {})

  printf    "    ┃     [ ${COLOR_WARNING}%5s${COLOR_BASED} ]  ─────────────────────────────────> ${COLOR_WARNING}%6s${COLOR_BASED} %-2s           ${COLOR_WARNING}%6s${COLOR_BASED} %-2s     ┃" "TOTAL" ${TOTAL_DOWNLOAD_SIZE} "MB" ${TOTAL_INSTALLED_SIZE} "MB"
  echo -e "\n    ┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛"

  echo ""

}

function installPackageList() {

  setCursor off

  for PACKAGE in "$@"; do

    start_animation "       Installing ${COLOR_WARNING}'${COLOR_SUCCESS}${PACKAGE}${COLOR_WARNING}'${COLOR_BASED} ..."

    pkg i -y "$PACKAGE" &>/dev/null
    THIS_PACKAGE=$(pkg list-installed "$PACKAGE" 2> /dev/null | tail -n 1)
    CHECK_PACKAGE=${THIS_PACKAGE%/*}

    if [[ $CHECK_PACKAGE == "$PACKAGE" ]]; then

      stop_animation 0 || exit 1

    else

      stop_animation 1

    fi

  done

}

function installAwesomeshot() {

  if command -v awesomeshot &> /dev/null; then
    return 0
  fi

  local temp_base temp_dir prefix
  temp_base="${TMPDIR:-${PREFIX:-/tmp}/tmp}"
  prefix="${PREFIX:-/data/data/com.termux/files/usr}"

  mkdir -p "${temp_base}" 2> /dev/null
  temp_dir="$(mktemp -d "${temp_base}/mytermux-awesomeshot.XXXXXX" 2> /dev/null)" \
    || temp_dir="$(mktemp -d)" \
    || {
      stat "ERROR" "Danger" "Cannot create temporary directory for awesomeshot.\n"
      return 1
    }

  start_animation "       Installing ${COLOR_WARNING}'${COLOR_SUCCESS}awesomeshot${COLOR_WARNING}'${COLOR_BASED} ..."

  # awesomeshot is not available in the Termux repository, so install it from
  # the termux branch of its GitHub source. Remove any old library directory so
  # make's `cp -R lib .../lib/awesomeshot` does not nest it on reinstall.
  if git clone --depth 1 --branch termux https://github.com/Awesomesh0t/awesomeshot.git "${temp_dir}/awesomeshot" &> /dev/null \
    && rm -rf "${prefix}/lib/awesomeshot" \
    && make -C "${temp_dir}/awesomeshot" install &> /dev/null \
    && command -v awesomeshot &> /dev/null; then

    stop_animation 0

  else

    stop_animation 1

  fi

  rm -rf "${temp_dir}"

}

function installPackages() {

  echo -e "\n‏‏‎‏‏‎ ‎ ‎‏‏‎  ‎📦 Downloading Packages\n"

  installPackageList "${PACKAGES[@]}"
  installAwesomeshot

  setCursor on

}

function optionalPackages() {

  setCursor on

  echo -e "\n‏‏‎‏‏‎ ‎ ‎‏‏‎  ‎📦 Optional Packages\n"
  echo -e "    Extra tools used by this configuration. Choose only what you need.\n"

  for i in "${!OPTIONAL_PACKAGES[@]}"; do

    PACKAGE="${OPTIONAL_PACKAGES[$i]}"
    DESCRIPTION="${OPTIONAL_DESCRIPTIONS[$i]}"

    if isPackageInstalled "$PACKAGE"; then
      STATUS="${COLOR_SUCCESS}installed${COLOR_BASED}"
    else
      STATUS="${COLOR_WARNING}not installed${COLOR_BASED}"
    fi

    printf "    [${COLOR_WARNING}%2d${COLOR_BASED}] ${COLOR_SUCCESS}%-14s${COLOR_BASED} %-40s %b\n" "$((i + 1))" "$PACKAGE" "$DESCRIPTION" "$STATUS"

  done

  echo -e "\n    Enter numbers separated by space (e.g. ${COLOR_SUCCESS}1 3 5${COLOR_BASED}),"
  echo -e "    type ${COLOR_SUCCESS}all${COLOR_BASED} for everything, or press ${COLOR_SUCCESS}Enter${COLOR_BASED} to skip.\n"

  SELECTED_PACKAGES=()

  while :; do

    read -r -p "    Select optional packages: " OPTIONAL_CHOICE

    SELECTED_PACKAGES=()

    # Empty input = skip optional packages
    if [[ -z "${OPTIONAL_CHOICE// /}" ]]; then
      break
    fi

    if [[ "${OPTIONAL_CHOICE,,}" == "all" || "${OPTIONAL_CHOICE,,}" == "a" ]]; then
      SELECTED_PACKAGES=("${OPTIONAL_PACKAGES[@]}")
      break
    fi

    VALID=1

    for TOKEN in ${OPTIONAL_CHOICE//,/ }; do

      CHOICE_PACKAGE=""

      if [[ "$TOKEN" =~ ^[0-9]+$ ]]; then

        if (( TOKEN >= 1 && TOKEN <= ${#OPTIONAL_PACKAGES[@]} )); then
          CHOICE_PACKAGE="${OPTIONAL_PACKAGES[$((TOKEN - 1))]}"
        else
          VALID=0
        fi

      else

        for i in "${!OPTIONAL_PACKAGES[@]}"; do
          if [[ "${OPTIONAL_PACKAGES[$i]}" == "$TOKEN" ]]; then
            CHOICE_PACKAGE="${OPTIONAL_PACKAGES[$i]}"
            break
          fi
        done

        [[ -n "$CHOICE_PACKAGE" ]] || VALID=0

      fi

      if [[ -n "$CHOICE_PACKAGE" && " ${SELECTED_PACKAGES[*]} " != *" ${CHOICE_PACKAGE} "* ]]; then
        SELECTED_PACKAGES+=("$CHOICE_PACKAGE")
      fi

    done

    if (( VALID )); then
      break
    fi

    stat "ERROR" "Danger" "Invalid selection '${COLOR_DANGER}${OPTIONAL_CHOICE}${COLOR_BASED}', use numbers 1-${#OPTIONAL_PACKAGES[@]} or 'all'.\n"

  done

  if (( ${#SELECTED_PACKAGES[@]} == 0 )); then
    stat "INFO" "Warning" "Optional packages skipped."
    echo ""
    return 0
  fi

  TO_INSTALL=()

  for PACKAGE in "${SELECTED_PACKAGES[@]}"; do

    if isPackageInstalled "$PACKAGE"; then
      stat "RESULT" "Success" "'${COLOR_SUCCESS}${PACKAGE}${COLOR_BASED}' already installed"
    else
      TO_INSTALL+=("$PACKAGE")
    fi

  done

  if (( ${#TO_INSTALL[@]} > 0 )); then
    echo -e "\n‏‏‎‏‏‎ ‎ ‎‏‏‎  ‎📦 Installing Optional Packages\n"
    installPackageList "${TO_INSTALL[@]}"
  fi

  setCursor on
  echo ""

}
