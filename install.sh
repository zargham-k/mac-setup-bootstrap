#!/usr/bin/env bash
#
# One-line setup for a new Mac:
#   bash -c "$(curl -fsSL https://raw.githubusercontent.com/zargham-k/mac-setup-bootstrap/main/install.sh)"
#
# Installs the Xcode Command Line Tools, Homebrew and the GitHub CLI, logs in to
# GitHub, clones the private zargham-k/mac-setup to ~/mac-setup and runs its
# install.sh. Environment variables are passed through to it.
set -euo pipefail

REPO="${MAC_SETUP_REPO:-zargham-k/mac-setup}"
DIR="${MAC_SETUP_DIR:-$HOME/mac-setup}"

say() { printf '\n\033[1m==> %s\033[0m\n' "$*"; }

[[ "$(uname -s)" == Darwin ]] || { echo "This only runs on macOS."; exit 1; }

# Homebrew's unattended installer needs sudo already unlocked: ask once, keep it alive.
say "Your Mac password (asked once)"
sudo -v
while true; do sudo -n true; sleep 60; kill -0 "$$" 2>/dev/null || exit; done 2>/dev/null &

say "Xcode Command Line Tools"
if ! xcode-select -p >/dev/null 2>&1; then
  xcode-select --install || true
  echo "    Click Install in the dialog and wait for it to finish..."
  until xcode-select -p >/dev/null 2>&1; do sleep 10; done
fi

say "Homebrew"
if [[ -x /opt/homebrew/bin/brew ]]; then BREW=/opt/homebrew/bin/brew
elif [[ -x /usr/local/bin/brew ]]; then BREW=/usr/local/bin/brew
else
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  if [[ -x /opt/homebrew/bin/brew ]]; then BREW=/opt/homebrew/bin/brew; else BREW=/usr/local/bin/brew; fi
fi
eval "$("$BREW" shellenv)"

say "GitHub"
command -v gh >/dev/null || brew install gh
if ! gh auth status >/dev/null 2>&1; then
  echo "    A browser window opens to log in to GitHub."
  gh auth login --hostname github.com --git-protocol https --web --scopes repo,admin:public_key
fi
gh auth setup-git

say "Getting $REPO"
if [[ -d "$DIR/.git" ]]; then
  git -C "$DIR" pull --ff-only || echo "    could not update $DIR, using it as is"
else
  gh repo clone "$REPO" "$DIR"
fi

exec bash "$DIR/install.sh" </dev/tty
