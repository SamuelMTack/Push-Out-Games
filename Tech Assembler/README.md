# Tech Assembler

A precision electronics assembly and PCB trace restoration puzzle game built for **Godot 4.8** (`GL Compatibility`).

## Features
- **6 Handcrafted Tech Devices** spanning classic and modern hardware:
  1. **Pocket Brick 3310** *(Classic Cellphone)* — Main RF PCB repair + monochrome LCD boot
  2. **GameBuddy DMG-89** *(Retro Handheld / Game Boy)* — 8-bit CPU & Sound PCB routing + olive dot-matrix boot
  3. **FlipStar V9** *(Clamshell Cellphone)* — Dual repairs: Logic Board + torn Polyimide Hinge Flex Ribbon
  4. **NovaPhone X12** *(Flagship Smartphone)* — Layered assembly with A12 SoC PCB, USB-C Sub-board & MagCharge Coil
  5. **PocketAdvance SP** *(32-Bit Handheld)* — High-density 5-net ARM7 Mainboard & Power Regulator PCB
  6. **AeroBook Pro 16** *(Ultrabook Laptop)* — Master 8×8 System Motherboard (CPU + GPU dies), DDR5 RAM, Trackpad Controller, NVMe SSD, Dual-Fan Vapor Cooler & BIOS POST boot
- **Interactive PCB Trace Repair Microscope**: Drag orthogonally from gold pin pads to redraw severed copper traces without shorts or crossing IC chips/burnt pads. Includes Undo, Clear, live continuity pulses, and Schematic Hints.
- **Spatial & Layered Workbench Puzzles**: Rotate components (`R` or Right-Click) to align gold connector tabs, respect layered dependencies (Base -> Sub-board -> Top Shield/Cooler/Battery), and toggle X-Ray Blueprint hints (`H`).
- **Endless Trace Lab**: Procedurally generated, verified-solvable PCB trace routing puzzles across Easy (5×5), Medium (6×6), Hard (7×7), and Expert (8×8).
- **Workshop Shop & Persistence**: Earn Workshop Credits to unlock technician tools (*Magnetic Calipers*, *Thermal Trace Scanner*, *Gold-Plated Solder Tip*, *Precision Orientation Jig*) and ESD Workbench Mat Themes, saved to `user://tech_assembler_save.json`.
