#!/usr/bin/env python3
"""Encode the keys the app plays, from the cut sounds (ADR 0358 D6).

The chords play Meta Piano's medium strength: the 17 `keys_*_m.wav` notes that `scripts/cut-sounds.py`
cut (ADR 0357), three semitones apart from C2 to C6. This encodes each as AAC at 128 kbps with
`afconvert` (macOS), which keeps the encoder's priming in the file, so every note decodes at its
original length with its sound starting on the same sample. It writes them to `Pocket/Resources/Keys/`
with `keys-provenance.json`, which traces each shipped file to the cut file and the library it came from.

The cut WAVs and the libraries stay out of the repo (ADR 0357 D2); the shipped files are in it, made
again by running this.

Usage:  python3 -I scripts/encode-keys.py ~/Documents/redmoon-sound-sources/cut
"""
import datetime
import hashlib
import json
import pathlib
import subprocess
import sys

REPO = pathlib.Path(__file__).resolve().parent.parent
OUT = REPO / "Pocket" / "Resources" / "Keys"
RECORDED = range(36, 85, 3)
NAMES = {0: "c", 3: "eb", 6: "fs", 9: "a"}
ENCODE = ["-f", "m4af", "-d", "aac", "-b", "128000"]
LIBRARY = "metapiano"


def name(midi):
    return f"keys_{NAMES[midi % 12]}{midi // 12 - 1}_m"


def sha256(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def frames(path):
    """The frames a file decodes to, as `afinfo` reports them: an AAC file's valid frames, with its
    priming and remainder left out, or a WAV's packets, one frame each."""
    info = subprocess.run(["afinfo", str(path)], check=True, capture_output=True, text=True).stdout
    for line in info.splitlines():
        words = line.split()
        if "valid" in words and "frames" in words:
            return int(words[1])
    for line in info.splitlines():
        if line.strip().startswith("audio packets:") and path.suffix == ".wav":
            return int(line.split(":")[1])
    raise SystemExit(f"afinfo gave no frame count for {path}")


def main():
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    cut = pathlib.Path(sys.argv[1]).expanduser().resolve()
    source = json.loads((cut / "provenance.json").read_text())
    entries = {entry["file"]: entry for entry in source["files"]}
    library = source["libraries"][LIBRARY]
    OUT.mkdir(parents=True, exist_ok=True)

    files = []
    for midi in RECORDED:
        wav = cut / "keys" / f"{name(midi)}.wav"
        entry = entries.get(f"keys/{wav.name}")
        if entry is None or not wav.exists():
            raise SystemExit(f"missing from the cut: keys/{wav.name}")
        if sha256(wav) != entry["sha256"]:
            raise SystemExit(f"keys/{wav.name} no longer matches the cut's provenance")
        m4a = OUT / f"{name(midi)}.m4a"
        subprocess.run(["afconvert", *ENCODE, str(wav), str(m4a)], check=True, capture_output=True)
        before, after = frames(wav), frames(m4a)
        if before != after:
            raise SystemExit(f"{m4a.name} decodes to {after} frames, not the {before} it was cut to")
        files.append({
            "file": m4a.name,
            "sha256": sha256(m4a),
            "midi": midi,
            "frames": after,
            "encoded": "afconvert " + " ".join(ENCODE),
            "made_from": {"file": f"keys/{wav.name}", "sha256": entry["sha256"], "cut": entry},
        })

    provenance = {
        "made": datetime.date.today().isoformat(),
        "by": "scripts/encode-keys.py (ADR 0358 D6)",
        "cut_by": source["by"],
        "cut_commit": source["commit"],
        "library": library,
        "files": files,
    }
    (OUT / "keys-provenance.json").write_text(json.dumps(provenance, indent=1, ensure_ascii=False) + "\n")
    total = sum((OUT / f["file"]).stat().st_size for f in files)
    print(f"{len(files)} notes, {total / 1e6:.2f} MB, in {OUT.relative_to(REPO)}")


if __name__ == "__main__":
    main()
