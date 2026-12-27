#!/usr/bin/env bash

function utility() {

  mkdir -p "$PREFIX/share/fonts/TTF"
  cp "$HOME/.fonts/MesloLGS NF Regular.ttf" "$PREFIX/share/fonts/TTF/" 2> /dev/null

  chsh -s zsh

  if [[ -f $PREFIX/etc/motd ]]; then

    mkdir -p "$HOME/motd"
    mv $PREFIX/etc/motd $HOME/motd/motd.backup

  fi

}
