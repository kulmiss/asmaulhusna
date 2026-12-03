"""Build names-review.json / .csv for the 99 names (Tirmidhi 3507 list).

Rules (from the project owner):
- The list and its order come from Jāmiʿ at-Tirmidhī 3507.
- Arabic shown in the app is the Tanzil Uthmani token, copied verbatim,
  ONLY when the exact definite, nominative name appears as a whole word in
  the Quran. Otherwise the vocalised hadith text of Tirmidhi 3507 is used,
  and that source is named.
- Nothing is invented. Every field names its source. Every row is
  "needs_review" until the owner lists its id in
  tool/sources/approvals.json.
"""
import csv
import json
import pathlib
import re
import sys
import unicodedata
from collections import Counter

TANZIL = sys.argv[1]
HADITH = sys.argv[2]
OUT_JSON = sys.argv[3]
OUT_CSV = sys.argv[4]
APPROVALS = pathlib.Path(__file__).resolve().parent / "sources/approvals.json"

_approved = json.load(open(APPROVALS, encoding="utf-8"))["approved_ids"]
if (
    not all(isinstance(i, int) and not isinstance(i, bool) for i in _approved)
    or len(set(_approved)) != len(_approved)
    or not set(_approved) <= set(range(1, 100))
):
    sys.exit(f"{APPROVALS}: approved_ids must be unique whole numbers from 1 to 99")
APPROVED = set(_approved)

# ---------- load sources ----------
verses = []  # (sura, aya, [tokens])
for line in open(TANZIL, encoding="utf-8"):
    line = line.rstrip("\n")
    if not line or line.startswith("#"):
        continue
    s, a, t = line.split("|", 2)
    verses.append((int(s), int(a), t.split(" ")))

HILALI = json.load(open(
    __import__("os").path.join(__import__("os").path.dirname(TANZIL), "hilali-khan-excerpts.json"),
    encoding="utf-8"))["verses"]

# Owner asked for a distinct meaning where Tirmidhi 3507 gives the same English
# word to two names. Tirmidhi 3507 has only one gloss per name, so these come
# from Darussalam's Hilali & Khan Quran translation, words copied verbatim from
# the verse where the name appears. id -> (meaning, verse)
MEANING_FROM_HILALI = {
    8: ("Watcher over His creatures", "59:23"),   # Al-Muhaimin (Ar-Raqib keeps "Watcher")
    13: ("Inventor of all things", "59:24"),      # Al-Bari' (Al-Badi' keeps "Originator")
    31: ("Most Subtle and Courteous", "6:103"),   # Al-Latif (Ar-Ra'uf keeps "Kind")
    70: ("Omnipotent", "54:55"),                  # Al-Muqtadir (Al-Muqit keeps "Powerful")
}
# Owner's own wording, used only where no Darussalam source has one.
MEANING_OWNER_CHOICE = {
    98: "Rightly-Guiding",  # Ar-Rashid; Al-Hadi (94) keeps Darussalam's "Guide"
}

# Spelling verses that are not about Allah: the app hides the verse number
# (owner's decision). The spelling itself is still copied from that verse.
HIDE_SPELLING_REF = {33, 36, 43, 93, 98}

for _id, (_text, _ref) in MEANING_FROM_HILALI.items():
    assert _text in HILALI[_ref], (_id, _text, _ref)

hadith = [h for h in json.load(open(HADITH, encoding="utf-8"))["hadiths"]
          if h["idInBook"] == 3591][0]
ar = hadith["arabic"]
en = hadith["english"]["text"]

# Arabic list: from the word after "... إِلاَّ هُوَ" (Ar-Rahman) to As-Sabur.
_w = ar.split()
_bare = [re.sub("[\u064B-\u0652]", "", x) for x in _w]
_start = _bare.index("الرحمن")
_end = _bare.index("الصبور")
body = _w[_start:_end + 1]
# Re-join the two multi-word names.
names_ar = []
i = 0
while i < len(body):
    w = body[i]
    if re.sub("[\u064B-\u0652]", "", w) == "مالك":
        names_ar.append(w + " " + body[i + 1]); i += 2; continue
    if re.sub("[\u064B-\u0652]", "", w) == "ذو":
        names_ar.append(" ".join(body[i:i + 3])); i += 3; continue
    names_ar.append(w); i += 1

# English list: "the X (Translit)" pairs after the shahada part.
en_body = en[en.index("(Allāhu Lā Ilāha Illā Huwa),") + len("(Allāhu Lā Ilāha Illā Huwa),"):]
pairs = re.findall(r"\s*(?:the |The )?([^,(]+?)\s*\(([^)]*)\)(?:\s*\(([^)]*)\))?", en_body)
names_en = []
for meaning, a, b in pairs:
    # "the Most Merciful (to the creation) (Ar-Raḥmān)" -> meaning keeps the gloss
    if b:
        names_en.append((f"{meaning.strip()} ({a.strip()})", b.strip()))
    else:
        names_en.append((meaning.strip(), a.strip()))

