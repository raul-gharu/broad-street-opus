#!/usr/bin/env bash
# Rebuilds every picture and sound in public/assets from the sources in this repository.
#
#   npm run art              everything (about 20 minutes on two cores)
#   npm run art -- sprites   one part: sprites, scenery, ui or audio
#
# Needs Python 3.11+, gcc and ffmpeg. The first run makes its own Python environment in .venv.
set -euo pipefail
cd "$(dirname "$0")/.."

for tool in python3 gcc ffmpeg; do
  command -v "$tool" >/dev/null || { echo "Please install $tool first." >&2; exit 1; }
done
[ -d node_modules/@fontsource ] || { echo "Run npm ci first: the lettering comes from there." >&2; exit 1; }

if python3 -c 'import numpy, scipy, PIL, fontTools, brotli' 2>/dev/null; then
  PY=python3
else
  [ -x .venv/bin/python ] || python3 -m venv .venv
  .venv/bin/python -m pip install --quiet --disable-pip-version-check -r tools/requirements.txt
  PY="$PWD/.venv/bin/python"
fi

parts=("$@")
[ ${#parts[@]} -gt 0 ] || parts=(sprites scenery ui audio)

for part in "${parts[@]}"; do
  echo "== $part"
  case "$part" in
    sprites)
      # 3D body rigs posed by hand, lit once, then reduced to pixels with forge_hibit's rules
      "$PY" tools/sprites/bake.py hero brawler striker thug gunman fiend anvil magpie sable gauntlet tempest alderman
      "$PY" tools/sprites/props.py
      "$PY" tools/ui/fx.py
      ;;
    scenery)
      # painted landmarks from assets/source, then floors and furniture drawn in code
      "$PY" tools/scenery/plates.py
      "$PY" tools/scenery/street.py
      "$PY" tools/scenery/night.py
      ;;
    ui)
      "$PY" tools/ui/fonts.py
      "$PY" tools/ui/portraits.py
      "$PY" tools/ui/title.py
      # the stage pictures are cropped from the running game: npm run build, npm run preview, then
      #   node tools/qa/thumbs.mjs && python3 tools/ui/thumbs.py
      ;;
    audio)
      "$PY" tools/audio/sfx.py
      "$PY" tools/audio/music.py
      ;;
    *) echo "Unknown part: $part (sprites, scenery, ui or audio)" >&2; exit 1 ;;
  esac
done
echo "== manifest"
"$PY" tools/manifest.py
echo "Done. npm run check makes sure the game can still find everything it needs."
