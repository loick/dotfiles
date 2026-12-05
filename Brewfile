tap "stablyai/orca"

brew "bat"
brew "scc"
brew "git-delta"
brew "gh"
brew "jq"
brew "ripgrep"
brew "mise"
brew "starship"
brew "zoxide"
brew "zsh-autosuggestions"
brew "eza"
brew "rtk"
brew "mole"
brew "ollama"

# Applications
cask "google-chrome"
cask "thebrowsercompany-dia"
cask "transmission"
cask "vlc"
cask "font-fira-code-nerd-font"
# Self-updates via its own updater, so Homebrew's recorded version drifts behind
# the app on disk and a plain upgrade aborts on the existing bundle; force overwrites it.
# Pinned to 4.8.11 via casks/cleanshot.rb.
cask "loki/local/cleanshot", args: { force: true }
cask "shottr"
cask "superwhisper"
cask "linearmouse"
cask "ghostty"
# Mesh VPN; the GUI app cask is "tailscale-app" ("tailscale" is a CLI-only formula)
cask "tailscale-app"
cask "notion"
cask "raycast"
cask "slack"
cask "spotify"
cask "zed"
cask "grok-build-app"
cask "claude-code"
cask "claude"
cask "appcleaner"
cask "discord"
# Client natif macOS ; "telegram-desktop" est la variante Qt, moins intégrée.
cask "telegram"
cask "figma"
cask "linear"
cask "beekeeper-studio"
# Container runtime; the cask was renamed from "docker" to "docker-desktop"
cask "docker-desktop"
cask "calibre"
# OpenAI's terminal coding agent (shadowed by the zsh alias to ChatGPT.app's own codex)
cask "codex"
cask "codexbar"
# Fix light & sound management with Mac + external monitor
cask "displaybuddy"
cask "plex-media-server"
cask "anki"
# Agent Development Environment; core "orca" is an unrelated deprecated cask, hence the fully-qualified tap path
cask "stablyai/orca/orca"