# In this text the count of 99 starts with "Allah" (هُوَ اللَّهُ ...), then 98 names.
_allah = _w[_bare.index("الله", _bare.index("أحصاها"))]
names_ar.insert(0, _allah)
names_en.insert(0, ("The one whom there is none worthy of worship except for Him", "Allāh"))
assert len(names_ar) == 99, len(names_ar)
assert len(names_en) == 99, len(names_en)

# ---------- matching helpers ----------
HARAKAT = re.compile("[ؐ-ًؚ-ٰٟۖ-ۭـ]")


def skeleton(word: str) -> str:
    w = unicodedata.normalize("NFC", word)
    w = HARAKAT.sub("", w)
    w = re.sub("[ٱأإآا]", "", w)  # alif spelt differently in Uthmani script
    w = w.replace("ى", "ي").replace("ؤ", "و").replace("ئ", "ي").replace("ء", "")
    return w


def last_vowel(word: str) -> str:
    marks = [c for c in word if c in "ًٌٍَُِْ"]
    return marks[-1] if marks else ""


NOMINATIVE = {"ُ", "ٌ"}  # damma, tanween damm


MARKS = set("\u064B\u064C\u064D\u064E\u064F\u0650\u0651")  # tanween, short vowels, shadda
DROP = set("\u0652\u06E1\u0670\u0653\u0640\u06DF\u06E0\u06E5\u06E6\u06EA\u06ED\u06D6\u06D7\u06D8\u06D9\u06DA\u06DB\u06DC")
HAMZA = set("أإؤئءٔ")  # hamza on any carrier, and hamza above (U+0654)
ALIF = set("اٱآ")


def pattern(word: str):
    """Letters with their vowels/shadda. Spelling-only differences between
    Uthmani and standard script are ignored: long alif (written or dagger),
    sukun forms, alif wasla, hamza carrier, alif maqsura vs ya."""
    out = []
    for ch in unicodedata.normalize("NFC", word):
        if ch in DROP:
            continue
        if ch in MARKS:
            if out:
                out[-1][1].add(ch)
            continue
        if ch in ALIF:
            continue  # its vowel marks attach to the previous letter
        ch = "ء" if ch in HAMZA else ("ي" if ch == "ى" else ch)
        out.append([ch, set()])
    return tuple((c, "".join(sorted(m))) for c, m in out)


def find(name_ar: str):
    words = name_ar.split()
    pat = [pattern(w) for w in words]
    sk = [skeleton(w) for w in words]
    exact, other = [], []
    for s, a, toks in verses:
        for j in range(len(toks) - len(words) + 1):
            seq = toks[j:j + len(words)]
            ref = f"{s}:{a}"
            if [pattern(t) for t in seq] == pat:
                exact.append((ref, " ".join(seq)))
            elif [skeleton(t) for t in seq] == sk:
                other.append((ref, " ".join(seq)))
    return exact, other


ALLAH_PAT = pattern("ٱللَّهُ")[:-1]  # letters of "Allah", any case ending
VERSE = {f"{s}:{a}": toks for s, a, toks in verses}


def score(ref: str) -> int:
    """Prefer a verse that is plainly about Allah: it names Allah, or it is
    Al-Hashr 59:22-24. Only used to pick which verse to show first."""
    toks = VERSE[ref]
    sc = 0
    if ref in ("59:22", "59:23", "59:24"):
        sc += 3
    if any(pattern(t)[:-1] == ALLAH_PAT or pattern(t)[1:-1] == ALLAH_PAT for t in toks):
        sc += 1
    return sc


rows = []
for n, (a_h, (meaning, translit)) in enumerate(zip(names_ar, names_en), start=1):
    exact, other = find(a_h)
    if exact:
        best = max(exact, key=lambda e: score(e[0]))  # max keeps the first on ties
        token, ref = best[1], best[0]
        forms = sorted({t for _, t in exact})
        display, display_src = token, f"Tanzil Uthmani v1.1, word copied verbatim from Quran {ref}"
        match = "quran_exact_multiple_forms" if len(forms) > 1 else "quran_exact"
        refs = [ref] + [r for r, _ in exact if r != ref][:4]
    else:
        display, display_src = a_h, "Jāmiʿ at-Tirmidhī 3507, Arabic text (sunnah.com, via hadith-json dataset)"
        match = "quran_other_form" if other else "not_in_quran_as_name"
        ref = ""
        forms = []
        refs = []
    rows.append({
        "id": n,
        "arabic": display,
        "arabic_source": display_src,
        "arabic_hadith": a_h,
        "arabic_hadith_source": "Jāmiʿ at-Tirmidhī 3507 (sunnah.com Arabic text, via hadith-json)",
        "quran_match": match,
        "spelling_ref": ref,
        "quran_exact_forms": " | ".join(forms),
        "quran_exact_refs": " ".join(refs),
        "quran_refs_note": "Verses where this exact word appears (Tanzil). Spelling evidence only: check that the shown verse is about Allah.",
        "similar_words_unchecked": " | ".join(sorted({f"{t} ({r})" for r, t in other})[:5]),
        "transliteration": translit,
        "transliteration_source": "Jāmiʿ at-Tirmidhī 3507, English translation (Darussalam), sunnah.com",
        "meaning": meaning[0].upper() + meaning[1:],
        "meaning_source": "Jāmiʿ at-Tirmidhī 3507, English translation (Darussalam), sunnah.com",
        "meaning_tirmidhi_3507": meaning[0].upper() + meaning[1:],
        "explanation": "",
        "explanation_source": "PENDING: owner to choose a source",
        "status": "approved" if n in APPROVED else "needs_review",
        "review_note": "",
    })

