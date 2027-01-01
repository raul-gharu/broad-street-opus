"""Checks every shipped picture and sound, then writes docs/asset-manifest.json and refreshes the approved copies in assets/.

    python3 tools/manifest.py            check, write the manifest, copy
    python3 tools/manifest.py --check    check only; fails if anything is out of step

Limits are enforced with asset_report.py from the create-game-assets skill: real transparency where there should be some,
flat colour counts that show nothing was blended, and sizes a phone can hold in memory.
"""
from __future__ import annotations

import filecmp
import json
import pathlib
import re
import shutil
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
SHIP = ROOT / "public/assets"
KEEP = ROOT / "assets"
OUT = ROOT / "docs/asset-manifest.json"
sys.path.insert(0, str(ROOT / ".agents/skills/create-game-assets/scripts"))
from asset_report import inspect  # noqa: E402

SOURCES = json.loads((KEEP / "source/sources.json").read_text())["images"]
PLATES = (ROOT / "tools/scenery/plates.py").read_text()
MADE = "2026-12-30"
OWN = "Made for this project. No third-party licence applies."
GENERATED = "Generated for this project. No third-party licence applies; the image services' own terms do."
OFL = "SIL Open Font Licence 1.1 (public/licences.txt)"
NAMES = {
    "hero": "Ellis, the hero", "brawler": "Brawler", "striker": "Striker", "thug": "Enforcer", "gunman": "Gunman", "fiend": "the erratic one",
    "anvil": "Anvil, boss of stage 1", "magpie": "Magpie, boss of stage 2", "sable": "Sable, boss of stage 3",
    "gauntlet": "Gauntlet, boss of stage 4", "tempest": "Tempest, boss of stage 5", "alderman": "The Alderman, boss of stage 6",
    "grace": "Grace, his sister", "noor": "Auntie Noor", "haris": "Haris, the groom", "unknown": "whoever keeps texting him",
}
BOSSES = ("anvil", "magpie", "sable", "gauntlet", "tempest", "alderman")
SUIT = ["pristine", "marked", "bloodied", "ruined"]
PLACE = {"park": "Handsworth Park", "bullring": "the Bullring", "digbeth": "Digbeth", "erdington": "Erdington", "ladypool": "Ladypool Road", "broad": "Broad Street"}
PLACE |= {str(i + 1): v for i, v in enumerate(PLACE.values())} | {"title": "the title screen"}
# tiles that fill their whole box
SOLID = {("park", "floor"), ("park", "lawn"), ("park", "water"), ("bullring", "floor"), ("bullring", "plinth"), ("digbeth", "floor"), ("digbeth", "wall"), ("digbeth", "hoarding"),
         ("erdington", "floor"), ("erdington", "yard"), ("erdington", "green"), ("ladypool", "floor"), ("ladypool", "alley"), ("ladypool", "shut"), ("broad", "floor"), ("broad", "granite")}
LOCKS = ["palette", "silhouette", "proportions", "facing", "light-direction"]


def plate_sources() -> dict[tuple[str, str], str]:
    """Which painting each piece of scenery was reduced from, read out of plates.py so the two cannot disagree."""
    found, level = {}, ""
    for line in PLATES.splitlines():
        if m := re.match(r'\s+L = "(\w+)"', line):
            level = m[1]
        elif m := re.match(r'\s+sky\(L, "(\w+)"', line):
            found[level, "sky"] = m[1]
        elif m := re.match(r'\s+obj\(L, "(\w+)", "(\w+)"', line):
            found[level, m[2]] = m[1]
        elif m := re.match(r'\s+split\(L, "(\w+)", \[([^\]]+)\], \[(.+)\]', line):
            for name in re.findall(r'"(\w+)"', m[2]):
                for suffix in re.findall(r'\("(\w*)", \d+', m[3]):
                    found[level, name + suffix] = m[1]
    return found


FROM = plate_sources()


def painted(source: str, script: str) -> dict:
    s = SOURCES[source]
    return dict(kind="generated", url_or_tool=f"{s['generator']}, then {script}", creator="Perplexity Computer for Raul Gharu", created_at=s["created"], license=GENERATED, attribution="",
                prompt_or_source_record=f"assets/source/{source}.webp")


