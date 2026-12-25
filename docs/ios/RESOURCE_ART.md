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
