#!/usr/bin/env bash
set -euo pipefail

# IRON BREACH — SteamPipe Upload Helper
# Usage: STEAM_USER=your_build_account ./steam/upload_to_steam.sh
# (Use a dedicated Steamworks build account with Steam Guard enabled; never hardcode passwords.)

if [[ -z "${STEAM_USER:-}" ]]; then
  echo "Usage: STEAM_USER=<steam_build_account> $0"
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
mkdir -p "${SCRIPT_DIR}/output"

echo "Uploading IRON BREACH Windows & Linux/Steam Deck depots via steamcmd..."
steamcmd +login "${STEAM_USER}" +run_app_build "${SCRIPT_DIR}/app_build.vdf" +quit
