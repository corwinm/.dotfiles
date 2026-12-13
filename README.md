# .dotfiles

Ensure `stow` is installed:

MacOS:

Install everything

```sh
brew bundle
```

Or just stow

```sh
brew install stow
```

Ubuntu:

```sh
sudo apt install stow fd-find
```

Install a current version of `fzf` from git instead of Ubuntu apt, since the apt version can be too old for this zsh config:

```sh
git clone --depth 1 https://github.com/junegunn/fzf.git ~/.fzf
~/.fzf/install
```

Run `stow` for all dotfiles:

```sh
stow zsh
stow tmux
stow rex
stow nvim
stow sesh
stow wezterm
stow ghostty
stow pi
# Optional AeroSpace + workspace status bar
stow aerospace
stow sketchybar
stow borders
```

See [`docs/aerospace.md`](docs/aerospace.md) for the trial bindings, SketchyBar integration, and setup notes.

For machines without Neovim, an optional standalone Vim config is available with
`stow vim`, or by copying `vim/.vimrc` to `~/.vimrc` without Stow. See
[`docs/vim.md`](docs/vim.md) for setup and keybindings.

## Open code files in terminal Neovim (macOS)

Install the small AppleScript launcher app:

```sh
./scripts/install-neovim-opener.sh
```

Opening a file creates a Neovim window in the most recently active tmux session. If no tmux client is attached, it opens Neovim in a fresh Ghostty window.

To make it the default for a file type, select an example file in Finder, press **⌘I**, choose **Neovim (Terminal)** under **Open with**, and click **Change All…**.

## macOS settings

Apply the preferred macOS Dock and menu bar settings on a new Mac:

```sh
./scripts/macos-defaults.sh
```

The script removes the Dock's auto-hide delay, shortens its auto-hide animation, enables dragging windows by holding Ctrl+Cmd anywhere in the window body, and automatically hides the native menu bar so it does not overlap SketchyBar. It also requests the blurred native menu bar background for better readability when the bar is revealed and restarts the affected system processes. The window-drag setting only applies to apps launched after it is set, so log out and back in (or restart) for it to take effect everywhere.

On macOS Tahoe, menu bar preference files can update without the running UI applying the change. After running the script on a new Mac, open **System Settings → Menu Bar**, set **Automatically hide and show the menu bar** to **Always**, and enable **Show menu bar background**. If either setting already appears selected but has no visible effect, toggle it off and back on once.
