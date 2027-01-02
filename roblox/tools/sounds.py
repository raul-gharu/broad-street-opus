"""Chooses, measures and checks every sound the Roblox game uses, then writes src/client/Sounds.luau.

    python3 roblox/tools/sounds.py            look everything up again, measure it and write the table
    python3 roblox/tools/sounds.py --check    only make sure each one still exists, is free and is by who we think

Everything comes from the two libraries Roblox licenses for any game to use: effects by Pro Sound Effects, music by APM.
Nothing has to be uploaded, bought or credited. Needs ffmpeg and numpy.
"""
import gzip
import json
import os
import subprocess
import sys
import time
import urllib.request

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'src', 'client', 'Sounds.luau')
KEEP = os.environ.get('SOUND_CACHE', '/tmp/rbxaudio')
EFFECTS, MUSIC = 'ProSoundEffects', 'APMOfficial'
RATE = 22050

# cue: (how loud it should come out, in dB, [which recordings], options)
#   snap   start right on the blow instead of on the air before it
#   cut    stop after this many seconds
#   rate   play it faster or slower than recorded
CUES = {
    # blows
    'punch': (-13, [9117969687, 9117969990, 9117970227, 9117969584], dict(snap=1)),
    'kick': (-12, [9117969717, 9117969892], dict(snap=1, rate=0.84)),
    'elbow': (-13, [9117969878, 9117970193], dict(snap=1, rate=1.08)),
    'knee': (-12, [9113524237, 9113524447], dict(snap=1)),
    'bat': (-12, [9120888980], dict(snap=1, rate=0.9)),
    'baton': (-13, [9113516204, 9120886741], dict(snap=1)),
    'slam': (-10, [9113535048], dict(snap=1, rate=0.9)),
    'whip': (-12, [9117970193], dict(snap=1, rate=1.2)),
    'blade': (-14, [9113449585, 9126013382], dict(snap=1)),
    'body': (-13, [9113535176], dict(snap=1, cut=0.5)),
    'crit': (-14, [9113963111, 9117971636], dict(snap=1, cut=0.7)),
    'ko': (-9, [9114036511], dict(snap=1)),
    'hurt': (-17, [9116451739, 9125651373], dict(snap=1)),
    'block': (-16, [9113820124, 9113534863], dict(snap=1, cut=0.3)),
    'clank': (-13, [9119072660, 9116224192], dict(snap=1, cut=0.8)),
    'guardbreak': (-10, [9119915230], dict(snap=1)),
    # air
    'whoosh': (-17, [9126013382, 9126013644], dict(cut=0.35)),
    'whooshbig': (-16, [9120728815, 9120728883, 9120729007], dict()),
    'dash': (-16, [9126229255], dict(cut=0.6)),
    'jump': (-20, [9120704978], dict()),
    'pull': (-15, [9113080265], dict()),
    # warnings
    'tell': (-22, [9126041608], dict(snap=1, rate=1.25)),
    'tellbig': (-17, [9119834423], dict(snap=1, rate=0.9)),
    'aim': (-18, [9113399926], dict(snap=1)),
    'glint': (-15, [9125644410], dict(rate=1.2)),
    # feet and floor
    'land': (-20, [9114523358, 9114523345], dict(snap=1)),
    'fall': (-14, [9113480915, 9113481839], dict(snap=1)),
    'stomp': (-13, [9125404769], dict(snap=1, cut=0.55)),
    'grab': (-15, [9113482967], dict(snap=1, cut=0.3)),
    'charge': (-14, [9126229409], dict(rate=0.75)),
    'quake': (-8, [9125484709], dict(snap=1, cut=2.2)),
    'crash': (-9, [9116546594], dict(snap=1, cut=2.4)),
    'crack': (-18, [9125869504, 9125869495], dict(snap=1)),
    # the gun
    'shot': (-10, [9117402631], dict(snap=1, cut=0.9)),
    'shotfoe': (-13, [9117396996], dict(snap=1, cut=0.8)),
    'casing': (-24, [9113105142, 9113105344], dict(snap=1)),
    'dry': (-20, [9112910701], dict(snap=1)),
    'cock': (-17, [9117396156], dict(snap=1)),
    'mag': (-17, [9113104176], dict()),
    # the street
    'woodhit': (-15, [9120886741], dict(snap=1)),
    'woodbreak': (-11, [9126242477, 9126242455], dict(snap=1)),
    'metalhit': (-14, [9116524438], dict(snap=1, cut=0.7)),
    'metalbreak': (-11, [9116546067], dict(snap=1)),
    'plastichit': (-16, [9113720101], dict(snap=1)),
    'plasticbreak': (-12, [9117447963], dict(snap=1)),
    'tile': (-14, [9119189704, 9114593452], dict(snap=1, cut=1.0)),
    'bolt': (-9, [9126069487], dict(snap=1, cut=3.0)),
    'thunder': (-16, [9120021818], dict()),
    'trambell': (-14, [9125485591], dict(snap=1, rate=0.8)),
    'trampass': (-9, [9126230781], dict(rate=0.8)),
    # him, and how he is doing
    'eat': (-16, [9113660664], dict(snap=1)),
    'cash': (-17, [9113849731], dict(snap=1, cut=0.9)),
    'surge': (-9, [9120769331], dict(cut=2.4)),
    'focusend': (-16, [9119228137], dict(rate=0.7)),
    'ready': (-16, [9126073001], dict(snap=1)),
    'tier': (-16, [9113827650], dict()),
    'rank': (-19, [9126116299], dict(snap=1)),
    'perfect': (-14, [9116224196], dict(snap=1, cut=1.2, rate=1.2)),
    'go': (-17, [9116224192], dict(snap=1, cut=1.2, rate=0.9)),
    'down': (-9, [9125484743], dict(snap=1, rate=0.8)),
    'clear': (-13, [9114630421], dict(snap=1)),
    # them
    'sting': (-9, [9125484511], dict(snap=1)),
    'roar': (-12, [9114628620], dict(rate=1.15)),
    'rasp': (-13, [9125905515, 9125905538], dict(cut=1.3)),
    'laugh': (-15, [9116239118], dict(cut=2.2)),
    'powerdown': (-11, [9125925576], dict(rate=0.8)),
    'powerup': (-13, [9119727134], dict(snap=1, rate=0.8)),
    'unsheathe': (-15, [9119751240], dict(cut=1.0)),
    # menus and messages
    'move': (-22, [9119717523], dict(snap=1)),
    'ok': (-18, [9126116299], dict(snap=1, rate=0.8)),
    'swish': (-22, [9120705181], dict()),
    'blip': (-26, [9113400139], dict(snap=1, cut=0.08)),
    'buzz': (-20, [9113397572], dict(snap=1, cut=0.8)),
}

