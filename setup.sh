#!/bin/bash
set -e

# This should be ran from a clean arch install, when nothing is yet installed

if pgrep -s 0 '^sudo$' > /dev/null ; then
    echo "Do not run this script with sudo"
    exit 1;
fi

if [ "$(find "$PWD" -name ".git")" ]; then 
  echo "The repository is checked out, just run \"install-packages.sh\" instead." 
  exit 1;
fi

echo 'Switching to home dir' 
cd "$HOME" 

# Ensure pacman repo's are synced
echo 'Updating pacman and installing git'
sudo pacman -Sy
sudo pacman -S --needed git

echo 'Creating projects dir and checking out dotfiles dir'
mkdir -p projects/
cd "$HOME/projects"
git clone "https://github.com/msegers/dotfiles"
cd "$HOME/projects/dotfiles"


