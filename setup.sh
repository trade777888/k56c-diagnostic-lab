#!/usr/bin/env bash
# k56c-diagnostic-lab — setup.sh
# Run on a freshly installed Linux Mint 22.3 (or Ubuntu 24.04) system
# to prepare the host for the diagnostic VM lab.
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/trade777888/k56c-diagnostic-lab/main/setup.sh | bash
#
# What it does:
#   1. Updates the system
#   2. Installs essential tools (curl, git, build tools)
#   3. Installs VirtualBox + Extension Pack
#   4. Adds you to the vboxusers group (for USB passthrough)
#   5. Installs and enables SSH server (for remote access from iMac)
#   6. Installs Tailscale (you authenticate manually later)
#   7. Installs Claude Code (native installer, no Node.js needed)
#   8. Creates the directory structure for VMs and ISOs
#   9. Adds helpful shell aliases (vm-list, vm-start, etc.)
#
# Obsidian vault sync is handled separately (we'll do it after Tailscale is up)
#
# What it does NOT do (you do these manually):
#   - Authenticate Tailscale (privacy: needs your auth key)
#   - Log into Claude Code (opens browser)
#   - Download Windows ISOs (handled in Phase 2)
#   - Create the VMs themselves (Phase 2)

set -euo pipefail

# ─────────────────────────────────────────────────────────────────────
# Colors for readable output
# ─────────────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
BOLD='\033[1m'
NC='\033[0m'

log()  { echo -e "${BLUE}[i]${NC} $*"; }
ok()   { echo -e "${GREEN}[✓]${NC} $*"; }
warn() { echo -e "${YELLOW}[!]${NC} $*"; }
err()  { echo -e "${RED}[✗]${NC} $*" >&2; }
section() { echo; echo -e "${BOLD}═══ $* ═══${NC}"; }

# ─────────────────────────────────────────────────────────────────────
# Safety checks
# ─────────────────────────────────────────────────────────────────────
if [[ $EUID -eq 0 ]]; then
    err "Don't run this script as root or with sudo."
    err "Run as your normal user (marek). It will ask for sudo when needed."
    exit 1
fi

if ! command -v apt &>/dev/null; then
    err "This script requires apt (Linux Mint or Ubuntu)."
    exit 1
fi

if ! sudo -v; then
    err "You need sudo privileges to run this script."
    exit 1
fi

# Keep sudo alive while the script runs
( while true; do sudo -n true; sleep 50; done ) &
SUDO_KEEPALIVE_PID=$!
trap "kill $SUDO_KEEPALIVE_PID 2>/dev/null || true" EXIT

USERNAME="$(whoami)"
HOME_DIR="$HOME"

echo
echo -e "${BOLD}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}  K56C Diagnostic Lab — Host Setup${NC}"
echo -e "${BOLD}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo
log "User:     $USERNAME"
log "Home:     $HOME_DIR"
log "Hostname: $(hostname)"
echo

# ─────────────────────────────────────────────────────────────────────
# 1. System update
# ─────────────────────────────────────────────────────────────────────
section "1/9  System update"
sudo apt update
sudo apt upgrade -y
ok "System packages updated."

# ─────────────────────────────────────────────────────────────────────
# 2. Essential tools
# ─────────────────────────────────────────────────────────────────────
section "2/9  Essential tools"
sudo apt install -y \
    curl wget git \
    build-essential \
    htop \
    unzip zip \
    ca-certificates \
    gnupg lsb-release \
    net-tools \
    rsync \
    samba-client cifs-utils
ok "Essential tools installed."

# ─────────────────────────────────────────────────────────────────────
# 3. VirtualBox + Extension Pack
# ─────────────────────────────────────────────────────────────────────
section "3/9  VirtualBox + Extension Pack"
# Pre-accept the Oracle PUEL license for the Extension Pack
# (otherwise apt hangs waiting for a license-agreement screen)
echo virtualbox-ext-pack virtualbox-ext-pack/license select true \
    | sudo debconf-set-selections
sudo apt install -y virtualbox virtualbox-ext-pack virtualbox-guest-additions-iso
ok "VirtualBox installed: $(VBoxManage --version)"

# ─────────────────────────────────────────────────────────────────────
# 4. Add user to vboxusers (needed for USB passthrough)
# ─────────────────────────────────────────────────────────────────────
section "4/9  USB passthrough permissions"
if groups "$USERNAME" | grep -q vboxusers; then
    ok "Already in vboxusers group."
else
    sudo usermod -aG vboxusers "$USERNAME"
    warn "Added to vboxusers group — you must LOG OUT and LOG IN for this to take effect."
fi

# ─────────────────────────────────────────────────────────────────────
# 5. SSH server (so you can SSH from iMac)
# ─────────────────────────────────────────────────────────────────────
section "5/9  SSH server"
sudo apt install -y openssh-server
sudo systemctl enable --now ssh
ok "SSH running on port 22. Connect from iMac with: ssh $USERNAME@$(hostname -I | awk '{print $1}')"

# ─────────────────────────────────────────────────────────────────────
# 6. Tailscale (install only — you authenticate manually)
# ─────────────────────────────────────────────────────────────────────
section "6/9  Tailscale"
if command -v tailscale &>/dev/null; then
    ok "Tailscale already installed."
else
    curl -fsSL https://tailscale.com/install.sh | sh
    ok "Tailscale installed. Connect later with: sudo tailscale up"
fi

# ─────────────────────────────────────────────────────────────────────
# 7. Claude Code (native installer — no Node.js needed)
# ─────────────────────────────────────────────────────────────────────
section "7/9  Claude Code"
if command -v claude &>/dev/null; then
    ok "Claude Code already installed: $(claude --version 2>/dev/null || echo present)"
