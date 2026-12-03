# Sources

| File | What | Licence |
|---|---|---|
| `quran-uthmani.txt` | Tanzil Quran Text (Uthmani, v1.1), downloaded from tanzil.net on 2026-12-03 | CC BY 3.0. Verbatim only: do not change it. Keep the copyright block. |
| `tirmidhi-3507.json` | Jāmiʿ at-Tirmidhī 3507 (Arabic + Darussalam English), one record from [hadith-json](https://github.com/AhmedBaset/hadith-json), which was collected from sunnah.com. In that dataset it is `idInBook` 3591. | Classical Arabic text. The English translation belongs to Darussalam; the dataset has no licence file. |

Rebuild the review files:

```bash
python3 -I tool/build_names.py tool/sources/quran-uthmani.txt tool/sources/tirmidhi-3507.json \
  content/names-review.json content/names-review.csv
```