# where: (loudness in dB over the whole track, recording)
TRACKS = {
    'title': (-23, 1838873484),
    'park': (-22, 1847401133),
    'parkboss': (-21, 1837113614),
    'bullring': (-22, 9041936543),
    'bullringboss': (-21, 1847862253),
    'digbeth': (-22, 1837680348),
    'digbethboss': (-21, 1841236028),
    'erdington': (-23, 9042159897),
    'erdingtonboss': (-21, 1837865409),
    'ladypool': (-22, 9047601010),
    'ladypoolboss': (-21, 9047601655),
    'broad': (-22, 9041936757),
    'broadboss': (-20, 1839689100),
    'ending': (-22, 1838652471),
}

# the street itself, under everything
AIR = {
    'park': (-36, 9116969962),
    'bullring': (-31, 9112905863),
    'digbeth': (-35, 9112759731),
    'erdington': (-33, 9113286969),
    'ladypool': (-32, 9112906151),
    'broad': (-29, 9112853070),
}


def fetch(url: str) -> bytes:
    for go in range(4):
        try:
            data = urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'}), timeout=40).read()
            return gzip.decompress(data) if data[:2] == b'\x1f\x8b' else data
        except OSError as err:
            last = err
            time.sleep(1 + 2 * go)
    raise SystemExit(f'could not fetch {url}: {last}')


def look_up(ids: list[int]) -> dict[int, dict]:
    found = {}
    for i in range(0, len(ids), 40):
        page = fetch('https://apis.roblox.com/toolbox-service/v1/items/details?assetIds=' + ','.join(map(str, ids[i : i + 40])))
        for item in json.loads(page)['data']:
            found[item['asset']['id']] = item
    return found


