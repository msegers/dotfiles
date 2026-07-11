#!/bin/bash
set -e

if pgrep -s 0 '^sudo$' > /dev/null ; then
    echo "Do not run this script with sudo"
    exit 0;
fi

repo_dir="$HOME/projects/dotfiles"

# TODO: make laptop variant of different settings

# Update mirrors
sudo pacman -Syu
# Install packages from package_list.txt
sudo pacman -S `cat $repo_dir/package_list.txt` --needed

# enable bluetooth always 
sudo systemctl enable bluetooth
sudo systemctl start bluetooth

# install yay and create projects folder if the folder isn't there yet
if [ ! -d "$HOME/projects/yay-bin" ]; then
  cd "$HOME/projects"
  git clone https://aur.archlinux.org/yay-bin.git
  cd yay-bin
  makepkg -si
  cd "$repo_dir" 
fi

# Set default options for yay
yay --save --answerdiff None --answerclean None --removemake

# install AUR packages
yay -S `cat $repo_dir/yay_package_list.txt` --needed

# Check if bashrc is extending the bash-extend file
if grep -Fxq "source $repo_dir/bash-extend" ~/.bashrc
then
  echo 'bash extend already sourced';
else 
  sed -i '/^PS1=/d' "$HOME/.bashrc"
  echo "source ~/projects/dotfiles/bash-extend" >> ~/.bashrc 
  # load the actual config in this terminal window
  . "$repo_dir/bash-extend"
fi

# checkout nvim which is a submodule
git submodule init
git submodule update
git config --global push.autoSetupRemote 1

# Run gnu stow to update config files

stow --adopt -d "$repo_dir" -t ~ .
git restore
