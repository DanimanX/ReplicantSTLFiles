# Replicant Rack 01 — T-8 + FM-1 + NTS-3 / RG34XX

An upright modular desktop rack for the **Roland T-8 Beat Machine**, the
**M-VAVE FM-1** synth and a top bay that takes either a **Korg NTS-3 kaoss pad**
or an **Anbernic RG34XX** handheld through a drop-in cartridge.

Three flat plates stack vertically on a **60° rack angle** facing the user:
T-8 at the bottom, FM-1 in the middle, the cartridge bay on top. The plates
link with screw-free dovetails and the rack stands on two rear legs that slide
into dovetail grooves cut into the back of the FM-1 plate. Everything prints
flat on the bed, no supports.

![Replicant Rack 01 with NTS-3](renders/hero_nts3.png)

| With Korg NTS-3 | With Anbernic RG34XX |
|---|---|
| ![NTS-3](renders/hero_nts3.png) | ![RG34XX](renders/hero_rg34xx.png) |

| Exploded view | All printable parts |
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
for 3 mm total slop that absorbs FDM shrinkage and gives room to lift the
unit out.

## What you print

Six STL files in [`stl/`](stl/) — the leg is printed twice, for **7 pieces**
in total. All are watertight single-shell meshes, exported flat with their
bottom on `Z = 0`:

| File | Part | Size (mm) | Volume | Qty | Notes |
|---|---|---|---|---|---|
| `t8.stl` | Module 01, T-8 | 208.0 × 129.0 × 14.0 | 183 cm³ | 1 | Bottom plate. Blind dovetail grooves on its top edge. |
| `fm1.stl` | Module 02, FM-1 | 208.0 × 130.5 × 14.0 | 202 cm³ | 1 | Middle plate. Two dovetail tabs below, grooves above, leg grooves in the back. |
| `bay.stl` | Module 03, bay | 208.0 × 143.6 × 14.0 | 163 cm³ | 1 | Top plate. Cartridge socket open at the top, 2 mm back membrane. |
| `cradle_nts3.stl` | NTS-3 cartridge | 156.0 × 116.0 × 12.0 | 116 cm³ | 1 | Drops into the bay socket. Pocket for the NTS-3, finger scoop at the top. |
| `cradle_rg34xx.stl` | RG34XX cartridge | 156.0 × 116.0 × 12.0 | 101 cm³ | 1 | Drops into the bay socket. Wider pocket, finger scoop, USB-C notch at the bottom. |
| `leg.stl` | Rear leg | 151.6 × 127.9 × 10.0 | 41 cm³ | **2** | Dovetail tenon at the top, angled foot on the desk. |

Assembled footprint: about **208 × 227 × 345 mm** (width × depth × height)
with the NTS-3 cartridge seated, leaning back 60°.

## Print settings

Designed for 0.4 mm nozzle FDM, every part flat on the bed, **no supports**:

- Layer height 0.2 mm (0.16 mm for nicer engraving)
- 3 perimeters, 4 top/bottom layers
- 15–20 % infill (gyroid or cubic)
- Dovetails have **0.3 mm clearance per side** (`dt_clr`) for the plates and
  **0.25 mm** (`groove_clr`) for the legs; deburr lightly and slide together.
  Adjust the clearance parameters if your printer runs tight or loose.
- Bed size: the widest part is 208 mm — fits any 220 × 220 mm bed or larger.
- Total filament for the set: roughly 120–150 g at 20 % infill (PLA density
  1.24 g/cm³) — exact figure depends on your slicer infill.

Suggested colors: charcoal/slate for the plates, amber/orange for the
cartridges (as in the renders), steel grey for the legs.

## Assembly

1. Print the three plates, the two cartridges and **two** copies of the leg.
2. Slot the T-8 tabs into the bottom dovetail grooves of the FM-1 plate.
3. Slot the FM-1 tabs into the bottom grooves of the bay plate.
4. Slide the two legs into the dovetail grooves on the back of the FM-1
   bottom rim, from each side; the angled feet rest on the desk and set the
   60° lean. The legs are interchangeable (mirror-symmetric).
5. Drop the NTS-3 or RG34XX cartridge into the top socket, device in its
   pocket, and place the rack on a flat surface.

![Rear view](renders/back.png)

## Cable routing

- A 6 mm gap (`gap`) between plates opens a cable corridor behind each module,
  so patch and USB cables drop down the back of the rack.
