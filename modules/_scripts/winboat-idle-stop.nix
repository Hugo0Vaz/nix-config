{ pkgs }:

# Stops the WinBoat container once no FreeRDP session has been connected to it
# for IDLE_MINUTES. Meant to run from a periodic systemd user timer;
# `winboat-launch` starts the container again on demand.
pkgs.writeShellScriptBin "winboat-idle-stop" ''
  set -euo pipefail

  CONTAINER="WinBoat"
  IDLE_MINUTES="''${WINBOAT_IDLE_MINUTES:-10}"
  STATE_DIR="''${XDG_RUNTIME_DIR:-/tmp}/winboat-idle-stop"
  STAMP="$STATE_DIR/last-active"
  PGREP="${pkgs.procps}/bin/pgrep"

  mkdir -p "$STATE_DIR"

  running="$(docker inspect -f '{{.State.Running}}' "$CONTAINER" 2>/dev/null || echo false)"
  if [[ "$running" != "true" ]]; then
    rm -f "$STAMP"
    exit 0
  fi

  now="$(date +%s)"

  # Any FreeRDP client talking to the local container counts as activity
  # (RemoteApp windows from winboat-launch and the WinBoat GUI alike).
  if "$PGREP" -f '[wx]?freerdp.*/v:127\.0\.0\.1' >/dev/null 2>&1; then
    echo "$now" > "$STAMP"
    exit 0
  fi

  # First time we see it idle: start the clock now.
  if [[ ! -f "$STAMP" ]]; then
    echo "$now" > "$STAMP"
    exit 0
  fi

  last="$(cat "$STAMP")"
  if (( now - last >= IDLE_MINUTES * 60 )); then
    echo "WinBoat idle for ''${IDLE_MINUTES} min; stopping container."
    docker stop "$CONTAINER" >/dev/null
    rm -f "$STAMP"
  fi
''