def load(asset: int) -> np.ndarray:
    os.makedirs(KEEP, exist_ok=True)
    path = os.path.join(KEEP, f'{asset}.bin')
    if not os.path.exists(path) or os.path.getsize(path) < 200:
        with open(path, 'wb') as f:
            f.write(fetch(f'https://assetdelivery.roblox.com/v1/asset/?id={asset}'))
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-ac', '1', '-ar', str(RATE), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32)


def smooth(x: np.ndarray, seconds: float) -> np.ndarray:
    w = max(1, min(int(RATE * seconds), len(x)))
    return np.sqrt(np.convolve(x * x, np.ones(w) / w, 'same'))


def measure(x: np.ndarray, snap: bool) -> tuple[float, float]:
    """Where to start playing, in seconds, and how loud the loudest tenth of a second is, in dB."""
    e = smooth(x, 0.004)
    start = int(np.argmax(e > e.max() * (0.45 if snap else 0.08)))
    return max(0.0, start / RATE - (0.008 if snap else 0.02)), float(20 * np.log10(smooth(x, 0.1).max() + 1e-9))


def gain(want: float, have: float) -> float:
    return round(float(min(8, 10 ** ((want - have) / 20))), 3)


def main() -> None:
    all_ids = sorted({i for _, ids, _ in CUES.values() for i in ids} | {i for _, i in TRACKS.values()} | {i for _, i in AIR.values()})
    facts = look_up(all_ids)
    music = {i for _, i in TRACKS.values()}
    wrong = []
    for i in all_ids:
        item = facts.get(i)
        if not item:
            wrong.append(f'{i} is not in the library')
            continue
        who, free = item['creator']['name'], item.get('fiatProduct', {}).get('isFree')
        if who != (MUSIC if i in music else EFFECTS):
            wrong.append(f'{i} {item["asset"]["name"]} is by {who}')
        if not free:
            wrong.append(f'{i} {item["asset"]["name"]} is not free')
    if wrong:
        raise SystemExit('\n'.join(wrong))
    print(f'{len(all_ids)} recordings, all free, all by {EFFECTS} or {MUSIC}')
    if '--check' in sys.argv:
        return

    name = lambda i: facts[i]['asset']['name'].replace(' (SFX)', '').strip()
    out = [
        '--!strict',
        '-- Every sound in the game. Written by tools/sounds.py, so change that and run it again rather than editing this.',
        '-- Effects are by Pro Sound Effects and music is by APM, both licensed by Roblox for any game to use.',
        '',
        'export type Take = { id: number, at: number, vol: number }',
        'export type Cue = { takes: { Take }, rate: number?, cut: number? }',
        '',
        'local cues: { [string]: Cue } = {',
    ]
    for cue, (want, ids, o) in CUES.items():
        rows = []
        for i in ids:
            at, loud = measure(load(i), bool(o.get('snap')))
            rows.append(f'\t\t\t{{ id = {i}, at = {at:.3f}, vol = {gain(want, loud)} }}, -- {name(i)}')
        more = ''.join(f'\t\t{k} = {o[k]},\n' for k in ('rate', 'cut') if k in o)
        out += [f'\t{cue} = {{', '\t\ttakes = {', *rows, '\t\t},']
        if more:
            out.append(more.rstrip('\n'))
        out.append('\t},')
    out += ['}', '', 'local tracks: { [string]: Take } = {']
    for where, (want, i) in TRACKS.items():
        x = load(i)
        at = int(np.argmax(np.abs(x) > 0.01)) / RATE
        out.append(f'\t{where} = {{ id = {i}, at = {max(0, at - 0.01):.3f}, vol = {gain(want, 20 * np.log10(np.sqrt((x**2).mean()) + 1e-9))} }}, -- {name(i)}, {len(x) / RATE:.0f} s')
    out += ['}', '', 'local air: { [string]: Take } = {']
    for where, (want, i) in AIR.items():
        x = load(i)
        out.append(f'\t{where} = {{ id = {i}, at = 0, vol = {gain(want, 20 * np.log10(np.sqrt((x**2).mean()) + 1e-9))} }}, -- {name(i)}, {len(x) / RATE:.0f} s')
    out += ['}', '', 'return { cues = cues, tracks = tracks, air = air }', '']
    with open(OUT, 'w') as f:
        f.write('\n'.join(out))
    print(f'wrote {os.path.relpath(OUT)}: {len(CUES)} cues, {len(TRACKS)} tracks, {len(AIR)} streets')


if __name__ == '__main__':
    main()
