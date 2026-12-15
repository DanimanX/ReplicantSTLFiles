#!/usr/bin/env python3
"""Validate exported STL parts: manifoldness, bounding box, volume, footprint."""
import struct, sys, glob, os
import numpy as np


def load_stl(path):
    with open(path, 'rb') as f:
        data = f.read()
    if data[:5] == b'solid' and b'facet' in data[:400]:
        # ASCII: fall back to regex
        import re
        v = np.array(re.findall(rb'vertex\s+([-\d.eE+]+)\s+([-\d.eE+]+)\s+([-\d.eE+]+)', data), dtype=np.float64)
        tris = v.reshape(-1, 3, 3)
    else:
        n = struct.unpack('<I', data[80:84])[0]
        rec = np.dtype([('n', '<3f4'), ('v', '<9f4'), ('a', '<u2')])
        arr = np.frombuffer(data[84:84 + n * 50], dtype=rec)
        tris = arr['v'].reshape(-1, 3, 3).astype(np.float64)
    return tris


def analyze(path):
    tris = load_stl(path)
    np_tris = tris.astype(np.float64)
    # quantize vertices to weld (OpenSCAD writes exact doubles)
    key = np.round(np_tris.reshape(-1, 3), 6)
    uniq, inv = np.unique(key, axis=0, return_inverse=True)
    faces = inv.reshape(-1, 3)

    # edge map: directed edges (a->b). Manifold closed if every undirected edge has
    # exactly 2 faces and opposite orientation.
    e = np.concatenate([faces[:, [0, 1]], faces[:, [1, 2]], faces[:, [2, 0]]])
    e_sorted = np.sort(e, axis=1)
    # count occurrences of undirected edges
    keys = e_sorted[:, 0].astype(np.int64) * len(uniq) + e_sorted[:, 1]
    uniq_e, counts = np.unique(keys, return_counts=True)
    bad_edges = int(np.sum(counts != 2))
    # directed duplicates (non-orientable / flipped)
    dkeys = e[:, 0].astype(np.int64) * len(uniq) + e[:, 1]
    _, dcounts = np.unique(dkeys, return_counts=True)
    dup_dir = int(np.sum(dcounts > 1))

    # signed volume
    v0 = np_tris[:, 0]; v1 = np_tris[:, 1]; v2 = np_tris[:, 2]
    vol = float(np.sum(np.einsum('ij,ij->i', v0, np.cross(v1, v2))) / 6.0)

    bmin = np_tris.reshape(-1, 3).min(0)
    bmax = np_tris.reshape(-1, 3).max(0)

    # non-zero area faces
    cross = np.cross(v1 - v0, v2 - v0)
    area = np.linalg.norm(cross, axis=1) / 2
    degenerate = int(np.sum(area < 1e-9))

    return dict(path=path, tris=len(np_tris), verts=len(uniq),
                bbox_min=bmin, bbox_max=bmax, size=bmax - bmin,
                volume=vol, bad_edges=bad_edges, dup_dir=dup_dir,
                degenerate=degenerate)


def main():
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'dock-t8-nts3-fm1', 'stl')
    files = sorted(glob.glob(os.path.join(root, '*.stl')))
    if not files:
        print('no STL files found'); sys.exit(1)
    ok = True
    for f in files:
        r = analyze(f)
        status = 'OK' if (r['bad_edges'] == 0 and r['dup_dir'] == 0 and r['volume'] > 0) else 'FAIL'
        if status != 'OK':
            ok = False
        print(f"{os.path.basename(f):20s} {status:4s} tris={r['tris']:6d} verts={r['verts']:5d} "
              f"size=({r['size'][0]:6.2f},{r['size'][1]:6.2f},{r['size'][2]:6.2f}) "
              f"minZ={r['bbox_min'][2]:6.2f} vol={r['volume']/1000:8.1f}cm3 "
              f"bad_edges={r['bad_edges']} dup_dir={r['dup_dir']} degen={r['degenerate']}")
    sys.exit(0 if ok else 2)


if __name__ == '__main__':
    main()