else
    curl -fsSL https://claude.ai/install.sh | bash
    ok "Claude Code installed. Run 'claude' in a new terminal to log in."
fi

# Make sure ~/.local/bin is on PATH for current session and future shells
if ! grep -q '.local/bin' "$HOME_DIR/.bashrc"; then
    echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME_DIR/.bashrc"
fi
export PATH="$HOME/.local/bin:$PATH"

# ─────────────────────────────────────────────────────────────────────
# 8. Directory structure
# ─────────────────────────────────────────────────────────────────────
section "8/9  Directory structure"
mkdir -p \
    "$HOME_DIR/vms" \
    "$HOME_DIR/vms/isos" \
    "$HOME_DIR/vms/snapshots" \
    "$HOME_DIR/scripts" \
    "$HOME_DIR/backups"

# Tell VirtualBox to use ~/vms/ as the default machine folder
VBoxManage setproperty machinefolder "$HOME_DIR/vms"

ok "Created:"
echo "    $HOME_DIR/vms/         (VM disks live here)"
echo "    $HOME_DIR/vms/isos/    (Windows / Linux install ISOs)"
echo "    $HOME_DIR/vms/snapshots/"
echo "    $HOME_DIR/scripts/     (helper scripts)"
echo "    $HOME_DIR/backups/     (manual export targets)"

# ─────────────────────────────────────────────────────────────────────
# 9. Useful shell aliases
# ─────────────────────────────────────────────────────────────────────
section "9/9  Shell aliases"
ALIAS_FILE="$HOME_DIR/.bash_aliases"
cat > "$ALIAS_FILE" <<'EOF'
# k56c-diagnostic-lab aliases — managed by setup.sh
alias vm-list='VBoxManage list vms'
alias vm-running='VBoxManage list runningvms'
alias vm-start='function _start(){ VBoxManage startvm "$1" --type gui; }; _start'
alias vm-headless='function _h(){ VBoxManage startvm "$1" --type headless; }; _h'
alias vm-stop='function _stop(){ VBoxManage controlvm "$1" acpipowerbutton; }; _stop'
alias vm-snap='function _snap(){ VBoxManage snapshot "$1" take "$(date +%Y-%m-%d_%H%M)"; }; _snap'
alias vm-snaps='function _s(){ VBoxManage snapshot "$1" list; }; _s'

# Quick navigation
alias cdvms='cd ~/vms'
alias cdscripts='cd ~/scripts'

# System info
alias diskfree='df -h | grep -v tmpfs | grep -v loop'
alias meminfo='free -h'
EOF

# Make sure .bashrc loads .bash_aliases
if ! grep -q 'bash_aliases' "$HOME_DIR/.bashrc"; then
    echo '[ -f ~/.bash_aliases ] && source ~/.bash_aliases' >> "$HOME_DIR/.bashrc"
fi
ok "Aliases written to ~/.bash_aliases (active in new terminals)."

# ─────────────────────────────────────────────────────────────────────
# 10. Clone Obsidian vault
# ─────────────────────────────────────────────────────────────────────
section "10/11  Obsidian vault"
VAULT_DIR="$HOME_DIR/obsidian-vault"
if [ -d "$VAULT_DIR/.git" ]; then
    ok "Obsidian vault already cloned at $VAULT_DIR"
else
    log "Cloning Obsidian vault from GitHub..."
    if git clone https://github.com/trade777888/obsidian-vault.git "$VAULT_DIR" 2>/dev/null; then
        ok "Vault cloned to $VAULT_DIR"
    else
        warn "Vault clone failed (repo may be private — needs GitHub credentials)."
        warn "Clone it manually later: git clone https://github.com/trade777888/obsidian-vault.git ~/obsidian-vault"
    fi
fi

# Clone the diagnostic lab project repo
LAB_DIR="$HOME_DIR/k56c-diagnostic-lab"
if [ -d "$LAB_DIR/.git" ]; then
    ok "Diagnostic lab repo already cloned at $LAB_DIR"
else
    log "Cloning k56c-diagnostic-lab repo..."
    git clone https://github.com/trade777888/k56c-diagnostic-lab.git "$LAB_DIR"
    ok "Repo cloned to $LAB_DIR"
fi

# ─────────────────────────────────────────────────────────────────────
# 11. Claude Code configuration (CLAUDE.md + commands)
# ─────────────────────────────────────────────────────────────────────
section "11/11  Claude Code configuration"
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

# ─────────────────────────────────────────────────────────────────────
# Final summary
# ─────────────────────────────────────────────────────────────────────
echo
echo -e "${BOLD}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}${BOLD}  Setup complete!${NC}"
echo -e "${BOLD}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo
echo -e "${BOLD}What's installed:${NC}"
echo "  • VirtualBox $(VBoxManage --version 2>/dev/null | cut -d_ -f1)"
echo "  • OpenSSH server (running)"
echo "  • Tailscale (not yet authenticated)"
echo "  • Claude Code (not yet logged in)"
echo "  • Claude config: ~/.claude/CLAUDE.md + /handover + /keep commands"
echo
echo -e "${BOLD}Next steps:${NC}"
echo "  1. ${YELLOW}Log out and log back in${NC} (so vboxusers group takes effect)"
echo "  2. Authenticate Tailscale: ${BOLD}sudo tailscale up${NC}"
echo "  3. Log into Claude Code: ${BOLD}claude${NC}  ← just run it, it opens a browser"
echo "  4. From iMac, SSH in: ${BOLD}ssh $USERNAME@$(hostname -I | awk '{print $1}')${NC}"
echo "  5. Continue with Phase 2 (build the VMs)"
echo