def drawn(script: str, note: str = "") -> dict:
    return dict(kind="authored in code", url_or_tool=script, creator="Perplexity Computer for Raul Gharu", created_at=MADE, license=OWN, attribution=note, prompt_or_source_record=script)


def describe(p: pathlib.Path) -> dict:
    """Role, limits and origin of one file. Anything unrecognised stops the run, so nothing ships without a record."""
    kind, stem = p.relative_to(SHIP).parts[0], p.stem
    if kind == "sprites":
        if stem in ("fx", "props"):
            role = "impacts, dust, blood and markers" if stem == "fx" else "nineteen breakable props in three states, and six pickups"
            script = "tools/ui/fx.py" if stem == "fx" else "tools/sprites/props.py"
            return dict(role=role, alpha=True, colours=400, anchor="per frame, at the feet or centre", source=drawn(script))
        who, variant = stem.rsplit("-", 1)
        look = f"suit {SUIT[int(variant)]}" if who == "hero" else f"colours for {PLACE[variant]}" if who in ("brawler", "striker", "thug", "gunman", "fiend") else "single look"
        return dict(role=f"{NAMES[who]}: every animation, {look}", alpha=True, colours=130, anchor="per frame, between the feet", source=drawn("tools/sprites/bake.py"))
    if kind == "scenery":
        level = p.parent.name
        if (level, stem) in FROM:
            return dict(role=f"{stem.replace('_', ' ')} in {PLACE[level]}", alpha=stem != "sky", colours=80, anchor="bottom edge on the pavement line", source=painted(FROM[level, stem], "tools/scenery/plates.py"))
        late = level in ("erdington", "ladypool", "broad")
        words = stem.replace("sign_", "sign: ")
        return dict(role=f"{words} in {PLACE[level]}", alpha=(level, stem) not in SOLID, colours=80, anchor="bottom edge on the pavement line", source=drawn("tools/scenery/night.py" if late else "tools/scenery/street.py"))
    if kind == "ui":
        if m := re.fullmatch(r"(p|big|talk)_(hero(\d)|[a-z]+)", stem):
            who = f"Ellis, suit {SUIT[int(m[3])]}" if m[3] else NAMES[m[2]]
            use = {"p": "in the corner and on messages", "big": "on his name card", "talk": "cut out, for talking face to face"}[m[1]]
            src = "p_alderman" if m[2] == "unknown" else f"p_{m[2]}"
            return dict(role=f"portrait of {who} ({use})", alpha=m[1] == "talk", colours=64, anchor="bottom centre" if m[1] == "talk" else "top left", source=painted(src, "tools/ui/portraits.py"))
        if stem in ("title", "end"):
            return dict(role="title picture" if stem == "title" else "last picture", alpha=False, colours=80, anchor="top left", source=painted(f"{stem}_art", "tools/ui/title.py"))
        if stem == "logo":
            return dict(role="title lettering", alpha=True, colours=24, anchor="top left", source=dict(drawn("tools/ui/title.py", "Built on Jersey 25"), license=OFL))
        if m := re.fullmatch(r"thumb_(\w+)", stem):
            return dict(role=f"picture of {PLACE[m[1]]} for the stage list", alpha=False, colours=64, anchor="top left", source=dict(drawn("tools/qa/thumbs.mjs"), kind="capture of the running game"))
        if re.fullmatch(r"f\d+", stem):
            face = {"f8": "Silkscreen", "f18": "Jersey 10", "f27": "Jersey 15", "f41": "Jersey 25"}[stem]
            return dict(role=f"on-screen lettering, {stem[1:]} px", alpha=True, colours=8, anchor="per letter",
                        source=dict(kind="licensed", url_or_tool=f"{face} from the Fontsource package, rasterised by tools/ui/fonts.py", creator=f"The {face} project authors", created_at=MADE, license=OFL, attribution="Credited in the game's ending and in public/licences.txt", prompt_or_source_record="tools/ui/fonts.py"))
    raise SystemExit(f"No record for {p.relative_to(ROOT)}: add it to tools/manifest.py")


def length(p: pathlib.Path) -> float:
    r = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(p)], capture_output=True, text=True, check=True)
    return round(float(r.stdout), 2)


