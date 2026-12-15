# Replicant Dock 01 — T-8 + FM-1 + NTS-3 / RG34XX

A modular desktop dock for the **Roland T-8 Beat Machine**, the **M-VAVE FM-1**
synth and a rear bay that takes either a **Korg NTS-3 kaoss pad** or an
**Anbernic RG34XX** handheld through a drop-in cartridge.

Three interlocking modules sit on one continuous **12° ramp**, dovetail-linked
front to back, and all print flat with no supports. The rear bay is a recessed
socket that accepts one of two printed cartridges, so the same dock switches
between the Kaoss pad and the RG34XX in seconds.

![Replicant Dock 01 with NTS-3](renders/hero_nts3.png)

| With Korg NTS-3 (NTS-3 cartridge) | With Anbernic RG34XX (RG cartridge) |
|---|---|
| ![NTS-3](renders/hero_nts3.png) | ![RG34XX](renders/hero_rg34xx.png) |

| Exploded view | Five printable parts |
|---|---|
| ![Exploded](renders/exploded.png) | ![Parts](renders/parts.png) |

## Device dimensions used

| Device | Width | Depth | Height | Source |
|---|---|---|---|---|
| Roland AIRA Compact T-8 | 188 mm | 106 mm | 36.2 mm | Roland product specifications |
| M-VAVE FM-1 | 161.5 mm | 96.5 mm | 28.6 mm | M-VAVE product page |
| Korg NTS-3 kaoss pad | 104 mm | 101 mm | 39 mm | Korg product specifications |
| Anbernic RG34XX | 144.6 mm | 81.8 mm | 24.8 mm | Anbernic product page |

Each pocket is cut **1.5 mm larger per side** than the device (`fit = 1.5`),
for a 3 mm total slop that absorbs FDM shrinkage and gives room to lift the
unit out.

## What you print

Five STL files in [`stl/`](stl/). All are watertight, single-shell meshes,
exported in assembly coordinates with a flat bottom on `Z = 0` (the two
cartridges are exported flat in their own print frame).

| File | Part | Size (mm) | Volume | Notes |
|---|---|---|---|---|
| `t8.stl` | Module 01, T-8 | 208.0 × 130.9 × 40.8 | 540 cm³ | Front module, pockets the T-8. Blind dovetail grooves at the back. |
| `fm1.stl` | Module 02, FM-1 | 208.0 × 142.9 × 67.3 | 1226 cm³ | Middle module, pockets the FM-1. Two dovetail tabs at the front, grooves at the back. |
| `bay.stl` | Module 03, bay | 208.0 × 166.1 × 97.4 | 2114 cm³ | Rear module, tall block with the 156 × 116 mm cartridge socket. Two dovetail tabs at the front. |
| `cradle_nts3.stl` | NTS-3 cartridge | 156.0 × 116.0 × 16.0 | 200 cm³ | Drops into the bay socket. Pocket for the NTS-3 (107 × 104 mm), finger scoop at the back. |
| `cradle_rg34xx.stl` | RG34XX cartridge | 156.0 × 116.0 × 16.0 | 188 cm³ | Drops into the bay socket. Pocket for the RG34XX (147.6 × 84.8 mm), finger scoop and USB-C cable notch. |

Mount them with the title-end at the front: T-8 → FM-1 → bay, sliding the
dovetails of each module down into the grooves of the one in front.

## Print settings

Designed for 0.4 mm nozzle FDM, all parts flat on the bed, **no supports**:

- Layer height 0.2 mm (0.16 mm for nicer engraving)
- 3 perimeters, 4 top/bottom layers
- 15–20 % infill (gyroid or cubic); the bay module is the tallest and prints
  best in PETG or with 20 % infill
- Dovetails have **0.3 mm clearance per side** (`dt_clr`), so they should slide
  together after a light deburr; scale the tabs or the clearance parameter if
  your printer runs tight or loose
- Bed size: the modules are 208 mm wide — fits any 220 × 220 mm bed or larger.
  If your bed is smaller, raise `tilt` or lower `wall_w`/`fit` in the source.
- Total filament for the full set: roughly 400–450 g at 20 % infill
  (PLA density 1.24 g/cm³) — the exact figure depends on your slicer infill.

Suggested colors: charcoal/slate for the dock modules, amber/orange for the
cartridges (as in the renders), or match the T-8 orange for a two-tone build.

## Engraved labels

