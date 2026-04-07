#!/bin/sh
# statusline.sh — Claude Code statusline dispatcher
# Reads ANTHROPIC_BASE_URL to detect the active provider and delegates rendering.
#
# Configure in ~/.claude/settings.json:
#   {
#     "statusLine": {
#       "type": "command",
#       "command": "~/.claude/statusline.sh"
#     }
#   }

base_url="${ANTHROPIC_BASE_URL:-}"
cwd="$(pwd | sed "s|$HOME|~|")"
input="$(cat)"

case "$base_url" in
    *openrouter*)
        if [ -x "$HOME/.claude/statusline-openrouter.sh" ]; then
            output="$(echo "$input" | "$HOME/.claude/statusline-openrouter.sh")"
        else
            host=$(echo "$base_url" | sed -E 's|https?://||' | cut -d'/' -f1)
            output="OpenRouter: $host"
        fi
        ;;
    "")
        if command -v ccusage >/dev/null 2>&1; then
            output="$(echo "$input" | ccusage statusline 2>/dev/null || echo "Claude (Anthropic)")"
        else
            output="Claude (Anthropic)"
        fi
        ;;
    *ark*)
        host=$(echo "$base_url" | sed -E 's|https?://||' | cut -d'/' -f1)
        if [ -n "$host" ]; then
            output="ARK: $host"
        else
            output="ARK: (unknown endpoint)"
        fi
        ;;
    *)
        host=$(echo "$base_url" | sed -E 's|https?://||' | cut -d'/' -f1)
        if [ -n "$host" ]; then
            output="$host"
        else
            output="(unknown endpoint)"
        fi
        ;;
esac

printf '%s\n%s' "$cwd" "$output"
