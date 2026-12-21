#!/bin/sh

# Permanent links must survive removal of a temporary worktree.
cd "$(dirname "$0")" || exit 1
common=$(git rev-parse --path-format=absolute --git-common-dir) || exit 1
if [ "$common" != "$(pwd -P)/.git" ]; then
  echo "Run the installer from the primary checkout at ${common%/.git}" >&2
  exit 1
fi

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Env
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

if [ -f "$(pwd)/.env" ]; then
  set -a
  . "$(pwd)/.env"
  set +a
  echo "✔ .env loaded"
else
  echo "⚠ No .env file found — copy .env.example to .env and fill in your values"
fi

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# ZSH
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

ln -Fs "$(pwd)/zsh/.zshrc" ~/.zshrc
ln -Fs "$(pwd)/zsh/.zshenv" ~/.zshenv

mkdir -p ~/.config/zsh
ln -Fs "$(pwd)/zsh/aliases.zsh" ~/.config/zsh/aliases.zsh
ln -Fs "$(pwd)/zsh/env.zsh"     ~/.config/zsh/env.zsh

if [ ! -d ~/.config/zsh/plugins/zsh-shift-select ]; then
  git clone https://github.com/jirutka/zsh-shift-select ~/.config/zsh/plugins/zsh-shift-select
  echo "✔ zsh-shift-select plugin installed"
fi

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Git
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

mkdir -p ~/.config/git
ln -Fs "$(pwd)/git/.gitconfig"      ~/.gitconfig
ln -Fs "$(pwd)/git/.gitignore"      ~/.config/git/.gitignore
ln -Fs "$(pwd)/git/.git-commit.tpl" ~/.config/git/.git-commit.tpl
ln -Fs "$(pwd)/git/.gitaliases"     ~/.config/git/.gitaliases

if [ -n "$GIT_USER_NAME" ] && [ -n "$GIT_USER_EMAIL" ]; then
  printf '[user]\n  name = %s\n  email = %s\n' "$GIT_USER_NAME" "$GIT_USER_EMAIL" > ~/.config/git/user.gitconfig
  echo "✔ Git user configured ($GIT_USER_NAME <$GIT_USER_EMAIL>)"
else
  echo "⚠ GIT_USER_NAME or GIT_USER_EMAIL not set — skipping git user config"
fi

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Brew
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

if ! [ -x "$(command -v brew)" ]; then
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  echo >> $(pwd)/.zprofile
  echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> $(pwd)/.zprofile
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# Homebrew 6 refuses formulae/casks from untrusted third-party taps during a
# non-interactive bundle run; trust every tap the Brewfile declares first.
grep '^tap "' "$(pwd)/Brewfile" | sed 's/^tap "//; s/".*//' | while read -r tap; do
  brew tap "$tap" >/dev/null 2>&1 && brew trust --tap "$tap"
done

# Casks pinned to a specific version live in casks/; serve them from a local tap.
brew tap-new --no-git loki/local >/dev/null 2>&1 || true
mkdir -p "$(brew --repository loki/local)/Casks"
cp "$(pwd)"/casks/*.rb "$(brew --repository loki/local)/Casks/"
brew trust --tap loki/local

brew bundle install --file "$(pwd)/Brewfile"
brew update
brew upgrade

# Capacitor plugins request a Java 21 toolchain even when Android Studio ships a newer JDK.
mise install java@temurin-21 || exit 1

# Android Gradle Plugin 9.4 defaults to Build Tools 36 even for API 37.
android --no-metrics --sdk="${ANDROID_HOME:-$HOME/Library/Android/sdk}" sdk install \
  platform-tools platforms/android-37.0 build-tools/36.0.0 || exit 1

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Applications
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

gh config set git_protocol ssh
gh config set editor "zed --wait"
echo "✔ gh configured"

mkdir -p ~/.config
ln -Fs "$(pwd)/starship/starship.toml" ~/.config/starship.toml
echo "✔ Starship config linked"

mkdir -p ~/.config/ghostty
ln -Fs "$(pwd)/ghostty/config" ~/.config/ghostty/config
echo "✔ Ghostty config linked"

# Zed
mkdir -p ~/.config/zed
ln -Fs "$(pwd)/zed/settings.json" ~/.config/zed/settings.json
ln -Fs "$(pwd)/zed/keymap.json"   ~/.config/zed/keymap.json
echo "✔ Zed config linked"

if [ -n "$CLEANSHOT_ACTIVATION_KEY" ]; then
  sed -e "s|__HOME__|$HOME|g" -e "s|__CLEANSHOT_ACTIVATION_KEY__|$CLEANSHOT_ACTIVATION_KEY|g" "$(pwd)/cleanshot/config.xml" | plutil -convert binary1 -o ~/Library/Preferences/pl.maketheweb.cleanshotx.plist -
  echo "✔ CleanShot config restored"
else
  echo "⚠ CLEANSHOT_ACTIVATION_KEY not set — skipping CleanShot config"
fi

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Orca
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Settings live in Orca's SQLite profile, not a file: they are merged in, not
# linked. Save changes back with `python3 orca/orca.py export`.
python3 "$(pwd)/orca/orca.py" import

# T3 Code writes directly to these files. Review local provider data before committing.
sh t3/setup-filter.sh || exit 1
t3_data="$HOME/.t3/userdata"
mkdir -p "$t3_data" || exit 1
t3_backup=
for name in settings.json client-settings.json keybindings.json; do
  source_file="$(pwd)/t3/$name"
  target="$t3_data/$name"
  [ -f "$source_file" ] || exit 1
  if [ -L "$target" ] && [ "$(readlink "$target")" = "$source_file" ]; then
    continue
  fi
  if [ -e "$target" ] || [ -L "$target" ]; then
    [ -f "$target" ] || [ -L "$target" ] || exit 1
    if [ -z "$t3_backup" ]; then
      t3_backup=$(mktemp -d "$HOME/.t3/backup.XXXXXX") || exit 1
    fi
    cp -Pp "$target" "$t3_backup/$name" || exit 1
    # Keep local settings absent from the repository during the first migration.
    if [ -f "$target" ] && [ "$name" != keybindings.json ]; then
      temp=$(mktemp "$t3_backup/merged.XXXXXX") || exit 1
      jq -s '.[0] * .[1]' "$target" "$source_file" > "$temp" &&
        mv "$temp" "$source_file" || exit 1
    fi
  fi
  ln -sfn "$source_file" "$target" || exit 1
done
echo "✔ T3 Code config linked"

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Raycast
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Raycast has no CLI to install Store extensions: the deeplink opens each
# extension's Store page and the Install click stays manual. Already-installed
# extensions are detected by their package name and skipped.
grep -v '^#' "$(pwd)/raycast_extensions" | while read -r ext; do
  [ -n "$ext" ] || continue
  name="${ext#*/}"
  if grep -qs "\"name\": *\"$name\"" ~/.config/raycast/extensions/*/package.json; then
    echo "✔ Raycast extension $ext already installed"
  else
    open "raycast://extensions/$ext"
    echo "→ Raycast: click Install on the $ext page"
  fi
done

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# LinearMouse
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

mkdir -p ~/.config/linearmouse
ln -Fs "$(pwd)/linearmouse/linearmouse.json" ~/.config/linearmouse/linearmouse.json


# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# # MacOS Settings
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

sh "$(pwd)/mac/install.sh"
