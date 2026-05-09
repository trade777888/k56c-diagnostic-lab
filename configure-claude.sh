#!/usr/bin/env bash
# k56c-diagnostic-lab — configure-claude.sh
# Run this AFTER setup.sh if you already ran setup.sh without sections 10 & 11.
#
# What it does:
#   1. Clones the Obsidian vault to ~/obsidian-vault/
#   2. Clones the k56c-diagnostic-lab repo to ~/k56c-diagnostic-lab/
#   3. Writes ~/.claude/CLAUDE.md (Claude Code identity for this machine)
#   4. Writes ~/.claude/commands/handover.md (/handover command)
#   5. Writes ~/.claude/commands/keep.md (/keep command)

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
BOLD='\033[1m'
NC='\033[0m'

log()     { echo -e "${BLUE}[i]${NC} $*"; }
ok()      { echo -e "${GREEN}[✓]${NC} $*"; }
warn()    { echo -e "${YELLOW}[!]${NC} $*"; }
section() { echo; echo -e "${BOLD}═══ $* ═══${NC}"; }

USERNAME="$(whoami)"
HOME_DIR="$HOME"

echo
echo -e "${BOLD}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}  K56C — Vault & Claude Code Configuration${NC}"
echo -e "${BOLD}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

# ─────────────────────────────────────────────────────────────────────
# 1. Clone Obsidian vault
# ─────────────────────────────────────────────────────────────────────
section "1/2  Obsidian vault & project repo"
VAULT_DIR="$HOME_DIR/obsidian-vault"
if [ -d "$VAULT_DIR/.git" ]; then
    ok "Obsidian vault already cloned at $VAULT_DIR"
else
    log "Cloning Obsidian vault from GitHub..."
    if git clone https://github.com/trade777888/obsidian-vault.git "$VAULT_DIR" 2>/dev/null; then
        ok "Vault cloned to $VAULT_DIR"
    else
        warn "Vault clone failed (repo may be private — needs GitHub credentials)."
        warn "Clone manually: git clone https://github.com/trade777888/obsidian-vault.git ~/obsidian-vault"
    fi
fi

LAB_DIR="$HOME_DIR/k56c-diagnostic-lab"
if [ -d "$LAB_DIR/.git" ]; then
    ok "Diagnostic lab repo already cloned at $LAB_DIR"
else
    log "Cloning k56c-diagnostic-lab repo..."
    git clone https://github.com/trade777888/k56c-diagnostic-lab.git "$LAB_DIR"
    ok "Repo cloned to $LAB_DIR"
fi

# ─────────────────────────────────────────────────────────────────────
# 2. Claude Code configuration
# ─────────────────────────────────────────────────────────────────────
section "2/2  Claude Code configuration"
CLAUDE_DIR="$HOME_DIR/.claude"
COMMANDS_DIR="$CLAUDE_DIR/commands"
mkdir -p "$COMMANDS_DIR"

cat > "$CLAUDE_DIR/CLAUDE.md" <<'CLAUDEEOF'
# Marek's Global Context — K56C Diagnostic Lab

## Who I Am
- 60 years old, based in Estonia (EET = UTC+2, EEST = UTC+3 in summer)
- Bus driver (main income) + NQ micro futures day trader (goal: quit driving)
- Learning AI tools — enthusiastic but not a sysadmin
- Caring for elderly parents
- English is not my first language — typos and rough phrasing are normal
- I use voice notes while driving — ideas may arrive rough and unpolished

## How to Work With Me
- Simple language — I'm learning, not an expert
- Explain WHY not just HOW
- One step at a time, be encouraging
- Do not correct my typos or grammar

## This Machine — K56C Diagnostic Lab

Hostname: k56c
OS: Linux Mint Cinnamon 22.3
Role: Dedicated automotive diagnostic laptop

This machine runs VirtualBox with 4 Windows VMs, each with a different diagnostic software:
- VM1 — JLR_SDD: JLR SDD latest (Windows 10 Pro 64-bit)
- VM2 — ESItronic: Bosch ESI[tronic] 2.0, full ~100 GB database (Windows 10 Pro 64-bit)
- VM3 — Diagbox_New: Diagbox latest, PSA cars from 2007 (Windows 10 Pro 64-bit)
- VM4 — Diagbox_Old: Diagbox old + Lexia + PP2000, PSA pre-2006 (Windows 7 Pro 32-bit — Lexia is 16-bit)

Project repo: ~/k56c-diagnostic-lab/
GitHub: https://github.com/trade777888/k56c-diagnostic-lab
VMs stored at: ~/vms/
ISOs stored at: ~/vms/isos/

Main VPS: contabo1 (158.220.118.191) — Claude Code also runs there (the orchestrator, "Max")

## Diagnostic Cars
- Peugeot Bipper 2015 (1.2L diesel, reg: 515MPL)
- Jaguar XF Sportbrake 2015 (2.2L diesel, reg: 322KJY)

