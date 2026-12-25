# Resource artwork – Build 16 (0.7.1)

The approved Midnight/Daylight design is unchanged. The shared `ResourceLabel` uses small locally bundled, cropped resource icons from supplied screenshots, with the original name and amount still accessible as text. No original screenshot or inventory amount is included. These icons are presentation only; no canonical keys, progress schema, calculator logic or web source changed. Assets are 96×96 PNGs and are shown in the existing 24-point icon slot, with a fallback symbol if the bundle resource is missing.

| Canonical resource | Artwork |
| --- | --- |
| Gold | gold.png |
| Lumber | lumber.png |
| Steel | steel.png |
| Electricity | electricity.png |
| resource_42 (Pharaoh Coin) | pharaoh-coin.png |
| Mastery Sigil | mastery-sigil.png |
| Electric Totem Essence | electric-totem.png |
| Earth Totem Essence | earth-totem.png |
| Fire Totem Essence | fire-totem.png |
| Water Totem Essence | water-totem.png |

The user confirmed the purple hexagonal badge is Mastery Sigil. The blue battery, purple dragon stone, red feather and golden fruit are not needed for current calculators and are intentionally excluded. Other resources retain fallback icons until matching artwork is provided. The first four resource icons and the confirmed essence/coin icons appear everywhere ResourceLabel is used, including the dashboard, research and building summary/detail totals. Achievement costs keep the existing fallback until matching item art is confirmed.

Check on device: numbers and labels remain identical to Build 15; view both appearance modes, research/building totals and level details; M/B and exact values remain available. No further design changes. The help-text and screenshot review and final M6 QA remain open before TestFlight.

## Build 17 (0.7.2)

Added the confirmed Triumph Badge (`TriumphBadge` → `triumph-badge.png`), cropped above the quantity from the supplied image. The total is now 11 resource illustrations. No screenshot of the user’s profile and no inventory counts are bundled.

The Home dashboard now uses an eager adaptive layout for its two cards (vertical on compact widths and accessibility text sizes, horizontal on regular widths). Resource disclosure changes content height immediately instead of animating a lazy grid. An additional 88 points of actual scroll content below the Achievements link allow that link to be scrolled clear of the floating tab bar. Core, other screens and calculation data are unchanged.

Manual regression: on the same iPhone simulator used for Build 16, expand research resources, then building resources, and swipe upward until the complete Achievements card is above the tab bar and can be opened. Repeat after collapse / re-expand, navigate back, test in both appearances and portrait/landscape (including iPad). Source checks do not prove the actual runtime scrolling behaviour; native Xcode/Simulator verification is required.