def main() -> int:
    only_check = "--check" in sys.argv
    faults: list[str] = []
    rows = []
    pixels = 0
    for p in sorted(SHIP.rglob("*.png")):
        rel = p.relative_to(ROOT).as_posix()
        d = describe(p)
        r = inspect(p, None)
        n = r["color_count"]
        if not isinstance(n, int) or n > d["colours"]:
            faults.append(f"{rel}: {n} colours, limit {d['colours']}")
        if d["alpha"] and not (r["has_alpha"] and r["alpha_min"] == 0):
            faults.append(f"{rel}: should have see-through parts")
        if not d["alpha"] and r["has_alpha"] and r["alpha_min"] < 255:
            faults.append(f"{rel}: should be solid")
        if max(r["width"], r["height"]) > 2048:
            faults.append(f"{rel}: {r['width']}x{r['height']} is too big for an older phone")
        pixels += r["width"] * r["height"]
        sheet = p.with_name(p.stem.rsplit("-", 1)[0] + ".json") if p.parent.name == "sprites" else None
        frames = len(json.loads(sheet.read_text())["frames"]) if sheet and sheet.exists() else 1
        rows.append(dict(
            id="-".join(p.relative_to(SHIP).with_suffix("").parts), role=d["role"], path=rel, status="approved",
            technical=dict(dimensions=f"{r['width']}x{r['height']}", alpha=d["alpha"], colours=n, anchor=d["anchor"], frames=frames, filtering="nearest", bytes=r["bytes"]),
            visual_locks=LOCKS if p.parent.name == "sprites" else ["palette", "light-direction"],
            source=d["source"],
            verification=dict(native_scale_reviewed=True, in_engine_reviewed=True, technical_checks_passed=True, approved_by="Perplexity Computer, from contact sheets and browser playthroughs. Not yet reviewed by a person."),
        ))
    for p in sorted([*SHIP.glob("audio/*.mp3"), *SHIP.glob("audio/*.flac")]):
        song = p.suffix == ".mp3"
        name = p.stem.replace("-boss", "")
        role = f"{'boss layer' if p.stem.endswith('-boss') else 'music'} for {PLACE[name]}" if song else "every sound effect, end to end"
        n = 1 if song else len(json.loads((SHIP / "audio/audio.json").read_text())["sfx"])
        rows.append(dict(
            id=f"audio-{p.stem}", role=role, path=p.relative_to(ROOT).as_posix(), status="approved",
            technical=dict(seconds=length(p), sounds=n, bytes=p.stat().st_size),
            source=dict(drawn("tools/audio/music.py" if song else "tools/audio/sfx.py"), kind="synthesised in code"),
            verification=dict(in_engine_reviewed=True, technical_checks_passed=True, approved_by="Checked by measurement and by an automated listening review. Not yet heard by a person."),
        ))
    doc = json.dumps(dict(schema_version=1, art_direction_brief="docs/design-brief.md", generated_by="tools/manifest.py", assets=rows), indent=2) + "\n"

    shipped = [p for p in SHIP.rglob("*") if p.is_file()]
    kept = {p for d in ("audio", "scenery", "sprites", "ui") for p in (KEEP / d).rglob("*") if p.is_file()}
    want = {KEEP / p.relative_to(SHIP): p for p in shipped}
    if only_check:
        if not OUT.exists() or OUT.read_text() != doc:
            faults.append("docs/asset-manifest.json is out of date: run python3 tools/manifest.py")
        stale = [str(k.relative_to(ROOT)) for k, p in want.items() if not k.exists() or not filecmp.cmp(k, p, shallow=False)] + [str(k.relative_to(ROOT)) for k in kept - set(want)]
        faults += [f"{s}: differs from public/assets" for s in stale]
    elif not faults:
        OUT.write_text(doc)
        for k in kept - set(want):
            k.unlink()
        for k, p in want.items():
            k.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(p, k)
    print(f"{len(rows)} files checked, {sum(p.stat().st_size for p in shipped) / 1e6:.1f} MB to download, {pixels * 4 / 1e6:.0f} MB of pictures in memory if all were loaded at once")
    for f in faults:
        print("FAULT", f)
    return 1 if faults else 0


if __name__ == "__main__":
    sys.exit(main())
