---
trigger: always_on
description: AMOLED Dark, Clean Light, and Glassmorphic UI rules for Virgo Tracker
---

# UI/UX Architecture Rules (Glassmorphic AMOLED & Clean Light)

## 1. Selection Controls & Button Rules (Zero Checkmarks)
- NEVER use `showSelectedIcon: true` on `SegmentedButton` or `showCheckmark: true` on `FilterChip` / `ChoiceChip`.
- Indicate active selection purely through **Glassmorphic Color Highlights**:
  * Selected: Translucent accent fill (`accentColor.withValues(alpha: 0.18)`), 1.5px solid `accentColor` border, bold accent text.
  * Unselected: Subtle glass fill (`onSurface.withValues(alpha: 0.05)`), 1.0px border (`onSurface.withValues(alpha: 0.10)`), muted text.
- NEVER put a `+` character inside a button text label if the button already has an `Icons.add` icon.
- Keep segmented option labels to 1–2 short words (`Muscle`, `Stamina`, `Balanced` and `Asian`, `Global`, `Athlete`) with `maxLines: 1` so words never break across lines.

## 2. Dual Theme Palette (True AMOLED Black & Clean Alabaster White)
- **AMOLED Dark Mode**:
  * Scaffold Background: True Black `Color(0xFF000000)`
  * Glass Card Surface: `Color(0xFF12151E).withValues(alpha: 0.72)` with 1px border `Color(0x22FFFFFF)`
  * Primary Accent: Mint Emerald `Color(0xFF4ADE80)`
- **Clean White Light Mode**:
  * Scaffold Background: Soft Alabaster `Color(0xFFF4F6F9)`
  * Glass Card Surface: `Color(0xFFFFFFFF).withValues(alpha: 0.85)` with 1px border `Color(0xFFE2E8F0)`
  * Primary Accent: Deep Emerald `Color(0xFF16A34A)`