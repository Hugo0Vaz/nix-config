{ pkgs }:

# Open a path (default: current dir) in a new Emacs GUI frame, like `code .`.
# Directories are opened as Projectile projects; files are visited directly.
# Reuses the Emacs daemon; `--alternate-editor=` starts one if none is running.
pkgs.writeShellScriptBin "e" ''
  set -eu
  target="$(realpath -- "''${1:-.}")"
  if [ -d "$target" ]; then
    # Escape for an elisp string literal.
    elisp_path="$(printf '%s' "$target" | sed 's/\\/\\\\/g; s/"/\\"/g')"
    exec emacsclient --create-frame --no-wait --alternate-editor= \
      --eval "(progn (switch-to-buffer \"*scratch*\") (projectile-switch-project-by-name \"$elisp_path\"))"
  fi
  exec emacsclient --create-frame --no-wait --alternate-editor= "$target"
''
