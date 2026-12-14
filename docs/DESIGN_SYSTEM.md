# Virgo Design System — Neutral Carbon & Matte Frosted Glass

Virgo's presentation layer is engineered in **100% pure Flutter SDK** (zero external UI packages) to deliver calm, tactile iOS/visionOS-inspired depth while sustaining smooth **60fps scrolling** on Android. Tokens live in [`app_colors.dart`](../lib/core/theme/app_colors.dart) and [`app_theme.dart`](../lib/core/theme/app_theme.dart).

---

## 1. Neutral Carbon (Dark) & Warm Stone (Light) Palette

Instead of blue/purple-tinted dark themes or heavy decorative borders, Virgo uses strict neutral layering:

| Surface Layer | Dark Mode (Neutral Carbon) | Light Mode (Warm Stone) | Role |
| :--- | :---: | :---: | :--- |
| **Layer 0 — Canvas** | `#111112` | `#F5F4F1` | Root background ([`AmbientGlassBackground`](../lib/core/widgets/ambient_glass_background.dart)) |
| **Layer 1 — Surface** | `#1A1A1C` | `#FFFFFF` | Cards, grouped sections ([`GlassCard`](../lib/core/widgets/glass_card.dart)) |
| **Layer 2 — Recessed Well** | `#242427` | `#ECEAE4` | Input fields, segmented tracks, inactive pill wells |
| **Elevated Thumb** | `#2E2E32` | `#FFFFFF` | Active thumb inside [`LiquidGlassSegmentedControl`](../lib/core/widgets/glass_segmented_control.dart) |
| **Hairline Border / Divider** | `white @ 7%` | `black @ 7%` | `0.75px` crisp container edges & list dividers |
| **Primary / Secondary Ink** | `#F2F2F4` / `#8E8E93` | `#18181B` / `#71717A` | High-legibility typography (`tabularFigures` on all numeric readouts) |

### 90 / 8 / 2 Color Discipline
- **Primary Brand Accent (1 Color)**: **Ember Orange** (`#F97316` Dark / `#EA580C` Light) reserved for primary CTAs, active navigation capsules, and focus highlights.
- **Data-Only Semantics**: Metric colors live **strictly inside charts, progress bars, rings, and compact status pills**—never as loud card borders or full card tints:
  - **Carbs**: Amber (`#EAB308` Dark / `#CA8A04` Light)
  - **Protein**: Ember Orange (`#F97316` Dark / `#EA580C` Light)
  - **Fat**: Sky Blue (`#38BDF8` Dark / `#0284C7` Light)
  - **Burned**: Coral Red (`#EF4444` Dark / `#DC2626` Light)
  - **Target / Normal**: Mint (`#10B981` Dark / `#059669` Light)

---

## 2. Spatial Depth Rule (GPU-Safe Blurs)

- **Flat Layer-1 Scrollable Content**: All scrollable cards (`GlassCard(useBlur: false)`) and grouped directories (Dashboard logs, 5 Meal Slots, Food Library, Activity Directory, Weight History, Settings sections) use solid matte Layer-1 containers with `0.75px` [`HairlineDivider`](../lib/core/widgets/glass_card.dart) separators—**never** `BackdropFilter` inside scrolling lists.
- **Matte Frosted Floating Overlays**: `BackdropFilter(sigmaX: 22, sigmaY: 22)` + cached `64x64` deterministic micro-grain ([`MatteNoiseTexture`](../lib/core/widgets/matte_noise_texture.dart)) + subtle directional satin rim (`SpecularRimPainter`) are reserved strictly for floating layers:
  - Floating bottom dock ([`MetaballNavBar`](../lib/core/widgets/metaball_nav_bar.dart))
  - Scrolled frosted AppBar ([`MatteFrostedAppBar`](../lib/core/widgets/matte_frosted_app_bar.dart))
  - Frosted bottom sheets (`MatteFrostedSheet`) & dialogs (`showMatteDialog`)

---

## 3. Kinetic Interactions & Shared Components

| Component | Source | Behavior |
| :--- | :--- | :--- |
| **Circular Theme Reveal** | [`ThemeRevealOverlay`](../lib/core/widgets/theme_reveal_overlay.dart) | Captures outgoing screen frame via `RepaintBoundary.toImage` and animates a `450ms` (`Curves.easeInOutCubic`) expanding inverted circle (`PathFillType.evenOdd`) from the tap coordinate; generation-guarded for unlimited repeatable toggles. |
| **Slidable Liquid Drop Dock** | [`MetaballNavBar`](../lib/core/widgets/metaball_nav_bar.dart) | 5 balanced 1-word tabs (`Today`, `Meals`, `Train`, `Stats`, `Settings`) inside a `68px` frosted capsule with `550ms` 2-blob gooey stretch, midpoint snap, dual retracting tails, damped bounce landing, and smart middle-tab collapse on non-adjacent jumps. Horizontal drags preview tabs with haptic ticks and **commit only on finger release**. |
| **Sliding Pill Control** | [`LiquidGlassSegmentedControl`](../lib/core/widgets/glass_segmented_control.dart) | Borderless Layer-2 well with a `260ms` sliding matte thumb and optional global tap offset reporting for circular theme reveals. |
| **Contextual `(i)` Popovers** | [`InfoBubbleButton`](../lib/core/widgets/info_bubble_button.dart) | Replaces cluttered inline helper paragraphs with anchored matte frosted bubbles explaining PAL, Goals, Calculation Profiles, and Offline Backups on demand. |
| **Tactile Press & Entrance** | [`MattePressScale`](../lib/core/widgets/matte_press_scale.dart) | Subtle `0.97` scale-down spring (`130ms`), staggered `MatteEntrance`, and `ClipRRect`-safe Coral Red swipe-to-remove rows with Undo SnackBars. |
