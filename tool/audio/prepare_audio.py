"""Prepares an APPROVED recitation set for the app. Run only after the owner
has confirmed permission for that exact set.

Input: a folder with one file per name, named by id: 001.mp3 ... 099.wav
(any format ffmpeg reads). Output: assets/audio/NNN.m4a (mono AAC) and
assets/audio/manifest.json.

For each file: trim silence at both ends, level the loudness, encode small.

  python3 -I tool/audio/prepare_audio.py <input folder> <repo root> \
      --set-name "Reciter / app name" --licence "Used with permission granted to Kulmiss"

  python3 -I tool/audio/prepare_audio.py --self-test     # synthetic tones, no recitation
"""
import argparse
import json
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

COUNT = 99
BITRATE = "40k"  # mono AAC; 99 short clips land near 2 MB in total
NAME = re.compile(r"^(\d{1,3})\.[A-Za-z0-9]+$")


def find_inputs(folder: pathlib.Path) -> dict[int, pathlib.Path]:
    files: dict[int, pathlib.Path] = {}
    for f in sorted(folder.iterdir()):
        m = NAME.match(f.name)
        if not m:
            continue
        i = int(m.group(1))
        if not 1 <= i <= COUNT:
            sys.exit(f"Bad id in file name: {f.name}")
        if i in files:
            sys.exit(f"Two files for name {i}: {files[i].name}, {f.name}")
        files[i] = f
    missing = [i for i in range(1, COUNT + 1) if i not in files]
    if missing:
        sys.exit(f"Missing files for names: {missing}")
    return files


def encode(src: pathlib.Path, dst: pathlib.Path) -> None:
    filters = ",".join([
        # trim leading silence, then reverse-trim the end
        "silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.05",
        "areverse",
        "silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.05",
        "areverse",
        "loudnorm=I=-18:TP=-1.5:LRA=11",
        "apad=pad_dur=0.15",  # a breath of silence so clips do not run together
    ])
    subprocess.run(
        ["ffmpeg", "-nostdin", "-loglevel", "error", "-y", "-i", str(src),
         "-af", filters, "-ac", "1", "-ar", "44100", "-c:a", "aac", "-b:a", BITRATE,
         "-movflags", "+faststart", str(dst)],
        check=True,
    )


def run(src_dir: pathlib.Path, root: pathlib.Path, set_name: str, licence: str) -> int:
    files = find_inputs(src_dir)
    out = root / "assets" / "audio"
    out.mkdir(parents=True, exist_ok=True)
    manifest = {
        "version": 1,
        "set": set_name,
        "licence": licence,
        "files": {},
    }
    total = 0
    for i, src in files.items():
        dst = out / f"{i:03d}.m4a"
        encode(src, dst)
        total += dst.stat().st_size
        manifest["files"][str(i)] = f"assets/audio/{i:03d}.m4a"
    (out / "manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n")
    print(f"{len(files)} files, total {total / 1048576:.2f} MB")
    return total


def self_test() -> None:
    with tempfile.TemporaryDirectory() as tmp:
        tmp = pathlib.Path(tmp)
        src, root = tmp / "in", tmp / "repo"
        src.mkdir()
        for i in range(1, COUNT + 1):
            # 0.3 s silence + 1.2 s tone + 0.5 s silence: a test signal, not speech
            subprocess.run(
                ["ffmpeg", "-nostdin", "-loglevel", "error", "-y",
                 "-f", "lavfi", "-i", f"sine=frequency={200 + i}:duration=1.2",
                 "-af", "adelay=300,apad=pad_dur=0.5", f"{src}/{i:03d}.wav"],
                check=True,
            )
        total = run(src, root, "self-test tones", "test only")
        m = json.loads((root / "assets/audio/manifest.json").read_text())
        assert len(m["files"]) == COUNT, len(m["files"])
        for i in range(1, COUNT + 1):
            assert (root / m["files"][str(i)]).exists()
        dur = float(subprocess.run(
            ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0",
             str(root / "assets/audio/001.m4a")], capture_output=True, text=True, check=True).stdout)
        assert 1.1 < dur < 1.6, f"silence not trimmed: {dur:.2f}s"
        assert total < 3 * 1048576, total
        # missing file is refused
        (src / "050.wav").unlink()
        try:
            find_inputs(src)
            raise AssertionError("missing file was not refused")
        except SystemExit as e:
            assert "50" in str(e)
    print("self-test ok")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("src", nargs="?")
    ap.add_argument("root", nargs="?")
    ap.add_argument("--set-name", default="")
    ap.add_argument("--licence", default="")
    ap.add_argument("--self-test", action="store_true")
    a = ap.parse_args()
    if a.self_test:
        self_test()
    else:
        if not (a.src and a.root and a.set_name and a.licence):
            sys.exit("Give: src folder, repo root, --set-name and --licence")
        if shutil.which("ffmpeg") is None:
            sys.exit("ffmpeg is needed")
        run(pathlib.Path(a.src), pathlib.Path(a.root), a.set_name, a.licence)