The dock carries 0.6 mm deep engraved labels: `ROLAND T-8 BEAT MACHINE` and
`M-VAVE FM-1 SYNTHESIZER` on the front rims, `KORG NTS-3 / ANBERNIC RG34XX`
on the bay, and `REPLICANT` / `DOCK 01` on the side rails. The cartridges are
labelled `KORG NTS-3` / `KAOSS PAD` and `ANBERNIC` / `RG34XX`.

Set `show_labels = false` in the source for a clean, text-free version.

## Cable routing

- Each of the three modules has an open **cable corridor** between it and the
  next one (12 mm gap, `gap`), so patch and USB cables can drop behind the
  modules instead of pulling over the controls.
- The T-8 and FM-1 pockets have a **36 mm cable notch** in the back rim.
- The bay has a cable slot through the back wall of the socket and the NTS-3
  cartridge has a finger scoop / the RG34XX cartridge a USB-C notch in the
  front rim so the handheld can charge while seated.

![Rear view](renders/back.png)

## Parametric source

Everything is generated from [`src/dock.scad`](src/dock.scad) with OpenSCAD
2021.01 or newer. Open it in OpenSCAD and use the Customizer, or override from
the command line:

```bash
openscad -D 'part="t8"'          -o stl/t8.stl          src/dock.scad
openscad -D 'part="fm1"'         -o stl/fm1.stl         src/dock.scad
openscad -D 'part="bay"'         -o stl/bay.stl         src/dock.scad
openscad -D 'part="cradle_nts3"' -o stl/cradle_nts3.stl src/dock.scad
openscad -D 'part="cradle_rg34xx"' -o stl/cradle_rg34xx.stl src/dock.scad
```

Key parameters:

| Group | Parameter | Default | Meaning |
|---|---|---|---|
| Geometry | `tilt` | 12° | Ramp angle of the whole dock |
| Geometry | `z0` | 6 mm | Ramp height at the dock front edge |
| Geometry | `rim_h` | 9 mm | Rim height above each pocket floor |
| Geometry | `fit` | 1.5 mm | Device clearance per side |
| Geometry | `front_rim` | 8 mm | Pocket-to-edge margin |
| Geometry | `wall_w` | 208 mm | Overall dock width |
| Geometry | `gap` | 12 mm | Cable corridor between modules |
| Dovetails | `dt_root` / `dt_tip` | 20 / 28 mm | Tab width at root / tip |
| Dovetails | `dt_clr` | 0.3 mm | Dovetail clearance per side |
| Dovetails | `dt_span` | 55 mm | Half spacing of the two tabs |
| Bay | `cart_w` / `cart_d` | 156 / 116 mm | Cartridge footprint |
| Bay | `socket_depth` | 16 mm | Socket depth from the rim plane |
| Devices | `t8_w`, `t8_d`, `t8_t` … | see table above | Official device dimensions; edit to fit another unit |

From the repository root, run `tools/build.sh dock-t8-nts3-fm1` to re-export
all STLs and `tools/build.sh --renders` to regenerate the renders.

## How the bay works

The bay module (`bay.stl`) is a single block with a 156.6 × 116.6 × 16 mm
socket. Each cartridge is the same footprint with a device pocket cut into it
and sits flush with the bay rim when dropped in:

- `cradle_nts3.stl` carries the **Korg NTS-3** (104 × 101 × 39 mm) at a
  pocket floor 8 mm above its bottom, so the XY pad sits proud of the bay rim
  at the right height.
- `cradle_rg34xx.stl` carries the **Anbernic RG34XX** (144.6 × 81.8 × 24.8 mm)
  in a wider, shallower pocket, with a USB-C cable notch in the front rim.

Because the cartridges are separate, the same front half of the dock
(T-8 + FM-1) works with either device, and new cartridges can be added later
without reprinting the dock.

## Validation

The repository ships a lightweight checker (`tools/check_stl.py`) and the
model was tested before publishing:

- every STL is a closed, manifold, single-volume mesh: zero bad edges, zero
  duplicated directed edges, zero degenerate triangles;
- assembly interference was checked in OpenSCAD with boolean intersections:
  T-8 ↔ FM-1, FM-1 ↔ bay, bay ↔ NTS-3 cartridge, bay ↔ RG34XX cartridge and
  each seated device against its pocket are all **empty** (no overlaps);
- overall assembled footprint: ~208 × 398 mm on the ramp plus the device
  heights, 12° incline.

## License

GPL-3.0 — see the repository [LICENSE](../LICENSE).
