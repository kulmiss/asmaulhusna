# Google Play store listing (English)

Copy these into Play Console → Grow users → Store presence → Main store listing.

| Play Console field | File |
|---|---|
| App name (≤ 30) | `listing/en-US/title.txt` |
| Short description (≤ 80) | `listing/en-US/short_description.txt` |
| Full description (≤ 4000) | `listing/en-US/full_description.txt` |
| App icon 512 × 512 | `graphics/icon-512.png` |
| Feature graphic 1024 × 500 | `graphics/feature-graphic.png` |
| Phone screenshots (9:16, 1080 × 1920) | `graphics/phone-01.png` … `phone-06.png` |
| Privacy policy URL | put `privacy-policy.md` online first (fill in the blanks) |

Suggested settings: Category **Books & Reference** (or Education).
Tags: Islam, Quran, Education. Contains ads: **No**. In-app purchases: **No**.

## Before you publish

- The screenshots still show the **"Draft content"** banner and
  **"Needs review"** badges, because the names are not approved yet.
  After you approve the names, the goldens are updated. Then run
  `python3 -I tool/store/make_store_assets.py` to remake every picture.
- Check the Arabic title in `feature-graphic.png` (drawn by the script with
  the Amiri font, text copied from the app).
- The listing says nothing about audio. Add it only when audio is in the app.

`tool/store/check_listing.py` runs in CI and checks every length and size.