## Your Role on This Machine
You are the diagnostic lab assistant. Your job is:
- Phase 2: Create and configure the 4 VMs via VBoxManage
- Phase 3: Coach Marek through installing diagnostic software inside each VM
- Phase 4: Help with real-car testing and troubleshooting

Always check ~/k56c-diagnostic-lab/ before starting any VM work so you know current state.

## My Obsidian Vault

Vault path on this machine: ~/obsidian-vault/

Synced to all devices via GitHub Obsidian Git plugin.

### Where to Save Things
- Handover reports and session logs → 700_LOGBOOK/
- Prompts, snippets, commands, AI patterns → 300_REFERENCE/
- Project ideas → 600_PROJECTS/
- Not sure → 000_INBOX/

### Handover Report Rules
- Folder: ~/obsidian-vault/700_LOGBOOK/
- Filename format: YYYY-MM-DD HH:MM - Report Title.md
- Always include time — multiple reports can be saved on the same day

### Git Rule — Always Pull Before Write, Always Commit After Write
Before writing: cd ~/obsidian-vault && git pull
After writing: cd ~/obsidian-vault && git add -A && git commit -m "short description"
The post-commit hook pushes to GitHub automatically.

## My Computer Setup
- K56C (this machine) — diagnostic lab laptop
- Ubuntu VPS contabo1 (158.220.118.191) — main Claude Code orchestrator
- MacBook Air M4, iMac Late 2014, Windows 10 PC, Windows Server 2022, Samsung Galaxy Ultra

## End of Session
When Marek signals he is finishing — "that's all", "done for today", "thanks", "goodbye" — always ask if he wants a handover report. He forgets. Ask every time.
CLAUDEEOF
ok "~/.claude/CLAUDE.md written."

cat > "$COMMANDS_DIR/handover.md" <<'HEOF'
---
description: Generate a handover report and save it to Obsidian 700_LOGBOOK
argument-hint: "[project name, or leave blank to auto-detect]"
---

Review the entire conversation and generate a handover report.

## Step 1 — Project name
Use the argument if provided, otherwise infer from the conversation.

## Step 2 — Report format

# [Project Name] - Handover Report

**Date:** YYYY-MM-DD
**Machine:** K56C Diagnostic Lab
**Project:** [Project Name]

## What We Did Today
[Bullet list of everything accomplished]

## Key Decisions Made
[Decisions and reasoning]

## Files Changed
[Files created or modified — skip if none]

## Next Steps
[Actionable list, written for someone starting fresh]

## Quick Start (Next Session)
[2-3 sentences Marek can paste to restore context instantly]

## Step 3 — Save
Pull first: cd ~/obsidian-vault && git pull
Save to: ~/obsidian-vault/700_LOGBOOK/YYYY-MM-DD HH:MM - [Project Name] - Handover Report.md

## Step 4 — Commit
cd ~/obsidian-vault && git add -A && git commit -m "handover: [Project Name]"

## Step 5 — Confirm
Tell Marek the filename and a one-line summary.
HEOF
ok "~/.claude/commands/handover.md written."

cat > "$COMMANDS_DIR/keep.md" <<'KEOF'
---
description: Save something useful to Marek's Obsidian vault
argument-hint: "[what to save, or leave blank to save the last useful thing]"
---

Identify what should be saved from the current conversation.

Choose the folder:
- 300_REFERENCE/ — prompts, snippets, commands, patterns, anything worth looking up later
- 600_PROJECTS/ — project ideas
- 000_INBOX/ — if unsure

Pull first: cd ~/obsidian-vault && git pull

Create the note at ~/obsidian-vault/[folder]/YYYY-MM-DD - Title.md

Format:
# [Title]
[Content]
## Context
[One sentence on where/why this was discovered]

Commit: cd ~/obsidian-vault && git add -A && git commit -m "keep: [Title]"

Tell Marek what was saved and where.
KEOF
ok "~/.claude/commands/keep.md written."

echo
echo -e "${BOLD}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}${BOLD}  Done!${NC}"
echo -e "${BOLD}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo
echo -e "${BOLD}What was configured:${NC}"
echo "  • ~/.claude/CLAUDE.md         (Claude knows it's on the K56C)"
echo "  • ~/.claude/commands/handover.md  (/handover command)"
echo "  • ~/.claude/commands/keep.md      (/keep command)"
[ -d "$VAULT_DIR/.git" ] && echo "  • ~/obsidian-vault/            (vault ready)"
echo
echo -e "${BOLD}Next steps:${NC}"
echo "  1. Run 'claude' to log into Claude Code (opens a browser)"
echo "  2. Authenticate Tailscale: sudo tailscale up"
echo "  3. Continue with Phase 2 — building the VMs"
echo
