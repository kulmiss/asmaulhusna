# Content review guide

`names-review.csv` (open in Excel or Google Sheets) and `names-review.json` hold the same 99 rows.
The app reads the JSON. **Nothing here was written by AI**: every value is copied from a named source.

## Sources

| Field | Source |
|---|---|
| List and order | Jāmiʿ at-Tirmidhī 3507 (narration of al-Walīd ibn Muslim), Arabic text from sunnah.com |
| `arabic` (when `spelling_ref` is set) | Tanzil Uthmani text v1.1, the word copied **verbatim** from that verse (CC BY 3.0) |
| `arabic` (when `spelling_ref` is empty) | The vocalised Arabic of Tirmidhi 3507 (the exact name form is not in the Quran) |
| `transliteration`, `meaning` | Darussalam English translation of Tirmidhi 3507 (sunnah.com) |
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

1. **Allah + 98, or 99 without Allah?** In this text of Tirmidhi 3507 the count starts with "Allah"
   and has no "al-Aḥad". Many popular lists leave out "Allah" and add "al-Aḥad".
2. **Duplicate English glosses** (row ids): Watcher (8, 44), Originator (13, 95), Kind (31, 83),
   Powerful (40, 70), Guide (94, 98).
3. **Verses that may not be about Allah**: some `spelling_ref` verses do not contain the word
   "Allah" (15 rows, e.g. 11:87, 44:49). The spelling is the same word, but check before showing a reference.
4. **Darussalam licence**: the English glosses are from a published translation. Get permission
   or replace them before release.

## How to fix a row

Tell me the row number and the change, or edit the CSV and send it back. The build script and the
tests check that every Quran spelling still matches Tanzil word for word.

Note: in the transliteration column a backtick (`) stands for the letter ʿayn, as written in the
sunnah.com source (e.g. Al-`Azīz = Al-ʿAzīz). It is kept as in the source; you may want ʿ instead.
