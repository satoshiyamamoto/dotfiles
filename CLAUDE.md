# CLAUDE.md

Dotfiles linked by [home-manager](https://nix-community.github.io/home-manager/), declared in `nix/modules/home` and applied by the same `darwin-rebuild switch` as the rest of the system. Each top-level directory mirrors `$HOME` (the layout GNU Stow left behind; stow itself is gone).

```sh
./install.darwin.sh   # macOS: Command Line Tools, Homebrew, submodules, Nix, first switch
./install.linux.sh    # Linux (any distribution): Nix, first home-manager switch
```

New packages go under `<package>/.config/<tool>/` (XDG). Place a file directly under `<package>/` only when the tool ignores XDG (`~/.editorconfig`, `~/.bash_aliases`).

## Before Making Any Edit

State the following and wait for confirmation:

1. The minimal set of changes required (what and why)
2. The specific files to be touched
3. How to verify the change works (Neovim: headless on the real machine, see [Verifying Changes](#verifying-changes); otherwise `:Lazy sync`, LSP restart, shell reload)

## Commit Style

Conventional Commits, scoped by the changed package: `feat(nvim): add <plugin> for <purpose>`, `fix(tmux): …`, `chore(nix): update flake inputs`. Common scopes: `nvim`, `zsh`, `nix`, `claude`, `codex`, `starship`, `tmux`, `git`, `worktrunk`.

## Nix

The flake in `nix/` owns packages **and** dotfiles. `.sync` (`zsh/.zshrc`) pulls, then runs:

```sh
sudo /run/current-system/sw/bin/darwin-rebuild switch --flake <repo>/nix
```

Use the absolute path: `sudo` resets PATH.

| Path | Holds |
|------|-------|
| `nix/flake.nix` | `darwinConfigurations` keyed by `scutil --get LocalHostName`; `homeConfigurations` keyed by `$USER@$(hostname -s)` |
| `nix/hosts/darwin/<host>.nix` | Host-only settings: platform, primary user, machine-specific extras |
| `nix/hosts/linux/<host>.nix` | `home.username` / `home.homeDirectory` of a standalone home-manager host |
| `nix/lib/unfree.nix` | Unfree packages allowed by name (home-manager cannot set `nixpkgs.config`) |
| `nix/modules/darwin/system.nix` | Shared macOS settings: `stateVersion`, experimental features, zsh, PAM, sshd |
| `nix/modules/darwin/environment.nix` | What has no home-manager equivalent: `fonts.packages`, `pathsToLink`, `JAVA_HOME`, `mas` |
| `nix/modules/darwin/homebrew.nix` | GUI casks and Mac App Store apps |
| `nix/modules/darwin/home-manager.nix` | Wires `nix/modules/home` in for `system.primaryUser` |
| `nix/modules/home/files.nix` | Every dotfile link (`home.file`), store or live, plus activation scripts |
| `nix/modules/home/packages/` | `home.packages` by purpose: `core`, `dev`, `cloud`, `ai`, `fun` |
| `nix/modules/home/rex.nix` | Rex terminal via its upstream home-manager module (`rex/.config/rex/init.lua`, terminfo) |
| `nix/modules/home/linux.nix` | Standalone-only glue: `targets.genericLinux`, the `home-manager` command, `JAVA_HOME`, nixpkgs `git` |

### Rules

- **`nix/modules/home` is platform-neutral.** It uses home-manager options only, never nix-darwin's (`system.primaryUser` etc.), so Linux can reuse it. Packages land in `/etc/profiles/per-user/$USER`, not `/run/current-system/sw` (which holds only `darwin-rebuild`, `nix`, `zsh`, `bash`, `mas`). Hardcoded tool paths use the per-user profile; `zsh/.zshrc` resolves it once into `$hm_profile`.
- **Platform gating is automatic.** Every package group passes through `available` (`lib.meta.availableOn`, in `packages/default.nix`), so a package whose `meta.platforms` excludes the host just drops out. Write a condition by hand only for something that evaluates but is unwanted. Mac-only dotfiles (Karabiner, Homebrew, kitty launch-services, `.docker/config.json` with colima context and keychain creds) sit in the `isDarwin` block of `files.nix`; `colima` and `docker-credential-helpers` are Mac-only in `cloud.nix` for the same reason. On Linux the store copy of `git/config` has its `config.darwin` include rewritten to `config.linux`.
- **home-manager's `buildEnv` fails on file collisions.** Settle each with `lib.lowPrio` / `lib.hiPrio` (e.g. `minikube` bundles `bin/kubectl` and is `lowPrio` in `cloud.nix`).
- **Homebrew is only a cask/mas backend**, driven by `nix/modules/darwin/homebrew.nix`; nix-darwin generates the Brewfile. `onActivation.cleanup = "uninstall"` removes anything installed by hand on the next switch. Removing a `masApps` entry does not uninstall the app. No formulae or taps are declared.
- **Untap by hand before removing a tap from `homebrew.nix`:** `brew uninstall <formula> && brew untap <tap>` on each Mac, then switch. Otherwise cleanup cannot load the undeclared formula (`HOMEBREW_REQUIRE_TAP_TRUST`) and activation aborts.
- **Tool versions move only with the flake lock.** The AI CLIs (`claude`, `codex`, `opencode`, `pi-coding-agent`, `grok-build`, `skills`) live in the read-only store and never self-update; bump them with `nix flake update` in `nix/`, then switch. After an update breaks a build, fix it in the package expression (see `1879265`, `d6c2c8b`).
- **Deliberately undeclared:** `hermes-agent` (official installer only, see [Hermes Agent](#hermes-agent)); `vim` and macOS `git` (Apple's `/usr/bin` builds; the live-linked `~/.vim` plugins run on that vim). `nodejs` stays in `packages/dev.nix`, not mise: `~/.config/mise/config.toml` is a read-only store link.

### Dotfile Links

`files.nix` has two kinds of link:

- **store** (default): a read-only copy in `/nix/store`. The repo stays clean; a `switch` publishes edits.
- **live** (`live` helper / `liveFiles`, via `mkOutOfStoreSymlink`): points at the working tree. Use it only when the tool writes where the link points: it rewrites the file (Claude Code `settings.json`, `docker context use`, Herdr Desktop settings) or drops siblings beside it (`lazy-lock.json`, Karabiner backups, brew `trust.json`, hunk `state.json`, plugin trees under `~/.vim` and `~/.config/tmux`). `.config/ghostty` is live because its shaders are submodules the flake never copies. Edits to live files take effect immediately and show in `git status`.

Specifics:

- `starship.toml` is store with `force = true`: `starship config` replaces the link with a regular file instead of writing through it, so `live` would gain nothing. `kubeon`/`vpnoff` in `zsh/.zshrc` detach it until the next switch.
- `~/.claude` is linked per file (only `settings.json`), because the directory also holds machine-local state (`projects/`, `history.jsonl`, `.credentials.json`).
- **Codex config is local.** Shared defaults live in `codex/.codex/config.toml.example`; activation copies it to `~/.codex/config.toml` (mode `0600`) only when nothing exists there, so local edits survive. Merge example changes by hand, and keep project trust, hook hashes, absolute paths, app-managed MCP/marketplace and desktop state out of the example. `hooks.json` and `rules/default.rules` stay live.
- **Migrating a machine that still has a `~/.codex/config.toml` symlink:** before pulling or running `.sync`, with Codex closed, back up the target and replace the symlink with a regular `0600` file of the same bytes. Then pull and switch. Seed only brand-new setups from the example.

### Nix Formatting

nixfmt (RFC 166), fetched on demand:

```sh
nix run nixpkgs#nixfmt-rfc-style -- $(find nix -name '*.nix')          # format
nix run nixpkgs#nixfmt-rfc-style -- --check $(find nix -name '*.nix')  # verify
```

Run before committing `.nix` changes. If a reformat touches more than your lines, confirm `nix eval --raw ./nix#darwinConfigurations.<host>.system.drvPath` is unchanged.

### Cask Quarantine

Leave `HOMEBREW_CASK_OPTS` and `homebrew.caskArgs` free of `--no-quarantine` / `no_quarantine`: Homebrew 6 removed the flag (`ba25213c81`) and now ignores it silently, and `brew config` echoing it proves nothing. Supported options are only `--*dir`, `--language`, `--require-sha`, `--no-binaries`.

Homebrew now carries Gatekeeper approval across `brew upgrade --cask` when the old app was user-approved (quarantine bit `0x0040`) and the new app satisfies its designated requirement (`quarantine_release_decision`, `cask/upgrade.rb`). Each app prompts once; apps installed back when the flag worked prompt once more on their next upgrade, which is expected. Inspect an app:

```sh
brew ruby -e 'require "cask/quarantine"; p2 = Pathname(ARGV[0]);
  puts "status=#{Cask::Quarantine.status(p2)} approved=#{Cask::Quarantine.user_approved?(p2)}"' /Applications/<App>.app
```

## Hermes Agent

Installed with the official script, not Homebrew or uv:

```sh
curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash -s -- --skip-setup
```

Drop `--skip-setup` only when `~/.hermes/config.yaml` does not exist yet.

- Code: `~/.hermes/hermes-agent` (git checkout of `main` + Python 3.11 venv via `~/.hermes/bin/uv`); shim at `~/.local/bin/hermes`. The launchd plist uses the unversioned venv python, so `hermes update` keeps the gateway working; rerun `hermes gateway install` only when switching install methods.
- Track `main`. `hermes update` pulls `main` (auto-switching from detached HEAD), so tag pinning conflicts with it, and `--branch <tag>` at install leaves no `main` to pull. Recover with `git remote set-branches origin main && git fetch --depth 1 origin main`.
- The repo links only `config.yaml` and `SOUL.md` (live; Hermes writes preserve symlinks). `~/.hermes/skills` belongs to Hermes.
- The installer `brew install`s missing tools; keep `ripgrep` and `ffmpeg` declared in `packages/core.nix` so it finds them.
- **cua-driver** (`/Applications/CuaDriver.app`) is installed by Hermes when `platform_toolsets` includes `computer_use`, not by Nix or Homebrew, so a switch will not restore it. Upgrade with `hermes computer-use install --upgrade` (also run by `hermes update`); check with `hermes computer-use status` / `doctor`. Grant Accessibility and Screen Recording to **Cua Driver** itself.

Full notes: `~/Documents/knowledge/hermes.md` §8.

### Personal Skills

Hand-written skills live in [satoshiyamamoto/skills](https://github.com/satoshiyamamoto/skills): `skills/<name>/SKILL.md` for Claude Code (plugin) and `hermes/<category>/<name>/SKILL.md` for Hermes, read through `skills.external_dirs` in `config.yaml` pointing at the local clone (live edits, no auth needed).

Keep them out of `~/.hermes/skills`: a directory link there breaks `hermes skills install` (path check in `tools/skills_hub.py` compares resolved vs unresolved paths), per-file links trip the trusted-dir warning in `skill_view()` on every load, and the directory holds ~48 MB of bundled skills and `.hub/` state. `hermes skills tap add` installs a copy via the GitHub API, losing the live link.

## Neovim

Entry point `nvim/.config/nvim/init.lua`; lazy.nvim bootstrapped in `lua/config/lazy.lua`. Plugins live in `lua/plugins/`, one file per category:

| File | Category |
|------|----------|
| `ai.lua` | AI agents (codex.nvim, claudecode.nvim) |
| `coding.lua` | Editing helpers, git signs, kulala.nvim (HTTP) |
| `completion.lua` | blink.cmp, snippets, autopairs |
| `dap.lua` | Debugging, tests, tasks (nvim-dap, dap-view, neotest, overseer, jdtls, venv-selector) |
| `formatting.lua` | conform.nvim, nvim-lint |
| `git.lua` | Reserved (empty) |
| `lsp.lua` | nvim-lspconfig, mason, rustaceanvim |
| `treesitter.lua` | nvim-treesitter and its extensions, render-markdown |
| `ui.lua` | snacks (picker; explorer disabled in favor of oil), lualine, bufferline, trouble, oil, which-key, theme, quickfix |

Prefer native Neovim 0.12 features over a plugin when they cover the need (see `7ab5aab`).

### Adding a Plugin

1. Pick the category file above and read it in full.
2. Match its spec style: `event`/`ft`/`cmd`/`keys` for lazy loading; `opts = {}` when no custom logic is needed; `config = function(_, opts)` only for setup beyond `opts`.
3. LSP servers go in `mason-lspconfig` `ensure_installed` in `lsp.lua`; per-server settings in `lsp/<server>.lua`, overrides in `after/lsp/<server>.lua`.

Other placement rules:

- Filetype-only settings go in `ftplugin/<filetype>.lua`, set buffer-locally (`vim.opt_local`, `{ buffer = true }`).
- External runtime paths go in `performance.rtp.paths` in `lua/config/lazy.lua` (lazy.nvim overwrites `vim.opt.rtp:append()`).
- Base plugin facts on the installed source (`~/.local/share/nvim/lazy/<plugin>`, `$VIMRUNTIME`, `:help`) for the installed version.

### Verifying Changes

Verify on the real machine in headless mode:

```sh
nvim --headless "+Lazy! sync" +qa
nvim --headless path/to/File.java "+sleep 3" \
  "+lua print(vim.inspect((vim.lsp.get_clients()[1] or {}).exit_timeout))" +qa
```

### Lua Formatting

`stylua <file>` before committing (config: `nvim/.config/nvim/.stylua.toml`, 120 columns, 2 spaces).

### HTTP Client (kulala.nvim)

kulala v6+ runs requests through `kulala-core`, a closed binary gated by a license token. The token stays outside the repo: kulala reads `KULALA_CORE_LICENSE_TOKEN` or `license-token` in its data dir (`~/Library/Application Support/kulala-core`, `$XDG_DATA_HOME/kulala-core`) and prompts once on a new machine. Check with `:Lazy load kulala.nvim` then `:checkhealth kulala`.

- Environment: `KULALA_ENV=stg nvim` selects `default_env`; unset keeps kulala's `default`. lualine reads `vim.g.kulala_selected_env` directly so it never loads kulala.
- Keymaps: kulala's own `global_keymaps` under `<Leader>R`; the spec's `keys` are lazy-load stubs for the global subset.
- **Highlighting uses nvim-treesitter's `http` parser**, with kulala's `treesitter = { enable = false }` and `lsp = { enable = false }`. kulala's `kulala_http` grammar rejects value-less variables (`@token =`), producing dozens of ERROR nodes that swallow the next request's method. Request execution is unaffected.
- Keep `tree-sitter` (CLI) in `packages/core.nix`: nvim-treesitter builds every parser with it.
- Stray `kulala_http` files under `site/parser` or `site/queries` make `:TSUpdate` print `Parser not available for language "kulala_http"`; delete them. If the grammar is ever re-enabled and fails with `'origin' does not appear to be a git repository`, delete the half-cloned `tree-sitter-kulala-http`.
