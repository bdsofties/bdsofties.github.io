#!/usr/bin/env bash
# Renders the website screenshots straight from the game repos on GitHub.
#   tools/shots/make_shots.sh [wk] [idle] [darkstep] [rpg]   (no args = all four)
# Needs: git, curl, unzip, xvfb-run, python3 with Pillow. Downloads Godot once into $SHOTS_CACHE.
# Writes the final webp files into shots/ of this repo; raw PNGs stay in $SHOTS_CACHE/out/<game>.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
SITE="$(cd "$HERE/../.." && pwd)"
CACHE="${SHOTS_CACHE:-/tmp/bds-shots}"
GODOT_VERSION="${GODOT_VERSION:-4.7.2-stable}"
OWNER="${SHOTS_OWNER:-bdsofties}"
GAMES=("$@")
[ ${#GAMES[@]} -eq 0 ] && GAMES=(wk idle darkstep rpg)
mkdir -p "$CACHE"

GODOT="$CACHE/godot/Godot_v${GODOT_VERSION}_linux.x86_64"
if [ ! -x "$GODOT" ]; then
  echo "== downloading Godot $GODOT_VERSION"
  curl -sSfL -o "$CACHE/godot.zip" \
    "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_linux.x86_64.zip"
  unzip -oq "$CACHE/godot.zip" -d "$CACHE/godot"
fi

# Fresh shallow checkout of a game repo's main branch (or $BRANCH_<game>).
checkout() {
  local repo="$1" branch="$2" dir="$CACHE/src/$1"
  if [ -d "$dir/.git" ]; then
    git -C "$dir" fetch -q --depth 1 origin "$branch"
    git -C "$dir" checkout -q -f FETCH_HEAD
    git -C "$dir" clean -qfdx -e .godot
  else
    mkdir -p "$CACHE/src"
    git clone -q --depth 1 --branch "$branch" "https://github.com/$OWNER/$repo" "$dir"
  fi
  echo "$dir"
}

# Run Godot with a clean user:// so no old save leaks into the shots.
run_godot() {
  local dir="$1"; shift
  local home="$CACHE/home/$(basename "$dir")"
  rm -rf "$home"; mkdir -p "$home"
  HOME="$home" XDG_DATA_HOME="$home/data" XDG_CONFIG_HOME="$home/config" \
    timeout 600 "$GODOT" --headless --path "$dir" --import >/dev/null 2>&1 || true
  HOME="$home" XDG_DATA_HOME="$home/data" XDG_CONFIG_HOME="$home/config" \
    timeout 600 xvfb-run -a -s "-screen 0 1920x1920x24" "$GODOT" --path "$dir" "$@" 2>&1 \
    | grep -E "^saved|SCRIPT ERROR|Parse Error" || true
}

for game in "${GAMES[@]}"; do
  out="$CACHE/out/$game"
  rm -rf "$out"; mkdir -p "$out"
  case "$game" in
    wk)
      dir=$(checkout warring-kingdoms "${BRANCH_wk:-main}")
      cp "$HERE/wk_shots.gd" "$dir/_web_shots.gd"
      run_godot "$dir" --rendering-driver opengl3 --resolution 1920x1080 \
        --script res://_web_shots.gd -- "$out"
      ;;
    idle)
      dir=$(checkout idle-kingdoms "${BRANCH_idle:-main}")
      cp "$HERE/idle_shots.gd" "$dir/_web_shots.gd"
      # Register the shot script as the last autoload of this scratch checkout.
      python3 - "$dir/project.godot" <<'PY'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "WebShots=" not in s:
    s = s.replace("[autoload]\n", "[autoload]\n", 1)
    head, _, rest = s.partition("[autoload]\n")
    lines = rest.split("\n")
    i = 0
    while i < len(lines) and not lines[i].startswith("["):
        i += 1
    while i > 0 and lines[i - 1].strip() == "":
        i -= 1
    lines.insert(i, 'WebShots="*res://_web_shots.gd"')
    s = head + "[autoload]\n" + "\n".join(lines)
open(p, "w", encoding="utf-8").write(s)
PY
      run_godot "$dir" --rendering-driver opengl3 --rendering-method gl_compatibility \
        --resolution 1080x1920 -- "$out"
      ;;
    darkstep)
      dir=$(checkout darkstep "${BRANCH_darkstep:-main}")
      cp "$HERE/darkstep_shots.gd" "$dir/_web_shots.gd"
      run_godot "$dir" --rendering-driver opengl3 --rendering-method gl_compatibility \
        --resolution 1080x1920 --script res://_web_shots.gd -- "$out"
      ;;
    rpg)
      dir=$(checkout ebon-threads-rpg "${BRANCH_rpg:-main}")
      cp "$HERE/rpg_shots.gd" "$dir/_web_shots.gd"
      run_godot "$dir" --rendering-driver opengl3 --rendering-method gl_compatibility \
        --resolution 1920x1080 --script res://_web_shots.gd -- "$out"
      ;;
    *) echo "unknown game: $game (use wk, idle, darkstep, rpg)"; exit 1 ;;
  esac
  python3 "$HERE/finish.py" "$game" "$out" "$SITE/shots"
done
