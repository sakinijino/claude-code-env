# claude-code-env

Switch Claude Code API providers from your terminal — globally or session-only.

Supports **fish**, **bash**, and **zsh**. Works with any provider that uses the `ANTHROPIC_BASE_URL` + `ANTHROPIC_AUTH_TOKEN` pattern (OpenRouter, ARK, custom proxies).

## Quick Start

```sh
git clone https://github.com/sakinijino/claude-code-env
cd claude-env
./install.sh

# Edit your credentials
$EDITOR ~/.config/ccenv/credentials

# Restart your shell, then:
ccenv                    # show current provider
ccenv openrouter         # switch globally
cclaunch openrouter      # launch one session, parent shell unchanged
```

## Commands

| Command | Effect |
|---------|--------|
| `ccenv` | Show current `ANTHROPIC_BASE_URL` and available providers |
| `ccenv <provider>` | Set provider globally (current shell + all children) |
| `ccenv claude` | Revert to official Anthropic (unsets all custom vars) |
| `cclaunch <provider> [args...]` | Launch `claude` with provider — parent shell unchanged |
| `cclaunch` | Launch `claude` using current env |

## ccenv vs cclaunch — which one?

**`ccenv`** modifies your current shell's environment variables. Every new `claude` process started from this shell will inherit the setting. Use it when you want to work in one provider for a whole session.

**`cclaunch`** spawns `claude` as a child process with the provider settings injected, then exits. Your shell's environment is untouched. Use it when you want to run one-off sessions or multiple providers simultaneously:

```sh
# Two parallel sessions, two providers, one shell
cclaunch openrouter &
cclaunch ark &
```

## Adding Providers

Add two lines to `~/.config/ccenv/credentials` using this pattern:

```sh
ANTHROPIC_BASE_URL_MYPROVIDER=https://my-proxy.example.com/api
ANTHROPIC_API_KEY_MYPROVIDER=my-api-key
```

Then use immediately — no restart needed:

```sh
ccenv myprovider
cclaunch myprovider
```

Provider names are case-insensitive: `MYPROVIDER` in the file = `ccenv myprovider`.

## Why `ANTHROPIC_AUTH_TOKEN`, not `ANTHROPIC_API_KEY`?

This is Claude Code's design for non-Anthropic endpoints:

- `ANTHROPIC_BASE_URL` — points to your provider
- `ANTHROPIC_AUTH_TOKEN` — the API key for that provider  
- `ANTHROPIC_API_KEY` — **must be explicitly empty** (`""`)

If `ANTHROPIC_API_KEY` is set, Claude Code sends it to the custom endpoint instead of `ANTHROPIC_AUTH_TOKEN`, causing auth failures. `ccenv` and `cclaunch` handle this correctly for you.

When reverting to official Anthropic (`ccenv claude`), all three variables are unset so Claude Code falls back to its default auth mechanism.

## Credentials File

Location: `~/.config/ccenv/credentials`  
Format: plain `KEY=VALUE` (no shell syntax, no `export`)  
Permissions: `chmod 600` (set automatically by installer)

```sh
# Example ~/.config/ccenv/credentials

ANTHROPIC_BASE_URL_OPENROUTER=https://openrouter.ai/api
ANTHROPIC_API_KEY_OPENROUTER=sk-or-v1-...

ANTHROPIC_BASE_URL_ARK=https://ark.cn-beijing.volces.com/api/coding
ANTHROPIC_API_KEY_ARK=...
```

The file is never `eval`-ed or `source`-ed — values are extracted with `grep | cut`, so shell metacharacters in values are safe.

## Statusline (Optional)

If you use Claude Code's statusline feature, `statusline/statusline.sh` detects the active provider and displays it in your status bar.

Install:

```sh
./install.sh --statusline
```

Then add to `~/.claude/settings.json`:

```json
{
  "statusLine": {
    "type": "command",
    "command": "~/.claude/statusline.sh"
  }
}
```

The statusline shows:
- **Official Anthropic**: uses `ccusage` if available, otherwise shows "Claude (Anthropic)"
- **ARK**: `ARK: ark.cn-beijing.volces.com`
- **Other**: hostname from the URL

For OpenRouter cost tracking in the statusline, see the [statusline README](statusline/README.md).

## Installation

### Automatic

```sh
./install.sh              # install for current shell ($SHELL)
./install.sh --fish       # install for fish
./install.sh --bash       # install for bash
./install.sh --zsh        # install for zsh
./install.sh --all-shells # install for all detected shells
./install.sh --statusline # also install statusline
./install.sh --dry-run    # preview changes, nothing is written
./install.sh --force      # overwrite existing files
```

The installer:
- Creates `~/.config/ccenv/` with restricted permissions
- Copies shell function files and `cclaunch` to `~/.local/bin/`
- **fish**: copies `ccenv.fish` to `~/.config/fish/functions/` (autoloaded, no config.fish changes)
- **bash/zsh**: appends one `source` line to `.bashrc`/`.zshrc` (only if not already present)
- Never overwrites existing files unless `--force` is passed
- Never modifies shell configs beyond appending one line

### Manual (bash/zsh)

```sh
mkdir -p ~/.config/ccenv
cp shell/ccenv.sh ~/.config/ccenv/ccenv.sh
cp bin/cclaunch ~/.local/bin/cclaunch && chmod +x ~/.local/bin/cclaunch
cp credentials.template ~/.config/ccenv/credentials && chmod 600 ~/.config/ccenv/credentials
```

Add to `~/.bashrc` or `~/.zshrc`:
```sh
[ -f "$HOME/.config/ccenv/ccenv.sh" ] && . "$HOME/.config/ccenv/ccenv.sh"
```

### Manual (fish)

```sh
cp shell/ccenv.fish ~/.config/fish/functions/ccenv.fish
cp bin/cclaunch ~/.local/bin/cclaunch && chmod +x ~/.local/bin/cclaunch
cp credentials.template ~/.config/ccenv/credentials && chmod 600 ~/.config/ccenv/credentials
```

## Uninstall

```sh
./uninstall.sh
```

Removes shell functions, the `cclaunch` binary, and the source lines from shell configs. Your credentials file is preserved — remove it manually if you want:

```sh
rm -rf ~/.config/ccenv
```

## Shell Compatibility

| Shell | Tested | Notes |
|-------|--------|-------|
| fish  | ✓ | Native functions via autoload |
| bash  | ✓ | Sourced function + completion |
| zsh   | ✓ | Sourced function + completion |

Requires: POSIX `sh`, `grep`, `sed`, `cut` (standard on macOS and Linux)

## Environment Variable Reference

| Variable | Description |
|----------|-------------|
| `CCENV_DIR` | Override config dir (default: `~/.config/ccenv`) |
| `BIN_DIR` | Override binary install dir (default: `~/.local/bin`) |
| `ANTHROPIC_BASE_URL` | Active provider endpoint |
| `ANTHROPIC_AUTH_TOKEN` | API key for custom endpoint |
| `ANTHROPIC_API_KEY` | Must be empty when using custom endpoint |