for r in rows:
    if r["id"] in MEANING_FROM_HILALI:
        text, ref = MEANING_FROM_HILALI[r["id"]]
        r["meaning"] = text
        r["meaning_source"] = f"Hilali & Khan, The Noble Qur'an (Darussalam), words from Quran {ref}, via Tanzil"

for r in rows:
    if r["id"] in MEANING_OWNER_CHOICE:
        r["meaning"] = MEANING_OWNER_CHOICE[r["id"]]
        r["meaning_source"] = "Owner's choice (Kulmiss): no Darussalam wording for this name"
    r["spelling_ref_hidden"] = r["id"] in HIDE_SPELLING_REF

_glosses = Counter(r["meaning"].lower() for r in rows)
for r in rows:
    notes = []
    if r["id"] == 1:
        r["transliteration_source"] = "Adapted from 'Allāhu Lā Ilāha Illā Huwa' in the Darussalam translation (sunnah.com): case ending -u dropped"
        r["meaning_source"] = "Darussalam translation (sunnah.com): gloss of the phrase 'Allāhu Lā Ilāha Illā Huwa'"
        notes.append("List as in Tirmidhi 3507 (Allah + 98): CONFIRMED FINAL by the owner. The source gloss is for the whole phrase 'Allāhu Lā Ilāha Illā Huwa'.")
    if r["id"] in MEANING_FROM_HILALI:
        notes.append(f"Meaning changed from the Tirmidhi gloss '{r['meaning_tirmidhi_3507']}' so it differs from another name. Check.")
    if _glosses[r["meaning"].lower()] > 1:
        others = [str(x["id"]) for x in rows if x["meaning"].lower() == r["meaning"].lower() and x["id"] != r["id"]]
        notes.append(f"Same English gloss as name {', '.join(others)}. No second wording in the Darussalam sources: owner to choose.")
    if not r["quran_match"].startswith("quran_exact"):
        notes.append("Arabic shown from the Tirmidhi text, not Tanzil (no exact nominative name in the Quran). Needs a printed-source check.")
    if r["id"] in MEANING_OWNER_CHOICE:
        notes.append(f"Meaning is the owner's choice (Tirmidhi gloss was '{r['meaning_tirmidhi_3507']}').")
    if r["spelling_ref_hidden"]:
        notes.append(f"Verse {r['spelling_ref']} is not about Allah: the app hides the verse number (owner's decision).")
    elif r["spelling_ref"] and score(r["spelling_ref"]) == 0:
        notes.append(f"Verse {r['spelling_ref']} does not contain the word 'Allah'. It may be about someone else (for example 11:87, 44:49). Spelling is the same word; check before showing this reference.")
    if r["quran_match"] == "quran_exact_multiple_forms":
        notes.append("More than one Uthmani spelling found; first one used. Check.")
    r["review_note"] = " ".join(notes)

json.dump({
    "list": "Jāmiʿ at-Tirmidhī 3507 (narration of al-Walid ibn Muslim)",
    "grade_note": "Darussalam grades the listing as Da'if; the hadith that Allah has 99 names is in Bukhari and Muslim without a list.",
    "status": "approved" if APPROVED == set(range(1, 100)) else "needs_review",
    "list_status": "confirmed_final",
    "licences": {
        "tanzil": "Tanzil Quran Text (Uthmani, v1.1) (C) 2007-2026 Tanzil Project, CC BY 3.0, verbatim, https://tanzil.net",
        "darussalam_english": "English transliterations and meanings from Darussalam translations, used with permission granted to Kulmiss (the owner keeps the proof). See content/LICENSE-darussalam.md.",
    },
    "names": rows,
}, open(OUT_JSON, "w", encoding="utf-8"), ensure_ascii=False, indent=2)

with open(OUT_CSV, "w", encoding="utf-8-sig", newline="") as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
    w.writeheader()
    w.writerows([{k: (str(v).lower() if isinstance(v, bool) else v) for k, v in r.items()} for r in rows])

print(Counter(r["quran_match"] for r in rows))
for r in rows:
    print(r["id"], r["quran_match"], r["arabic"], r["spelling_ref"], "|", r["quran_exact_forms"])
