#!/bin/bash
set -e

if pgrep -s 0 '^sudo$' > /dev/null ; then
    echo "Do not run this script with sudo"
    exit 0;
fi

repo_dir="$HOME/projects/dotfiles"

# TODO: make laptop variant of different settings

function pacman-install () {
# Update mirrors
sudo pacman -Syu
# Install packages from package_list.txt
sudo pacman -S `cat $repo_dir/package_list.txt` --needed
}

function enable-bluetooth () {
# enable bluetooth always 
sudo systemctl enable bluetooth
sudo systemctl start bluetooth
}

function yay-install () {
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
}

function setup-git () {

# checkout nvim which is a submodule
git submodule init
git submodule update
git config --global push.autoSetupRemote 1
}


# Run gnu stow to update config files
function do-sync-script () 
{
	  echo "syncing dotfiles"
	stow --adopt -t "$HOME" */
}

function do-stow () {
# Checking if hyprland directory is already a symlink, if not we need to remove the dir, but hyprland always regenerates, so we'll briefly kill the session
need_restart=0
if [[ -L "$HOME/.config/hypr" ]]; then
  need_restart=0
else
  need_restart=1
fi

if [[ "$need_restart" -eq 1 ]]; then
  read -r -p "Hyprland, needs restarting for applying symlink, restart Hyprland to apply? [y/N] " ans
  ans="${ans,,}"  # to lowercase
  if [[ "$ans" == "y" || "$ans" == "yes" ]]; then
	  export repo_dir
	  export -f do-sync-script
	  tmp_script="$(mktemp /tmp/hypr-restart.XXXXXXX.sh)"
	  cat >"$tmp_script" <<'ENDSCRIPT'
	  set -euo pipefail
	  set -x
	  echo "Shutting down Hyprland"
    		hyprctl dispatch exit 2>/dev/null || pkill -x hyprland || true
		while pgrep -x hyprland >/dev/null; do sleep 0.1; done
  out="$(stow -n -v --adopt -t "$HOME" */ 2>&1 || true)"

  mapfile -t conflicts < <(
    printf '%s\n' "$out" |
      awk -F': ' '/existing target is not owned by stow:/ { print $2 }' |
      sed "s#^#${HOME}/#"
  )

	echo "DEBUG repo_dir=[$repo_dir]"
printf '%s\n' "${conflicts[@]}"

  # Delete existing directories/files
  for p in "${conflicts[@]}"; do
	  echo "removing conflicted dir [$p]"
    # temporary [[ -e "$p" ]] || continue
    # if we want to check for symlinks [[ -L "$p" ]] && continue
    rm -rf -- "$p"
  done

	do-sync-script
ENDSCRIPT
nohup bash "$tmp_script" >>/tmp/hypr-restart.log 2>&1 & disown

  else
    do-sync-script
  fi
else
  # Already a symlink => likely already managed; just sync.
	do-sync-script
fi
 }

pacman-install
yay-install
enable-bluetooth
do-stow

