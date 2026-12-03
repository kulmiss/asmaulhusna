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
| `meaning` of 98 | Owner's choice (Kulmiss) |
| `meaning_tirmidhi_3507` | The original Tirmidhi 3507 gloss, kept for comparison |
| `explanation` | Empty: waiting for you to choose a source |

## Columns

- `quran_match`: `quran_exact` = the exact name (with al-, in the -u ending) is a whole word in the Quran.
  `quran_other_form` = only a different form or ending was found. `not_in_quran_as_name` = not found.
- `spelling_ref`: the verse the Arabic was copied from. It is **spelling evidence only**.
- `quran_exact_refs`: up to 5 verses with the exact same word.
- `similar_words_unchecked`: words with similar letters, found by a loose search. Not checked.
- `review_note`: what to check for this row.
- `status`: `needs_review` until **you** approve the row. To approve, tell me the row numbers
  (or add them yourself to `approved_ids` in `tool/sources/approvals.json`). The build script then
  sets `approved`. When all 99 are approved, the app hides the "Draft content" banner and the
  "Needs review" badges. Do not edit `status` in the CSV/JSON by hand: CI rebuilds them and would fail.

## Decisions so far

1. **List: Allah + 98** (as in Tirmidhi 3507). **Confirmed final** by you (`list_status: confirmed_final`).
2. **Meanings**: Darussalam (Tirmidhi 3507, plus Hilali & Khan for 8, 13, 31, 70), used with permission.
   98 Ar-Rashīd = "Rightly-Guiding" is **your own wording** (no Darussalam wording exists). No two names
   share a meaning.
3. **Verse numbers hidden** for 33, 36, 43, 93, 98 (`spelling_ref_hidden`): those verses are not about
   Allah. The spelling still comes from that verse. See [`verse-check.md`](verse-check.md).

4. **All 99 names approved** by you on 3 Dec 2026 (`tool/sources/approvals.json`). The list is final.

## Somali (Af-Soomaali)

- `somali-review.csv`: every Somali text in the app, with a `somali_source` column, for you to check.
  - `ui` rows: buttons, settings, learn, quiz, tasbih, reminders. **Draft translation by Claude (AI)**,
    UI text only. Fix any row and send it back (or edit `lib/l10n/app_so.arb`).
  - `meaning` rows: the 99 meanings in Somali. **All empty on purpose**: no verified Somali source yet.
    The app shows the English meaning (with a short note) until you add verified Somali meanings with
    their source in `names-somali.json`.
  - Sources searched and why none is used yet: [`somali-meanings-sources.md`](somali-meanings-sources.md).
  - To load your verified file: `python3 -I tool/l10n/import_somali_meanings.py your-file.csv`
    (columns `id,meaning_so,source`). Each row becomes "Provided by owner, verified", needs review.
- The 99 names stay in Arabic, and the transliteration stays the same in both languages.

## How to fix a row

Tell me the row number and the change, or edit the CSV and send it back. The build script and the
tests check that every Quran spelling still matches Tanzil word for word.

Note: in the transliteration column a backtick (`) stands for the letter ʿayn, as written in the
sunnah.com source (e.g. Al-`Azīz = Al-ʿAzīz). It is kept as in the source; you may want ʿ instead.
