"""Fill content/names-somali.json from the owner's verified Somali meanings.

Input: a CSV (UTF-8) with a header row and the columns
    id, meaning_so
and optionally
    source        (for example the book the owner checked)

Rules:
- Every Somali meaning gets the source "Provided by owner, verified",
  plus the row's own source if given.
- Every filled row is marked "needs_review" until the owner approves it in
  the app's review file. Rows left empty stay "empty" (English is shown).
- Nothing is invented: only text from the file is used, trimmed of spaces.
- Ids must be 1..99, each at most once.

Usage:
  python3 -I tool/l10n/import_somali_meanings.py <owner file.csv>
  python3 -I tool/l10n/gen_strings.py && dart format lib/l10n   # refresh somali-review.csv
  python3 -I tool/l10n/import_somali_meanings.py --self-test
"""

import csv
import io
import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
TARGET = ROOT / "content/names-somali.json"
OWNER_SOURCE = "Provided by owner, verified"


def read_rows(text: str) -> dict[int, tuple[str, str]]:
    reader = csv.DictReader(io.StringIO(text))
    headers = {h.strip().lower() for h in (reader.fieldnames or [])}
    if not {"id", "meaning_so"} <= headers:
        raise SystemExit("The file needs the columns: id, meaning_so (and optionally source)")
    rows: dict[int, tuple[str, str]] = {}
    for line, raw in enumerate(reader, start=2):
        row = {k.strip().lower(): (v or "").strip() for k, v in raw.items() if k}
        try:
            name_id = int(row["id"])
        except ValueError:
            raise SystemExit(f"line {line}: id must be a number") from None
        if not 1 <= name_id <= 99:
            raise SystemExit(f"line {line}: id {name_id} is not 1..99")
        if name_id in rows:
            raise SystemExit(f"line {line}: id {name_id} appears twice")
        rows[name_id] = (row["meaning_so"], row.get("source", ""))
    return rows


def merge(existing: dict, rows: dict[int, tuple[str, str]]) -> dict:
    out = json.loads(json.dumps(existing))
    for entry in out["names"]:
        if entry["id"] not in rows:
            continue
        meaning, extra = rows[entry["id"]]
        if meaning:
            entry["meaning_so"] = meaning
            entry["meaning_so_source"] = f"{OWNER_SOURCE} ({extra})" if extra else OWNER_SOURCE
            entry["status"] = "needs_review"
        else:
            entry["meaning_so"] = ""
            entry["meaning_so_source"] = ""
            entry["status"] = "empty"
    return out


def self_test() -> None:
    empty = {"names": [{"id": i, "meaning_so": "", "meaning_so_source": "", "status": "empty"} for i in range(1, 100)]}
    got = merge(empty, read_rows("id,meaning_so,source\n2, test two ,Book X\n3,,\n"))
    two, three = got["names"][1], got["names"][2]
    assert two == {"id": 2, "meaning_so": "test two", "meaning_so_source": f"{OWNER_SOURCE} (Book X)", "status": "needs_review"}, two
    assert three["status"] == "empty" and three["meaning_so"] == "", three
    assert got["names"][0]["status"] == "empty"
    for bad in ("id,meaning_so\n0,x\n", "id,meaning_so\n100,x\n", "id,meaning_so\n5,x\n5,y\n", "id,text\n1,x\n", "id,meaning_so\nx,y\n"):
        try:
            read_rows(bad)
        except SystemExit:
            continue
        raise AssertionError(f"accepted bad input: {bad!r}")
    print("OK: Somali meaning import self-test passed (test text only, no real meanings)")


def main() -> int:
    if sys.argv[1:] == ["--self-test"]:
        self_test()
        return 0
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    rows = read_rows(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8-sig"))
    data = merge(json.loads(TARGET.read_text(encoding="utf-8")), rows)
    TARGET.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    filled = sum(1 for n in data["names"] if n["meaning_so"])
    print(f"OK: {filled} of 99 names have a Somali meaning (all marked needs_review)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
