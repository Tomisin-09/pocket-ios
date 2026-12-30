#!/usr/bin/env python3
"""Encode the drum hits the app plays, from the cut sounds (ADR 0361 D8).

The grooves (`DrumGroove+Written.swift`, and Jazz in `DrumGroove.swift`) play 27 sounds of ADR 0357's kit,
each a piece at a strength with two or four takes: 66 files. This encodes each as Apple Lossless in CAF with
`afconvert` (macOS), so every hit plays exactly as it was cut, from its first sample: lossless has no encoder
priming. It writes them to `Pocket/Resources/Drums/` as `drum_<piece>_<strength>_<take>.caf`, with
`drums-provenance.json`, which traces each shipped file to the cut file and the library it came from. A
shipped hit no groove plays any more is taken out.

The cut WAVs and the libraries stay out of the repo (ADR 0357 D2); the shipped files are in it, made
again by running this. A sound added to a groove is added to SOUNDS here, and the test that loads the
shipped hits fails until it is.

Usage:  python3 -I scripts/encode-drums.py ~/Documents/redmoon-sound-sources/cut-grooves
"""
import datetime
import hashlib
import json
import pathlib
import subprocess
import sys
import tempfile

REPO = pathlib.Path(__file__).resolve().parent.parent
OUT = REPO / "Pocket" / "Resources" / "Drums"
# Every sound a groove plays.
SOUNDS = ["hat_closed_h", "hat_closed_m", "hat_closed_s", "hat_foot_m", "ride_h", "ride_m", "ride_s",
          "shaker_h", "shaker_m", "shaker_s", "clap_h", "clap_m", "clap_s", "snare_h", "snare_m", "snare_s",
          "xstick_h", "xstick_m", "tom_high_h", "tom_high_m", "tom_low_m", "tom_low_s",
          "kick_h", "kick_m", "kick_s", "kick_jazz_m", "kick_jazz_s"]
ENCODE = ["-f", "caff", "-d", "alac"]


def sha256(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def frames(path):
    """The frames a file decodes to, as `afinfo` reports them: a CAF's valid frames, or a WAV's packets."""
    info = subprocess.run(["afinfo", str(path)], check=True, capture_output=True, text=True).stdout
    for line in info.splitlines():
        words = line.split()
        if "valid" in words and "frames" in words:
            return int(words[1])
    for line in info.splitlines():
        if line.strip().startswith("audio packets:") and path.suffix == ".wav":
            return int(line.split(":")[1])
    raise SystemExit(f"afinfo gave no frame count for {path}")


def decoded(path):
    """The 16-bit samples a file decodes to, through `afconvert` back to WAV, for the lossless check."""
    with tempfile.TemporaryDirectory() as folder:
        wav = pathlib.Path(folder) / "decoded.wav"
        subprocess.run(["afconvert", "-f", "WAVE", "-d", "LEI16", str(path), str(wav)], check=True,
                       capture_output=True)
        data = wav.read_bytes()
    samples = data[data.index(b"data") + 8:]
    if not samples:
        raise SystemExit(f"{path.name} decoded to nothing")
    return samples


def main():
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    cut = pathlib.Path(sys.argv[1]).expanduser().resolve()
    source = json.loads((cut / "provenance.json").read_text())
    entries = {entry["file"]: entry for entry in source["files"]}
    OUT.mkdir(parents=True, exist_ok=True)

    files, libraries = [], set()
    for sound in SOUNDS:
        takes = sorted((cut / "drums").glob(f"{sound}_[0-9].wav"))
        if not takes:
            raise SystemExit(f"missing from the cut: drums/{sound}_1.wav")
        for wav in takes:
            entry = entries.get(f"drums/{wav.name}")
            if entry is None:
                raise SystemExit(f"drums/{wav.name} is not in the cut's provenance")
            if sha256(wav) != entry["sha256"]:
                raise SystemExit(f"drums/{wav.name} no longer matches the cut's provenance")
            caf = OUT / f"drum_{wav.stem}.caf"
            subprocess.run(["afconvert", *ENCODE, str(wav), str(caf)], check=True, capture_output=True)
            before, after = frames(wav), frames(caf)
            if before != after:
                raise SystemExit(f"{caf.name} decodes to {after} frames, not the {before} it was cut to")
            if decoded(caf) != decoded(wav):
                raise SystemExit(f"{caf.name} doesn't decode to the samples it was cut to")
            libraries.update(part["library"] for part in entry["made_from"])
            files.append({
                "file": caf.name,
                "sha256": sha256(caf),
                "frames": after,
                "encoded": "afconvert " + " ".join(ENCODE),
                "made_from": {"file": f"drums/{wav.name}", "sha256": entry["sha256"], "cut": entry},
            })
    for old in sorted({path.name for path in OUT.glob("drum_*.caf")} - {each["file"] for each in files}):
        (OUT / old).unlink()
        print(f"taken out, as no groove plays it: {old}")

    provenance = {
        "made": datetime.date.today().isoformat(),
        "by": "scripts/encode-drums.py (ADR 0361 D8)",
        "cut_by": source["by"],
        "cut_commit": source["commit"],
        "libraries": {name: source["libraries"][name] for name in sorted(libraries)},
        "files": files,
    }
    (OUT / "drums-provenance.json").write_text(json.dumps(provenance, indent=1, ensure_ascii=False) + "\n")
    total = sum((OUT / f["file"]).stat().st_size for f in files)
    print(f"{len(files)} hits from {len(SOUNDS)} sounds, {total / 1e6:.2f} MB, in {OUT.relative_to(REPO)}")


if __name__ == "__main__":
    main()
