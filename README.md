# dotfiles

<p align="center">
  <a href="https://discord.gg/Wsy2NpnZDu"
    ><img
      alt="Discord"
      src="https://img.shields.io/discord/1439901831038763092?style=flat-square&label=discord"
  /></a>
</p>

Watch the walkthrough: https://youtu.be/5N-okeDdIuI

My personal Mac setup, managed with nix-darwin and home-manager.
One repo, one command, and a fresh Mac ends up configured the same way every time.

## Contributing / Using This Repo

These are my personal dotfiles, shared publicly so people can read them, learn from them, and fork them freely.
Feature requests and pull requests are not accepted here, and PRs are auto-closed.
If you find a bug, please open a GitHub Issue using the bug report template.

## What you get

Running the switch builds:

- System settings (dark mode, key repeat, dock, Finder, trackpad, Touch ID for sudo)
- Homebrew apps (casks and CLI tools)
- Nix user packages (ripgrep, fd, fzf, jq, lazygit, Neovim, tree-sitter, tmux, zoxide, gh, fnm, pnpm)
- Hack Nerd Font, installed system-wide
- Node LTS via fnm as the default Node, if none is set yet
- Shell (zsh, aliases, powerlevel10k prompt)
- Editor (Neovim running the [LazyVim](https://www.lazyvim.org) starter with the Catppuccin Mocha theme)
- Terminal (WezTerm config with the Catppuccin Mocha theme and dimmed unfocused windows)
- Agent configs (Claude, Codex, opencode all share one AGENTS.md)

## Prerequisites

- Apple Silicon Mac, by default.
- Intel Mac: change one line.
  In `configuration.nix`, set `nixpkgs.hostPlatform = "x86_64-darwin";` (the comment right there tells you the same thing).

## Fresh-machine setup

On a brand new Mac, from a bare clone of this repo:

```sh
git clone https://github.com/drewrawitz/dotfiles-nix.git dotfiles
cd dotfiles
```

Before you run it: review "Make it yours" below.
Change the host label or CPU architecture if needed, and read the Homebrew cleanup warning.
`bootstrap.sh` applies the config to your machine, so do this first.

```sh
./bootstrap.sh
```

`bootstrap.sh` does four things, in order:

1. Installs Determinate Nix, if it isn't already installed.
2. Symlinks this repo to `~/.dotfiles`.
   This has to happen before the first build, because `home.nix` points at config files through `~/.dotfiles`.
3. Checks the `user` configured in `flake.nix` against your actual macOS username, and offers to fix it for you if they differ.
4. Runs `rebuild.sh` for the first switch.
   It builds this repo's locked flake config as you, then activates it as root with the `darwin-rebuild` from that build.

After that, you're on the normal workflow below.

### After the first switch

These need a human, so the config can't do them:

- Set Helium as the default browser (System Settings → Desktop & Dock → Default web browser). macOS requires a confirmation click.
- `gh auth login`, and let it set up git to use your GitHub login.
- Open Helium and click Enable on each extension it says was added. Chromium-based browsers never turn on an extension installed from outside the browser until you approve it.
- [Set up Bloodcast signing and Accessibility](#bloodcast), then open the managed app.
- Enter the Shottr license.
- Sign into 1Password, Slack and GitHub Desktop.
- In 1Password → Settings → Browser, use Add Browser to allow Helium, or the 1Password extension can't connect to the app.

### Validate without applying

Once Nix is installed (`bootstrap.sh` step 1 handles that), you can check that the config builds without touching your system - handy when you have edited something:

```sh
nix flake check --no-build
nix build .#darwinConfigurations.mac.system --dry-run
```

If you renamed the host label in "Make it yours", substitute your label for `mac` in these commands.

## Bloodcast

On Apple Silicon with macOS 15+ and Xcode Command Line Tools (`xcode-select --install`),
both bootstrap and rebuild install [Bloodcast](https://github.com/drewrawitz/bloodcast)
at `~/Applications/Bloodcast.app`. The Bloodcast input tracks `main`, and
`flake.lock` records the exact commit used by each rebuild. The Blood compiler
is pinned separately to 0.0.23 in [bloodcast.nix](bloodcast.nix).
Home Manager runs `make app` as you in a temporary directory. The compiler is private
to this build. A valid bundle with the same source, compiler and signing certificate
is reused. Activation never starts or quits the app.

1. For stable permissions, [set up signing](#one-time-local-signing) before the first
   launch. You can also do this before bootstrap.
2. Quit any other copy, then run `open "$HOME/Applications/Bloodcast.app"`.
   Spotlight's Cmd+Space shortcut is disabled so Bloodcast can use it.
3. For window shortcuts and snippet expansion, add that app under **System Settings → Privacy & Security →
   Accessibility** and enable it. Retry the shortcut. With the same path and signing
   identity, this should be a one-time approval per Mac.

**Preferences.** Home Manager links `~/.config/bloodcast/config.json` to
[`home/.config/bloodcast/config.json`](home/.config/bloodcast/config.json).
Settings writes through the link. Review the Git diff before committing.
If you have a regular file there before bootstrap, merge your preferences into
the checkout and move the original aside first. Clipboard history is enabled.
Bloodcast stores clips locally in an unencrypted database under
`~/Library/Application Support/Bloodcast/Clipboard/`. Clips, usage scores and
signing material stay on the Mac.
Launch at login is off. To enable it, use Settings in the managed copy.

**Snippets.** Manage text expansions in **Settings → Snippets**. Automatic
expansion is enabled. Shared snippets like `:handoff` and `:simplify` are
public in this repo. Select **Private** for personal or work snippets.
Bloodcast saves those in plain text in `~/.config/bloodcast/private.json`,
outside the checkout.

**Updates.** Push your changes to Bloodcast’s `main` branch, quit the managed
app, then run these commands from the dotfiles checkout.

```sh
nix flake update bloodcast
./rebuild.sh
```

Commit the updated `flake.lock` to use that revision on other Macs.
Ordinary rebuilds keep the locked revision. No release or tag is required.

**Development.** The installer never touches `~/www/bloodcast`. Both copies
share settings and shortcuts. Quit the managed copy before running `make run`
in the checkout. Quit the development copy before reopening the managed path.

### One-time local signing

Skip this if you already have the dedicated identity and its `signing.pem`.
Without the PEM, the Makefile signs ad hoc and macOS may ask again for
Accessibility after updates. With the PEM, it checks the exact self-issued
Bloodcast name and uses that certificate's fingerprint. A bad certificate or
missing key stops installation. No Apple signing account is involved.

On a **new Mac only**, run the following as your user, without sudo. Use a
temporary passphrase for the encrypted key and PKCS#12 export and enter it
again at import. Approve the user trust change for code signing. The
[macOS security tool](https://github.com/apple-oss-distributions/Security/blob/main/SecurityTool/macOS/security.1)
imports the key as non-exportable (`-x`). Only this manual step changes trust.

```sh
(
  set -eu
  umask 077
  export PATH=/usr/bin:/bin
  dir="$HOME/Library/Application Support/Bloodcast"
  keychain="$HOME/Library/Keychains/login.keychain-db"
  mkdir -p "$dir"
  if [ -e "$dir/signing.pem" ] || [ -L "$dir/signing.pem" ]; then
    echo "Refusing to replace signing.pem" >&2
    exit 1
  fi
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  cd "$tmp"
  cat > cert.cnf <<'CONF'
[req]
prompt = no
distinguished_name = subject
x509_extensions = usage
[subject]
CN = Bloodcast Local Development
[usage]
basicConstraints = critical,CA:FALSE
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
CONF
  openssl req -newkey rsa:3072 -x509 -sha256 -days 3652 -config cert.cnf \
    -keyout key.pem -out cert.pem
  openssl pkcs12 -export -inkey key.pem -in cert.pem -out signing.p12
  security import signing.p12 -k "$keychain" -f pkcs12 -x -T /usr/bin/codesign
  security add-trusted-cert -k "$keychain" -r trustRoot -p codeSign cert.pem
  cp cert.pem "$dir/signing.pem"
)
```

This creates a roughly ten-year identity in your login keychain. If you already
bootstrapped, quit the managed copy and run `./rebuild.sh` to pick up the PEM
before granting Accessibility.

## Daily use

Edit the config files in place, then apply:

```sh
./rebuild.sh
```

That's it.
No separate build-and-copy step.

## Make it yours

This repo is mine.
If you clone it, review these before you run `bootstrap.sh`:

- **Username**: run `./bootstrap.sh` (it detects your macOS username and offers to set it) OR change the single `user = "kunchen"` line in `flake.nix`.
  Everything else (`configuration.nix`, `home.nix`, home directory paths) is threaded from that one variable.
- **Host label** `"mac"`, in two places: `flake.nix` (the `darwinConfigurations."mac"` name) and `rebuild.sh` (the `#darwinConfigurations.mac.system` flake reference).
  Both have to match.
- **CPU architecture**, `hostPlatform` in `configuration.nix` (see Prerequisites above).

**Git identity:** this config deliberately does not set your git name or email.
Git will stop your first commit and tell you to set them (`git config --global user.name "Your Name"` and `git config --global user.email you@example.com`).
If you'd rather manage that declaratively, add this back to `home.nix` with your own identity:

```nix
programs.git = {
  enable = true;
  settings.user = {
    name = "Your Name";
    email = "you@example.com";
  };
};
```

**Homebrew cleanup warning:** `configuration.nix` sets `homebrew.onActivation.cleanup = "zap"`.
That means every time you switch, Homebrew removes any package or cask on your machine that isn't listed in the `brews` and `casks` arrays in `configuration.nix`.
If you already have Homebrew stuff installed that isn't in that list, the first switch will uninstall it.
Read through `brews` and `casks` before you run `bootstrap.sh` or `rebuild.sh` for the first time, and add anything you want to keep.

**Heads-up:**

- `home/AGENTS.md` is my personal agent policy, and `home.nix` installs it for Claude, Codex, and opencode.
  If you clone this repo, you'd silently inherit my agent instructions - edit or delete `home/AGENTS.md` if you don't want that.
- The `cc` and `co` shell aliases in `home.nix` are high-agency shortcuts: `claude --dangerously-skip-permissions` and `codex --full-auto`.
  They're convenient for me, but know what they do before you use them.

## Repo tour

- `flake.nix` - the entry point.
  Wires up nixpkgs, nix-darwin, home-manager, and nix-homebrew, and declares the `mac` machine.
- `configuration.nix` - system-level config: macOS defaults, Homebrew.
- `home.nix` - user-level config: shell, packages, prompt, and the symlinks described below.
- `helium.nix` - Helium's extensions and settings.
- `rebuild.sh` - re-applies the config after the first switch.
  Run this every time you make a change.
- `home/` - the actual config files that get symlinked into place; the section below explains the symlink model.

## How the symlinks work

The files under `home/` are the real files - editing them here is editing your live config, no rebuild needed to see the change in your editor.
`home.nix` uses `mkOutOfStoreSymlink` to point paths like `~/.config/nvim` straight at `home/.config/nvim` in this repo, so the two never drift out of sync.
You only run `./rebuild.sh` when you change something that isn't just a symlinked file, like a package list or a system default.

## Notes

The first time you launch `nvim`, [LazyVim](https://www.lazyvim.org) clones its plugins from GitHub, compiles treesitter parsers with the `tree-sitter` CLI, and installs language servers through Mason.
That needs network access once; after that it's offline.
Put your own plugins and overrides in `home/.config/nvim/lua/plugins/`.
Neovim and WezTerm both use the Catppuccin Mocha theme.

The powerlevel10k prompt lives in `home/.p10k.zsh`, so `p10k configure` saves straight into the repo.

Rex's config (`home/.config/rex/init.lua`) mirrors the tmux keybinds too: `ctrl-a` prefix, and `ctrl-h/j/k/l` across Rex panes, passed through to Neovim when it is in the foreground.
After editing it, run `rex config reload` (or press `ctrl-a r`).

Herdr's keybinds (`home/.config/herdr-app/keys.json`) mirror the tmux ones: `ctrl-a` prefix, and `ctrl-h/j/k/l` across Herdr panes and Neovim splits via the `pane-nav` mod.
That mod only gets keys in a layout with a 0px `pane-nav` block, so use the `main-nav` layout (`home/.config/herdr-app/layouts/main-nav.json`): a clone of Herdr's `main` with that block added.
Being a clone, it doesn't pick up Herdr's later changes to `main`; to refresh it, run `herdr-app do layout.clone '{"name":"main","as":"main-nav"}'` and re-add the block.
Herdr only watches its own folder, so after editing these files run `touch -h ~/.config/herdr-app/keys.json` (or the mod folder), or restart Herdr.

Every rebuild merges the Helium settings in `helium.nix` into Helium's profile, so they win over changes made in the browser.
Quit Helium before rebuilding: it rewrites its settings when it quits, so the rebuild skips them and warns you if Helium is open.
Add a Web Store id to `helium.nix` and Helium installs that extension on its next launch.

## License

This repo is licensed under MIT No Attribution.
See `LICENSE`.
