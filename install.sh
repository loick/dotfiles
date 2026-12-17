#!/bin/sh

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

# T3 Code — merge portable preferences, keeping accounts and machine state local.
t3_data="$HOME/.t3/userdata"
mkdir -p "$t3_data" || exit 1
for name in settings.json client-settings.json keybindings.json; do
  target="$t3_data/$name"
  temp=$(mktemp "$target.XXXXXX") || exit 1
  if [ -f "$target" ] && [ "$name" != keybindings.json ]; then
    jq -s '.[0] * .[1]' "$target" "t3/$name" > "$temp"
  else
    cp "t3/$name" "$temp"
  fi && mv "$temp" "$target" || { rm -f "$temp"; exit 1; }
done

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
