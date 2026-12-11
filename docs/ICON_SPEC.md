# App icon — what to supply

For Mr. Deo, who asked for the dimensions of the space in pixels.

## The short answer

**One file: 1024 × 1024 PNG, artwork on a white background.**

Everything else is generated from it — every Android density, every iOS size,
and Windows. Nothing needs to be supplied at any other size.

## The part that is easy to miss

The icon is a **square**. The MASTERMIND lockup is **4.41 : 1** — 1958 × 444
in the file you sent, once the white border is trimmed off.

A 4.41:1 shape centred in a square can only ever occupy a horizontal band
across the middle. Filling the full width leaves roughly 39% of the height
used and the rest white. That is not a cropping mistake; it is what those two
proportions do together.

What it means in practice, at the sizes a launcher actually draws:

| Where | Icon size | Height of the letters |
|---|---|---|
| Android home screen | 48–60 pt | about **4.4 pt** |
| Android settings list | 36 pt | about 2.6 pt |
| iPhone home screen | 60 pt | about 4.4 pt |
| Play Store listing | 512 px | about 38 px |

The word is readable in the Play listing. On a handset it reads as a shape
rather than as a word.

## If you want to draw one specifically for the icon

The thing that fixes it is a lockup that is closer to square — not a
different logo. Some options, all of which keep the brand:

- The swoosh and star over a single large **M**.
- **MASTER** on one line, **MIND** beneath it, swoosh across the top.
- The swoosh and star alone, as a mark.

Any of these fills the square and stays legible at 48 pt.

## The safe zone, if you draw it yourself

Android masks adaptive icons to a circle, a squircle or a rounded square,
depending on the handset. **Only the middle 66.7% is guaranteed to survive.**

```
  1024 × 1024 canvas
  ┌──────────────────────────────┐
  │                              │  ← may be cropped by the mask
  │     ┌──────────────────┐     │
  │     │                  │     │
  │     │   SAFE ZONE      │     │  683 × 683 centred
  │     │   683 × 683      │     │  keep all artwork inside this
  │     │                  │     │
  │     └──────────────────┘     │
  │                              │
  └──────────────────────────────┘
```

- Keep every part of the artwork inside the centre **683 × 683**.
- Background to the edges: the background colour should fill the whole 1024, because
  the corners outside the safe zone are still painted on handsets that use a
  square mask.
- **No transparency** in the file destined for iOS. A transparent pixel is an
  App Store rejection. White is fine.

## Where the files live

| File | What it is |
|---|---|
| `assets/images/logo.png` | the wordmark, transparent — header, login, sidebar |
| `assets/images/app_icon.png` | 1024 × 1024, white — iOS and legacy Android |
| `assets/images/app_icon_foreground.png` | 1024 × 1024, transparent — Android adaptive |

Replace `app_icon.png` and run:

```
dart run flutter_launcher_icons
```

Every size regenerates. One file in, all platforms out.
