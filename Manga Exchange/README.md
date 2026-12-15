# Manga Exchange (Godot 4.8)

**Manga Exchange** is a high-pressure **Simulated Manga Stock Exchange** game built for **Godot Engine 4.8** (`GL Compatibility`).
Buy and flip collectible fake Manga books on the **Tokyo Manga Exchange (TMX)** floor where prices surge and crash dynamically based on **Issue Number**, **Print Rarity**, and **Mint Condition Grade**, inspect **10 custom illustrated Manga covers** with interactive **holographic foil shaders**, act on **Advance Hype Briefs** that drop far ahead of public market waves, and smash your profit quota before the **Closing Bell** expires!

## Key Features
- **Real-Time Simulated Manga Stock Exchange**:
  - **Issue, Rarity & Condition Pricing Engine**: Every active floor listing is a distinct collectible volume combining:
    - **Issue Multipliers**: `Vol. 1 (DEBUT #1 ×1.65)`, `Vol. 0 (PREQUEL ×1.50)`, `FINAL VOL. (×1.45)`, `Vol. 50 (ANNIV ×1.32)`, `Key Arcs (×1.15–1.18)`, `Standard Prints (×1.00)`, and `Reprint Editions (×0.80)`.
    - **6 Collector Rarity Grades**: `COMMON (×1.00)` → `UNCOMMON (×1.38)` → `RARE (×1.95)` → `ULTRA RARE (×2.85)` → `1ST-PRINT FOIL (×4.25)` → `MYTHIC GRAIL (×6.40)` — higher rarities also carry wilder intraday volatility!
    - **Mint Grading Slabs**: `8.5 VF` through `10.0 PRISTINE (×1.28)`.
  - **Live Interactive Stock Chart & Mini Sparklines**: Track real-time price waves, your dashed golden **Average Buy Cost** benchmark line, catalyst trigger beacons, session High/Low, and a continuously scrolling LED **Exchange Ticker Tape**.
- **10 Custom Fake Manga Covers + Holographic Foil Inspector**:
  - Every Manga series features bespoke `640×960` portrait cover artwork framed inside an acrylic TMX collector grading slab.
  - Rare, Ultra Rare, 1st-Print Foil, and Mythic Grail covers gleam with a custom GL-Compatibility **Holographic Foil Shader (`foil_card_holo.gdshader`)** that tilts interactively with your mouse cursor.
  - Click any cover (or press **`[F]`**) to pause the clock and admire the full-resolution cover, read the manga's synopsis & mangaka bio, preview all 6 rarity foil finishes, or open the **Cover Vault (`[G]`)**.
- **Advance Hype Briefs ("Insider Wire")**:
  - Insider leads (`OFFICIAL PRESS`, `VERIFIED LEAK`, and `FORUM RUMOR`) drop **15–30+ seconds in advance** of market impact with live countdown bars.
  - Spot an upcoming **Anime Leak**, **Odaiba Statue Reveal**, or **Auction Record** early, click the brief to jump straight to that manga while it's still cheap, load up before the timer hits `0s`, ride the wave, and **sell near the peak** (or dump ahead of a **Mass Reprint Crash**!).
- **Strict Exchange Timer & Closing Bell Panic**:
  - Choose between **COLLECTOR (`95s`)**, **AKIBA PRO (`75s`)**, and **BLITZ FLOOR (`55s`)** difficulties.
  - Final 15 seconds trigger **Closing Bell Panic** — pulsing crimson backdrop vignette, faster volatility, heartbeat countdown ticks, and tenths-of-a-second clock pressure.
  - Clear each day's quota to advance to escalating multi-day runs while banking profits into your persistent **Broker Vault** for **6 Permanent Desk Upgrades** (*Insider Wire Tap*, *Zero-Fee Brokerage*, *Hype Fact-Checker AI*, *Grail Auction Pass*, *Starting Capital Fund*, and *After-Hours Bell*).
- **Zero External Audio Dependencies & Auto-Save**:
  - Procedural 16-bit `AudioStreamWAV` synthesizer (`SfxPlayer`) generates opening/closing brass bells, buy/sell chimes, teletype news alerts, hype surges, crash buzzers, urgent countdown heartbeats, and upgrade fanfares.
  - Career progress, Vault Cash, upgrades, and collection stats auto-save to `user://manga_exchange_save.cfg`.

## The 10 Collectible Fake Manga Series

| Ticker | Title | Author | Genre | Base Price |
| :-: | :--- | :--- | :--- | :-: |
| `KNTR` | **KATANA RAMEN** | Chef Kenji Blade | Shonen Battle | `$24` |
| `SLCE` | **SLICE OF VOID** | Sora Boba | Cosmic Slice | `$27` |
| `MCH9` | **MECHA SHIBA 9000** | Barko Hideo | Cyber Mecha | `$30` |
| `DRFT` | **TURBO TOFU DRIFT** | Takumi Soy | Street Racing | `$33` |
| `NECR` | **NECRO BARISTA** | Gothika Roast | Dark Fantasy | `$38` |
| `NOVA` | **GALAXY IDOL NOVA** | Stardust Miku | Space Idol | `$41` |
| `SHGN` | **CYBER SHOGUN ZERO** | Kuro Volt | Cyber Samurai | `$44` |
| `ABYS` | **ABYSSAL FISHING CLUB** | Captain Krill | Eldritch Sea | `$48` |
| `CHRN` | **CHRONO ALCHEMIST** | Tick-Tock Mori | Steampunk RPG | `$58` |
| `DRGN` | **DRAGON EMPEROR** | Kurogane Ryuu | Mythic Shonen | `$76` |

## Controls & Fast-Trading Hotkeys
- `1`–`8` / `↑` / `↓` / `W` — Instantly select Manga listing `#1`–`#8`
- **Click any Advance Hype Brief** — Jump directly to that target Manga
- `Q` / `B` — **BUY** selected quantity (`x1` / `x5` / `x10` / `MAX`)
- `A` — **ALL-IN BUY** (max affordable copies)
- `E` / `X` — **SELL** selected quantity
- `D` — **DUMP ALL** copies of selected Manga
- `Z` / `Tab` — Cycle order quantity (`x1` / `x5` / `x10` / `MAX`)
- `L` — **LIQUIDATE ALL** open positions
- `F` (or click Hero Cover) — Open Full-Size **Holographic Cover Inspector** (pauses timer)
- `G` — Open **Manga Cover Vault** (all 10 series)
- `P` / `Esc` — Pause / Resume trading floor

## Running
Open `Manga Exchange/project.godot` in **Godot 4.8** and press **F5** (Play).
