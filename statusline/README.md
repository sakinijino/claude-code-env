# Statusline

`statusline.sh` is a POSIX shell script that works as a Claude Code statusline command. It detects the active provider from `ANTHROPIC_BASE_URL` and displays it.

## Setup

1. Install: `./install.sh --statusline` (from the repo root)  
   Or manually: `cp statusline.sh ~/.claude/statusline.sh && chmod +x ~/.claude/statusline.sh`

2. Add to `~/.claude/settings.json`:

```json
{
  "statusLine": {
    "type": "command",
    "command": "~/.claude/statusline.sh"
  }
}
```

## Display

The statusline shows two lines:

```
~/current/working/directory
OpenRouter: openai/gpt-4o
```

Provider line:
- **Official Anthropic**: `Claude (Anthropic)` (or `ccusage` output if installed)
- **OpenRouter**: `OpenRouter: hostname`
- **ARK**: `ARK: ark.cn-beijing.volces.com`
- **Custom**: hostname extracted from `ANTHROPIC_BASE_URL`

## OpenRouter Cost Tracking

For detailed cost tracking with OpenRouter (model name, session cost, cache savings), you can add `statusline-openrouter.sh` + a TypeScript cost tracker. This is not included in the default install because it requires `npx tsx`.

See the original implementation in the author's dotfiles for reference.
