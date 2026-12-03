# Content review guide

`names-review.csv` (open in Excel or Google Sheets) and `names-review.json` hold the same 99 rows.
The app reads the JSON. **Nothing here was written by AI**: every value is copied from a named source.

## Sources

| Field | Source |
|---|---|
| List and order | Jāmiʿ at-Tirmidhī 3507 (narration of al-Walīd ibn Muslim), Arabic text from sunnah.com |
| `arabic` (when `spelling_ref` is set) | Tanzil Uthmani text v1.1, the word copied **verbatim** from that verse (CC BY 3.0) |
| `arabic` (when `spelling_ref` is empty) | The vocalised Arabic of Tirmidhi 3507 (the exact name form is not in the Quran) |
| `transliteration`, `meaning` | Darussalam English translation of Tirmidhi 3507 (sunnah.com). Names 8, 13, 31, 70: Darussalam's Hilali & Khan Quran translation, so no two names share a meaning. Used with permission: see `LICENSE-darussalam.md` |
| `meaning_tirmidhi_3507` | The original Tirmidhi 3507 gloss, kept for comparison |
| `explanation` | Empty: waiting for you to choose a source |

## Columns

- `quran_match`: `quran_exact` = the exact name (with al-, in the -u ending) is a whole word in the Quran.
  `quran_other_form` = only a different form or ending was found. `not_in_quran_as_name` = not found.
- `spelling_ref`: the verse the Arabic was copied from. It is **spelling evidence only**.
- `quran_exact_refs`: up to 5 verses with the exact same word.
- `similar_words_unchecked`: words with similar letters, found by a loose search. Not checked.
- `review_note`: what to check for this row.
- `status`: `needs_review` → change to `approved` only after you check the row.

## Things to decide (see `review_note`)

1. **The list: Allah + 98 (as in Tirmidhi 3507).** Kept on your instruction, *pending your final
   confirm* (`list_status` in the JSON).
2. **One duplicate meaning left: "Guide" (94 Al-Hādī, 98 Ar-Rashīd).** Neither Darussalam source has a
   second wording. Choose one, or name another source.
3. **Reference verses**: 15 `spelling_ref` verses do not contain the word "Allah". They are listed
   with their Arabic text in [`verse-check.md`](verse-check.md).

## How to fix a row

Tell me the row number and the change, or edit the CSV and send it back. The build script and the
tests check that every Quran spelling still matches Tanzil word for word.

Note: in the transliteration column a backtick (`) stands for the letter ʿayn, as written in the
sunnah.com source (e.g. Al-`Azīz = Al-ʿAzīz). It is kept as in the source; you may want ʿ instead.