- The cartridges have a finger scoop on the top rim, and the RG34XX cartridge
  adds a **USB-C cable notch** in the centre of its bottom rim so the handheld
  can charge while seated.

## Engraved labels

The plates carry 0.6 mm deep engraved labels: `ROLAND T-8 BEAT MACHINE`,
`M-VAVE FM-1 SYNTHESIZER`, `KORG NTS-3 / ANBERNIC RG34XX` on the rims and
`REPLICANT` / `RACK 01` on the side rails. The cartridges are labelled
`KORG NTS-3` / `KAOSS PAD` and `ANBERNIC` / `RG34XX`.

Set `show_labels = false` in the source for a clean, text-free version.

## Parametric source

Everything is generated from [`src/rack.scad`](src/rack.scad) with OpenSCAD
2021.01 or newer. Open it in OpenSCAD and use the Customizer, or override from
the command line:

```bash
openscad -D 'part="t8"'           -o stl/t8.stl           src/rack.scad
openscad -D 'part="fm1"'          -o stl/fm1.stl          src/rack.scad
openscad -D 'part="bay"'          -o stl/bay.stl          src/rack.scad
openscad -D 'part="cradle_nts3"'  -o stl/cradle_nts3.stl  src/rack.scad
openscad -D 'part="cradle_rg34xx"' -o stl/cradle_rg34xx.stl src/rack.scad
openscad -D 'part="leg"'          -o stl/leg.stl          src/rack.scad
```

Key parameters:

| Group | Parameter | Default | Meaning |
|---|---|---|---|
| Geometry | `tilt` | 60° | Rack angle from horizontal (lean-back) |
| Geometry | `wall_w` | 208 mm | Overall rack width |
| Geometry | `plate_t` | 14 mm | Plate thickness |
| Geometry | `rim_h` | 9 mm | Pocket rim above the pocket floor |
| Geometry | `rim_fb` | 10 mm | Rim in front of / behind each pocket |
| Geometry | `fit` | 1.5 mm | Device clearance per side |
| Geometry | `gap` | 6 mm | Cable gap between plates |
| Dovetails | `dt_root` / `dt_tip` | 20 / 28 mm | Tab width at root / tip |
| Dovetails | `dt_clr` | 0.3 mm | Plate dovetail clearance per side |
| Dovetails | `engage` | 5 mm | Tab engagement into the plate below |
| Bay | `cart_w` / `cart_d` | 156 / 116 mm | Cartridge footprint |
| Legs | `leg_t` / `leg_foot` | 10 / 40 mm | Leg thickness / foot length |
| Legs | `leg_foot_back` | 215 mm | World Y of the rear foot edge |
| Devices | `t8_w`, `t8_d`, `t8_t` … | see table above | Official device dimensions; edit to fit another unit |

From the repository root, run `tools/build.sh rack-t8-nts3-fm1` to re-export
all STLs and `tools/build.sh --renders` to regenerate the renders.

## How the bay works

The bay plate (`bay.stl`) has a 156.6 × 116.6 × 12 mm socket open at the top,
with a 2 mm back membrane and side posts above the seated cartridge. Each
cartridge is the same 156 × 116 × 12 mm footprint with a device pocket cut
into it and sits flush in the socket:

- `cradle_nts3.stl` carries the **Korg NTS-3** (104 × 101 × 39 mm).
- `cradle_rg34xx.stl` carries the **Anbernic RG34XX** (144.6 × 81.8 × 24.8 mm)
  in a wider, shallower pocket with a USB-C cable notch.

Because the cartridges are separate, the same T-8 + FM-1 + bay rack works with
either device, and new cartridges can be added later without reprinting the
plates.

## Validation

The repository ships a lightweight checker (`tools/check_stl.py`) and the
model was tested before publishing:

- every STL is a closed, manifold, single-volume mesh: zero bad edges, zero
  duplicated directed edges;
- assembly interference was checked in OpenSCAD with boolean intersections:
  T-8 ↔ FM-1, FM-1 ↔ bay, bay ↔ NTS-3 cartridge, bay ↔ RG34XX cartridge and
  both legs against the FM-1 plate are all **empty** (no overlaps);
- assembled footprint: 208 × 227 × 345 mm, 60° rack angle.

## License

GPL-3.0 — see the repository [LICENSE](../LICENSE).
