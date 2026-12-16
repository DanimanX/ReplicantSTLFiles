# Replicant STL Files

3D-printable racks, docks, stands and accessories for synthesizers, grooveboxes
and handhelds, by [DanimanX](https://github.com/DanimanX).

Every project lives in its own folder with a parametric OpenSCAD source,
exported STLs ready to slice, Cycles renders and a README with print notes.
All models are designed for support-free FDM printing.

## Projects

| Folder | What it is | Devices |
|---|---|---|
| [rack-t8-nts3-fm1](rack-t8-nts3-fm1/) | Upright modular rack at 60°, three dovetail-linked flat plates on two rear legs, plus two drop-in cartridges for the top bay. | Roland T-8, M-VAVE FM-1, Korg NTS-3 kaoss pad, Anbernic RG34XX |

![Replicant Rack 01](rack-t8-nts3-fm1/renders/hero_nts3.png)

## Repository layout

```
.
├── rack-t8-nts3-fm1/
│   ├── src/rack.scad        # parametric OpenSCAD model (Customizer-ready)
│   ├── stl/                 # exported printable parts (leg.stl printed twice)
│   ├── renders/             # Cycles 3D renders
│   └── README.md            # BOM, dimensions, print + assembly notes
├── tools/
│   ├── build.sh             # export + validate all projects (optional renders)
│   ├── check_stl.py         # manifold / bounding-box / volume checks
│   ├── render_rack.py       # Blender Cycles renderer driven by the .scad echo
│   ├── sycl_shim.cpp        # workaround for Blender / libsycl version mixes
│   └── sycl_shim.so         # prebuilt shim (x86_64 Linux)
├── LICENSE                  # GPL-3.0
└── README.md
```

## Building

Requirements: [OpenSCAD](https://openscad.org/) 2021.01 or newer,
Python 3 with NumPy (for validation), and Blender 4.x/5.x only if you want to
re-render the previews.

```bash
tools/build.sh                 # export STLs + validate
tools/build.sh --renders       # also re-render previews with Blender
tools/build.sh rack-t8-nts3-fm1 --renders   # one project only
```

The renderer reads the derived layout from the `REPLICANT_LAYOUT` /
`REPLICANT_FRAMES` echo in the OpenSCAD file, so renders always match the
current geometry. On machines where Blender fails with an undefined
`sycl::_V1::detail::defaultAsyncHandler` symbol, `tools/build.sh` automatically
preloads `tools/sycl_shim.so` (rebuild it with
`g++ -shared -fPIC -o tools/sycl_shim.so tools/sycl_shim.cpp`).

To modify a model, open its `src/rack.scad` in OpenSCAD — the parameters are
grouped for the Customizer, and `-D 'part="t8"'` selects a single STL export.

## License

GPL-3.0. See [LICENSE](LICENSE).
