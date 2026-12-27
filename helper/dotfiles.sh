#!/usr/bin/env bash

BACKUP_DOTFILES=(
  .autostart .aliases
  .config .colorscheme
  .fonts .hushlogin .local .scripts
  .termux .tmux.conf
  .zshrc .oh-my-zsh
)

DOTFILES=(
  .autostart .aliases
  .config .colorscheme
  .fonts .hushlogin .local .scripts
  .termux .tmux.conf
  .zshrc
)

# Only these paths are owned by the installer. Everything else in
# ~/.config or ~/.local is left untouched (e.g. gh, opencode, flutter, share).
# Inside ~/.config/mytermux only repo-managed paths are backed up, so private
# files like secrets.zsh survive reinstalling.
CONFIG_ITEMS=(
  lf
  mpd
  mytermux/alert
  mytermux/colorscheme
  mytermux/fonts
  mytermux/secrets.zsh.example
  mytermux/zsh
  ncmpcpp
  neofetch
)

LOCAL_ITEMS=(
  bin/gitssh
  bin/ipconfig
  bin/macfinder
  bin/macfinder.php
  bin/music
  bin/rxfetch
  bin/ytdl
)


function dotFiles() {

  setCursor off

  echo -e "\n‏‏‎‏‏‎ ‎ ‎‏‏‎  ‎📦 Getting Information Dotfiles"
  sleep 2s

  echo -e "
    ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓
    ┃             Information Dotfiles              ┃
    ┣━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┫
    ┃        Folder Name            Folder Size     ┃
    ┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛"

  for DOTFILE in "${DOTFILES[@]}"; do

    FOLDER_SIZE=$(du -s -h $DOTFILE | awk '{print $1}')
    printf  "    ┃        ${COLOR_SUCCESS}%-12s${COLOR_BASED}              ${COLOR_WARNING}%5s${COLOR_BASED}        ┃\n" $DOTFILE $FOLDER_SIZE
    echo -e "    ┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛"

  done

  echo ""

}

function backupDotFiles() {

  echo -e "‏‏‎‏‏‎ ‎ ‎‏‏‎  ‎📦 Backup Dotfiles"
  echo -e ""
  sleep 2s

  TIMESTAMP=$(date +%Y.%m.%d-%H.%M.%S)

  for BACKUP_DOTFILE in "${BACKUP_DOTFILES[@]}"; do

    if [[ "${BACKUP_DOTFILE}" == ".config" || "${BACKUP_DOTFILE}" == ".local" ]]; then

      if [[ "${BACKUP_DOTFILE}" == ".config" ]]; then
        ITEMS=("${CONFIG_ITEMS[@]}")
      else
        ITEMS=("${LOCAL_ITEMS[@]}")
      fi

      for ITEM in "${ITEMS[@]}"; do

        TARGET="$HOME/${BACKUP_DOTFILE}/${ITEM}"

        start_animation "       Backup ${COLOR_WARNING}'${COLOR_SUCCESS}${BACKUP_DOTFILE}/${ITEM}${COLOR_WARNING}'${COLOR_BASED} ..."

        if [[ -e "${TARGET}" || -L "${TARGET}" ]]; then
          mv "${TARGET}" "${TARGET}.${TIMESTAMP}.backup"
        fi

        stop_animation $?

      done

    else

      TARGET="$HOME/${BACKUP_DOTFILE}"

      start_animation "       Backup ${COLOR_WARNING}'${COLOR_SUCCESS}${BACKUP_DOTFILE}${COLOR_WARNING}'${COLOR_BASED} ..."

      if [[ -e "${TARGET}" || -L "${TARGET}" ]]; then
        mv "${TARGET}" "${TARGET}.${TIMESTAMP}.backup"
      fi

      stop_animation $?

    fi

  done

  echo -e ""

}

function installDotFiles() {

  setCursor off

  echo -e "\n‏‏‎‏‏‎ ‎ ‎‏‏‎  ‎📦 Installing Dotfiles\n"

  for DOTFILE in "${DOTFILES[@]}"; do

    if [ "${DOTFILE}" == ".termux" ]; then

      start_animation "       Installing ${COLOR_WARNING}'${COLOR_SUCCESS}${DOTFILE}${COLOR_WARNING}'${COLOR_BASED} ..."
      cp -R $DOTFILE $HOME

      if [[ -d $HOME/$DOTFILE || -f $HOME/$DOTFILE ]]; then

        termux-reload-settings
        stop_animation $? || exit 1

      else

        stop_animation $?

      fi

    else

      start_animation "       Installing ${COLOR_WARNING}'${COLOR_SUCCESS}${DOTFILE}${COLOR_WARNING}'${COLOR_BASED} ..."
      cp -R $DOTFILE $HOME

      if [[ -d $HOME/$DOTFILE || -f $HOME/$DOTFILE ]]; then

        stop_animation $? || exit 1

      else

        stop_animation $?

      fi

    fi

  done

  echo -e ""

  setCursor on

}
