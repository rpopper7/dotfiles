# dotfiles

My macOS terminal & dev dotfiles.

## Setup (new Mac)

1. **[Homebrew](https://brew.sh/)** (also installs Apple's Command Line Tools, including git).
   When it finishes, run only this, and skip the other commands it suggests (they edit `.zprofile`,
   which step 5 replaces):
   ```sh
   eval "$(/opt/homebrew/bin/brew shellenv)"
   ```
   It lets this terminal find `brew`. From step 5 on, `.zprofile` does this for every new terminal.
2. **[1Password](https://1password.com/downloads/mac/):** sign in and turn on Settings → Developer →
   **Use the SSH agent**. Git signing and SSH both depend on it.
3. **Clone over HTTPS** (SSH isn't set up until step 6):
   ```sh
   git clone https://github.com/rpopper7/dotfiles.git ~/dotfiles
   cd ~/dotfiles
   ```
4. **Install everything in the Brewfile:** `brew bundle`. To check, `brew bundle check` should say
   "The Brewfile's dependencies are satisfied."
5. **Link the dotfiles:**
   ```sh
   stow -n -v .   # dry run: lists files in ~ that would conflict
   ```
   Move any conflicting files aside (e.g. `mv ~/.zprofile ~/.zprofile.bak`), then run `stow .` and
   **open a new terminal**. To check, `ls -la ~/.zshrc` should end in `-> dotfiles/.zshrc`.
6. **Switch the repo to SSH** and sign in to GitHub:
   ```sh
   git remote set-url origin git@github.com:rpopper7/dotfiles.git
   gh auth login
   ```
7. **Node** with nvm (not in Homebrew). `PROFILE=/dev/null` stops the installer editing `.zshrc`, which
   already loads nvm:
   ```sh
   PROFILE=/dev/null bash -c 'curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/master/install.sh | bash'
   nvm install --lts
   ```
8. **Claude Code** with the native installer (it updates itself), into `~/.local/bin`:
   ```sh
   curl -fsSL https://claude.ai/install.sh | bash
   ```
   Then run `claude` once and sign in, which creates `~/.claude/`.
9. **Connect Claude Code to Herdr**, so Herdr can bring Claude sessions back after a restart. This
   lives in `~/.claude/`, outside this repo, and needs step 8 done first:
   ```sh
   herdr integration install claude
   ```
10. **beets:** install with uv using the command in the iCloud `All Devices Sync/Music/README.md`.
11. **Other apps:** anything not in the Brewfile, from its website or the App Store.
12. **Open `nvim` once.** Plugins, language servers and Treesitter parsers install themselves; give it
    a minute.

## How linking works

[GNU Stow](https://www.gnu.org/software/stow/) links the files here into `~`, so apps read them
where they expect. This repo is **public**, so nothing private goes in it.

- **Files at the top of `~`** are each a symlink to the file here (e.g. `~/.zshrc → dotfiles/.zshrc`),
  so editing either one changes the tracked file. **To add one:** move it into `~/dotfiles`, run
  `stow .`, and check with `ls -la ~/<file>` (it should show `->`).
- **`~/.config` is one symlink** to `dotfiles/.config`, so anything an app saves there lands in this
  repo. New files show up in `git status`: commit the settings worth keeping, and add the rest to
  `.gitignore`.
- `.stow-local-ignore`: what stow doesn't link into `~` (git files, this README, `.claude/`, which is
  Claude Code settings for this repo only).
- `.gitignore`: what apps save in `.config` that isn't settings (databases, logs, tokens), kept out
  of git.

## Contents

### Homebrew (`Brewfile`)

Everything installed with Homebrew: tools, fonts and apps. It stays in sync by itself: `brew install`
adds an entry to the end of its section and `brew uninstall` removes it (the `brew()` function in
`.zshrc`). Add a comment to any entry whose purpose isn't obvious.
- `brew bundle check`: is everything in the Brewfile installed?
- `brew bundle cleanup`: lists anything installed that the Brewfile doesn't (`--force` uninstalls it)

### Ghostty (`.config/ghostty/config`)

The terminal: Catppuccin following light and dark mode, the font, padding and notifications. Herdr
runs inside it and gets the everyday Cmd keys; Ghostty's own versions add Option (or Ctrl to close):

| | In Herdr | In plain Ghostty |
|---|---|---|
| Split right / down | Cmd+D / Cmd+Shift+D | Cmd+Option+D / Cmd+Option+Shift+D |
| Close a split | Cmd+W | Cmd+Ctrl+W |
| Next / previous split | Cmd+] / Cmd+[ | Cmd+Option+] / Cmd+Option+[ |
| Zoom a split | Cmd+Shift+Enter | Cmd+Option+Shift+Enter |

### Herdr (`.config/herdr/config.toml`)

Holds the layout inside Ghostty: one space per project, tabs, split panes, and a sidebar showing each
agent's status.
- **Start it** by typing `herdr` in Ghostty. The session keeps running in the background, so running
  `herdr` again later brings everything back.
- **Keys:** prefix is Ctrl+B (`Ctrl+B ?` lists the rest), and the Cmd keys above work without it.
- **Which split to use:** Herdr panes for programs side by side (Neovim, Claude, a shell), Neovim
  splits for two files side by side, Ghostty splits only when Herdr isn't running.
- **After editing:** check with `herdr config check`, then reload with `herdr server reload-config`.
- Only `config.toml` is tracked; logs, sockets and saved sessions are gitignored.

### Zsh and Starship

Zsh loads these in order:
- **`.zshenv`**: `EDITOR`/`VISUAL` set to nvim (used by git, `beet edit`, etc.)
- **`.zprofile`**: Homebrew (`brew shellenv`), `HOMEBREW_BUNDLE_FILE`, the 1Password SSH agent
  (`SSH_AUTH_SOCK`), and `~/.local/bin` on `PATH` (Claude Code, uv tools)
- **`.zshrc`**: history settings, zsh-autosuggestions, nvm, the `brew()` Brewfile sync (see Homebrew),
  git aliases (`gs`, `gb`, `gc`, `gd`, `gl`, `push`, `pull`), the Starship prompt, and
  zsh-syntax-highlighting (loaded last, as it requires)

**Starship** (`.config/starship.toml`) is the one-line prompt: OS icon, folder, git branch and change
counts (like `!2 ?1`) on the left; the last command's error code and duration, background jobs and
Node version on the right.

### Neovim (`.config/nvim/`)

- **Plugins:** [lazy.nvim](https://github.com/folke/lazy.nvim), one file each in `lua/plugins/`, each
  starting with a comment saying what it does.
- **`lua/config/`:** options, keybinds, language servers, and `herdr.lua`, which gives right-clicks to
  Neovim's menu inside Herdr panes.
- **`lua/ui/`:** this config's own features, like the right-click menu.
- **Keys:** Vim keys, plus Ctrl-S or Space w to save. Press Space to see the shortcuts (which-key).
- **Clipboard:** yank and paste use the system clipboard; deleting or pasting over a selection leaves
  the clipboard as it was.

### Git and GitHub

- **`.gitconfig`:** name and GitHub no-reply email. Commits are **signed with an SSH key through
  1Password** (`op-ssh-sign`), so 1Password must be unlocked to commit. `signingkey` is the *public*
  key, safe in a public repo. No credential helper: git uses SSH, not HTTPS passwords.
- **`.config/git/ignore`:** the global gitignore, for every repo.
- **`.config/gh/`:** GitHub CLI preferences and aliases.

### 1Password SSH agent (`.config/1Password/ssh/agent.toml`)

1Password holds the SSH keys, so no key files live in `~/.ssh`. The agent offers the keys in the
Private vault, and `SSH_AUTH_SOCK` in `.zprofile` points tools to it. Git signing and SSH to GitHub
both go through it, so 1Password must be running and unlocked.

### Node

Installed with nvm (not Homebrew), which `.zshrc` loads. `nvm install --lts` gets the newest
long-term-support version.

### Python

`python3` is Apple's built-in one on purpose; use uv (`uv run`, `uvx`, `uv venv --python 3.13`) for
anything newer.

### beets (`.config/beets/config.yaml`)

The music library config. Only this file is tracked; the database, backups and Spotify token are
gitignored. The music project is documented in `README.md` in the iCloud `All Devices Sync/Music/`
folder.
