# AI coding agents. The AI CLIs are not self-updating -- see CLAUDE.md.
{ available, pkgs, ... }:
{
  home.packages = available (
    with pkgs;
    [
      claude-code
      codex
      opencode
      pi-coding-agent
      skills
    ]
  );
}
