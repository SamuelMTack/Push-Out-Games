# Crownfall RPG Chess

A dark-fantasy **Tactical RPG Chess** game built for **Godot 4.8** (`GL Compatibility`, dynamically scalable from 720p up to **4K UHD 3840×2160** and 21:9 Ultrawide) by **Push-Out Games**.

Every chess piece is a named RPG hero that earns **Experience (XP)** from capturing foes, breaking shields, checking enemy Monarchs, and unleashing **6 unique class abilities** — leveling from **Lv.1 Initiate** up to **Lv.5 Mythic Paragon**!

---

## Core RPG Chess Systems

### Authentic Chess + Hero Leveling (Lv.1–Lv.5)
- **Full Chess Rules:** Castling (Kingside & Queenside), En Passant, Pawn Promotion (preserving all earned XP & Hero Level!), Check, Checkmate, Stalemate, and Insufficient Material draws — with King-safety validation on every standard move **and** every active ability.
- **Capture & Action XP:** Pawns (+35 XP), Knights/Bishops (+60 XP), Rooks (+85 XP), Queens (+120 XP), plus **+15 XP per enemy hero level above 1**, Check bonuses (+10 XP), and Ability XP.
- **Leveling Payoffs:** Lower ability cooldowns, glowing **Lv.3–Lv.5 Class Auras**, **Lv.3 Tier-2 Ability Upgrades**, and **1-Hit Arcane/Iron Shields** (which absorb one lethal capture or strike before shattering; Kings can never be Shielded or Stunned).

### 6 Unique Class Abilities & Passives
| Piece Class | Passive Trait | Active Ability (`[Q]`) | Lv.3 Upgrade |
|-------------|---------------|------------------------|--------------|
| **Vanguard Pawn** | *Relentless March*: +35% XP; Lv.3+ can flank 1 tile sideways into empty squares | **Vanguard Bash**: Smash & capture an enemy directly in front (1 tile forward) | Also grants a **1-Hit Iron Shield** (CD 2t) |
| **Tempest Knight** | *Shockwave Steed*: +15 XP per stunned foe; Lv.3+ normal captures give +15 XP | **Thunder Trample**: Leap to an L-square and **Stun** adjacent enemy pieces for 1 turn | Also shatters adjacent enemy **Shields** (CD 2t) |
| **Arcanist Bishop** | *Sacred Insight*: Bonus XP for warding allies or smiting foes | **Divine Mend & Smite**: Along a clear diagonal (range 3), **Shield** an Ally OR **Smite** an Enemy (destroys foes `Lv <= Bishop`, else Stuns!) | Range expands to **5 tiles** (CD 2t) |
| **Ironclad Rook** | *Living Bastion*: Gains a 1-Hit Iron Shield at Lv.2 and on every Level Up | **Catapult Siege**: Fire along rank/file (range 4, arcing over 1 piece) to destroy Pawn/Knight/Bishop or Stun Rook/Queen for 2 turns | **Unlimited range** + **Fortress Swap** with aligned Allies (CD 3t) |
| **Sovereign Queen** | *Imperial Aura*: Allies within 1 tile earn +25% bonus XP | **Astral Blink**: Teleport to any empty tile within 2 squares & release a **Violet Nova** breaking Shields & Stunning up to 2 adjacent foes | Teleport range expands to **3 tiles** (CD 3t) |
| **Crowned Monarch** | *Crown's Inspiration*: Leveling up grants +20 XP to all living allies | **Royal Rally**: Reset Ability Cooldowns, cleanse Stun, and grant +15 XP to allies within 2 tiles | Reaches the **entire battlefield** (CD 3t) |

---

## Modes, Audio & Visuals
- **6 Battle Modes:** Apprentice AI, Tactician AI, Grandmaster AI (alpha-beta search that actively uses RPG abilities & hunts leveled heroes), **Champion Blitz (Start Lv.3)**, **Boss Trial — Obsidian Overlord**, and **Local 2-Player (Pass & Play)**.
- **Original Soundtrack & Procedural SFX:** Dual-deck crossfading `MusicManager` with 2 seamless orchestral WAV tracks (*Throne Room Gambit* & *Royal Siege*) + 16-voice synthesized sound effects (`SfxPlayer`).
- **4K Graphics & VFX:** Painted cathedral backdrop, GPU throne-hall masonry & torchlight shader, 4K sculpted vector `PieceRenderer`, smooth leap/slide animations, spell beams, shockwaves, golden level-up pillars, and floating XP popups.

## Controls
- **Left-Click** — Select piece / move / confirm target
- **`[Q]` or Right-Click** — Toggle & cast Selected Hero's Active Ability
- **`[H]`** — Open / Close Hero Ability Codex
- **`F11` / `Alt+Enter`** — Toggle 4K Fullscreen
- **`Esc`** — Cancel Ability Mode or open Settings
