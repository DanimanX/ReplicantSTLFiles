// =====================================================================
//  REPLICANT DOCK 01  -  T-8 + FM-1 + NTS-3 / RG34XX
//  Parametric modular desktop dock (OpenSCAD 2021.01+)
//
//  Layout (front -> back, three modules on one continuous 12 deg ramp):
//    01  Roland T-8     (188 x 106 x 36.2 mm)
//    02  M-VAVE FM-1    (161.5 x 96.5 x 28.6 mm)
//    03  Bay module:  Korg NTS-3 kaoss pad (104 x 101 x 39 mm)
//                     OR Anbernic RG34XX (144.6 x 81.8 x 24.8 mm)
//                     via one of two drop-in cartridges
//
//  Print:  every module prints as shown, bottom on Z = 0, no supports.
//          All STLs are exported in assembly coordinates.
//          The two cartridges are exported flat (their own print frame).
//
//  Select the part with -D 'part="t8"' etc. or in the Customizer.
// =====================================================================

/* [Part selection] */
part = "preview"; // [preview:Assembled preview, t8:T-8 module, fm1:FM-1 module, bay:Bay module, cradle_nts3:NTS-3 cartridge, cradle_rg34xx:RG34XX cartridge, dev_t8:Preview T-8, dev_fm1:Preview FM-1, dev_nts3:Preview NTS-3, dev_rg34xx:Preview RG34XX]

/* [Dock geometry] */
tilt = 12;          // ramp angle (deg)
z0 = 6;             // pocket-floor height at the dock front edge (mm)
rim_h = 9;          // rim height above the pocket floor (mm)
outer_r = 4;        // outer corner radius (mm)
pocket_r = 1;       // pocket corner radius (mm)
fit = 1.5;          // device clearance per side (mm)
front_rim = 8;      // rim in front of / behind a device pocket (mm)
wall_w = 208;       // overall dock width (mm)
gap = 12;           // cable corridor between modules (mm)
label_depth = 0.6;  // engraving depth (mm)
show_labels = true;

/* [Dovetail joints] */
engage = 4;         // dovetail engagement into the previous module (mm)
dt_clr = 0.3;       // dovetail clearance (mm)
dt_root = 20;       // tab width at the module face (mm)
dt_tip = 28;        // tab width at the tip (mm)
dt_span = 55;       // half distance between the two tabs (mm, from centre)
tab_l = gap + engage;
tab_h = gap + engage; // (unused alias kept for clarity)

/* [Devices] (official dimensions, mm) */
t8_w = 188.0;   t8_d = 106.0;  t8_t = 36.2;
fm1_w = 161.5;  fm1_d = 96.5;  fm1_t = 28.6;
nts_w = 104.0;  nts_d = 101.0; nts_t = 39.0;
rg_w = 144.6;   rg_d = 81.8;   rg_t = 24.8;

/* [Bay cartridge socket] */
socket_depth = 16;  // socket recess depth from the rim plane (mm)
cart_clr = 0.3;     // cartridge clearance per side (mm)
cart_w = 156;       // cartridge width (mm)
cart_d = 116;       // cartridge depth (mm)
cradle_floor = 8;   // cartridge pocket floor above its own bottom (mm)
cradle_lip = 3;     // material left under scoop / notch (mm)
bay_margin_fb = 8;  // bay module front/back rim around the socket (mm)

/* [Text] */
fontname = "Liberation Sans:style=Bold";

/* [Preview] */
preview_cradle = "nts3"; // [nts3:NTS-3, rg34xx:RG34XX, none:No cartridge]

// ---------------------------------------------------------------------
//  Derived values
// ---------------------------------------------------------------------
$fn = 40;
sin_t = sin(tilt);
cos_t = cos(tilt);

// Pocket sizes
t8_pw = t8_w + 2*fit;   t8_pd = t8_d + 2*fit;
fm1_pw = fm1_w + 2*fit; fm1_pd = fm1_d + 2*fit;
nts_pw = nts_w + 2*fit; nts_pd = nts_d + 2*fit;
rg_pw = rg_w + 2*fit;   rg_pd = rg_d + 2*fit;

// Module sizes (local X = width, local Y = depth along the ramp)
t8_W = wall_w;  t8_D = t8_pd + 2*front_rim;
fm1_W = wall_w; fm1_D = fm1_pd + 2*front_rim;
bay_W = wall_w; bay_D = cart_d + 2*cart_clr + 2*bay_margin_fb;

// Module placement along the ramp (assembled local Y offsets)
t8_Y0 = 0;
fm1_Y0 = t8_D + gap;
bay_Y0 = t8_D + gap + fm1_D + gap;
total_D = bay_Y0 + bay_D;

// Socket footprint (bay-module coordinates)
socket_w = cart_w + 2*cart_clr;
socket_d = cart_d + 2*cart_clr;
socket_x0 = (bay_W - socket_w)/2;
socket_y0 = bay_margin_fb;

// Local Z floor for each module: something safely below the world Z=0 plane,
// so the bed trim turns it into a flat bottom.
function local_H(y0, d) = (((y0 + d)*sin_t + z0)/cos_t) + 10;

// ---------------------------------------------------------------------
//  2D helpers
// ---------------------------------------------------------------------
module rrect(x0, y0, w, d, r) {
    translate([x0 + r, y0 + r])
        offset(r = r)
            square([w - 2*r, d - 2*r]);
}

// Dovetail tab sketch: root at y = 0, tip at y = -len, centred on x = 0
module dovetail_2d(len = tab_l, w_root = dt_root, w_tip = dt_tip) {
    polygon([
        [-w_root/2, 0],
        [ w_root/2, 0],
        [ w_tip/2, -len],
        [-w_tip/2, -len]
    ]);
}

// Width of the tab at distance t from its root
function tab_w(t) = dt_root + (dt_tip - dt_root) * t / tab_l;

// Dovetail groove sketch (clearance included), mouth at y = 0, bottom at y = -engage
module groove_2d() {
    w_mouth = tab_w(gap) + 2*dt_clr;
    w_bot   = dt_tip + 2*dt_clr;
    polygon([
        [-w_mouth/2,  1],
        [ w_mouth/2,  1],
        [ w_mouth/2,  0],
        [ w_bot/2,   -engage],
        [-w_bot/2,   -engage],
        [-w_mouth/2,  0]
    ]);
}

// ---------------------------------------------------------------------
//  Generic builders (module-local frame, pocket floor at z = 0)
// ---------------------------------------------------------------------
module pocket_cut(w, d, x0, y0) {
    translate([0, 0, -0.01])
        linear_extrude(height = rim_h + 20)
            rrect(x0, y0, w, d, pocket_r);
}

module label(txt, sz, x, y, rot = 0) {
    if (show_labels) {
        translate([x, y, rim_h - label_depth])
            rotate([0, 0, rot])
                linear_extrude(height = label_depth + 0.4, convexity = 4)
                    text(txt, size = sz, font = fontname,
                         halign = "center", valign = "center");
    }
}

// Vertical dovetail tabs on the FRONT face (protrude to local y < 0)
module front_tabs(H) {
    for (xc = [wall_w/2 - dt_span, wall_w/2 + dt_span]) {
        translate([xc, 0, -H])
            linear_extrude(height = H + rim_h)
                dovetail_2d();
    }
}

// Matching grooves cut into the BACK face (local y = D)
module back_grooves(D, H) {
    for (xc = [wall_w/2 - dt_span, wall_w/2 + dt_span]) {
        translate([xc, D, -H])
            linear_extrude(height = H + rim_h + 8)
                groove_2d();
    }
}

// Cable notch in the back rim (centred)
module back_cable_notch(D, nw = 36, nh = 4) {
    translate([wall_w/2 - nw/2, D - front_rim - 1, rim_h - nh])
        cube([nw, front_rim + 2, nh + 4]);
}

// ---------------------------------------------------------------------
//  Module 01 : Roland T-8
// ---------------------------------------------------------------------
module t8_module_local() {
    H = local_H(t8_Y0, t8_D);
    x0 = (t8_W - t8_pw)/2;
    y0 = front_rim;
    difference() {
        translate([0, 0, -H])
            linear_extrude(height = H + rim_h)
                rrect(0, 0, t8_W, t8_D, outer_r);
        pocket_cut(t8_pw, t8_pd, x0, y0);
        back_grooves(t8_D, H);
        back_cable_notch(t8_D);
        label("ROLAND T-8  BEAT MACHINE", 4.0, t8_W/2, front_rim/2);
        label("REPLICANT", 4.6, 4.25, t8_D/2, rot = 90);
        label("DOCK 01", 4.6, t8_W - 4.25, t8_D/2, rot = -90);
    }
}

// ---------------------------------------------------------------------
//  Module 02 : M-VAVE FM-1
// ---------------------------------------------------------------------
module fm1_module_local() {
    H = local_H(fm1_Y0, fm1_D);
    x0 = (fm1_W - fm1_pw)/2;
    y0 = front_rim;
    difference() {
        union() {
            translate([0, 0, -H])
                linear_extrude(height = H + rim_h)
                    rrect(0, 0, fm1_W, fm1_D, outer_r);
            front_tabs(H);
        }
        pocket_cut(fm1_pw, fm1_pd, x0, y0);
        back_grooves(fm1_D, H);
        back_cable_notch(fm1_D);
        label("M-VAVE FM-1  SYNTHESIZER", 4.0, fm1_W/2, front_rim/2);
        label("REPLICANT", 4.6, 4.25, fm1_D/2, rot = 90);
        label("DOCK 01", 4.6, fm1_W - 4.25, fm1_D/2, rot = -90);
    }
}

// ---------------------------------------------------------------------
//  Module 03 : Bay (NTS-3 / RG34XX cartridge socket)
// ---------------------------------------------------------------------
module bay_module_local() {
    H = local_H(bay_Y0, bay_D);
    difference() {
        union() {
            translate([0, 0, -H])
                linear_extrude(height = H + rim_h)
                    rrect(0, 0, bay_W, bay_D, outer_r);
            front_tabs(H);
        }
        // cartridge socket
        translate([0, 0, rim_h - socket_depth])
            linear_extrude(height = socket_depth + 20)
                rrect(socket_x0, socket_y0, socket_w, socket_d, outer_r + 0.35);
        // cable slot through the back wall of the socket
        translate([bay_W/2 - 18, bay_D - bay_margin_fb - 2, rim_h - socket_depth + 5])
            cube([36, bay_margin_fb + 4, socket_depth + 5]);
        label("KORG NTS-3 / ANBERNIC RG34XX", 3.8, bay_W/2, bay_margin_fb/2);
        label("REPLICANT", 4.6, 4.25, bay_D/2, rot = 90);
        label("DOCK 01", 4.6, bay_W - 4.25, bay_D/2, rot = -90);
    }
}

// ---------------------------------------------------------------------
//  Drop-in cartridges (flat print frame, bottom on Z = 0)
// ---------------------------------------------------------------------
module cradle_nts3_local() {
    H = socket_depth;
    x0 = (cart_w - nts_pw)/2;
    y0 = (cart_d - nts_pd)/2;
    difference() {
        linear_extrude(height = H)
            rrect(0, 0, cart_w, cart_d, outer_r);
        translate([0, 0, cradle_floor])
            linear_extrude(height = H - cradle_floor + 20)
                rrect(x0, y0, nts_pw, nts_pd, pocket_r);
        // finger scoop at the back edge
        translate([cart_w/2, cart_d, cradle_floor + cradle_lip])
            cylinder(h = H + 2, r = 8);
        // labels on the side decks
        if (show_labels) {
            translate([x0/2, cart_d/2, H - label_depth])
                rotate([0, 0, 90])
                    linear_extrude(height = label_depth + 0.4)
                        text("KORG NTS-3", size = 4.2, font = fontname,
                             halign = "center", valign = "center");
            translate([cart_w - x0/2, cart_d/2, H - label_depth])
                rotate([0, 0, -90])
                    linear_extrude(height = label_depth + 0.4)
                        text("KAOSS PAD", size = 4.2, font = fontname,
                             halign = "center", valign = "center");
        }
    }
}

module cradle_rg34xx_local() {
    H = socket_depth;
    x0 = (cart_w - rg_pw)/2;
    y0 = (cart_d - rg_pd)/2;
    difference() {
        linear_extrude(height = H)
            rrect(0, 0, cart_w, cart_d, outer_r);
        translate([0, 0, cradle_floor])
            linear_extrude(height = H - cradle_floor + 20)
                rrect(x0, y0, rg_pw, rg_pd, pocket_r);
        // finger scoop at the back edge
        translate([cart_w/2, cart_d, cradle_floor + cradle_lip])
            cylinder(h = H + 2, r = 8);
        // USB-C cable notch in the centre of the front rim
        translate([cart_w/2 - 9, -1, cradle_floor + cradle_lip])
            cube([18, 8, H + 2]);
        if (show_labels) {
            translate([cart_w/2 - 36, cart_d - 7, H - label_depth])
                linear_extrude(height = label_depth + 0.4)
                    text("ANBERNIC", size = 4.0, font = fontname,
                         halign = "center", valign = "center");
            translate([cart_w/2 + 36, cart_d - 7, H - label_depth])
                linear_extrude(height = label_depth + 0.4)
                    text("RG34XX", size = 4.0, font = fontname,
                         halign = "center", valign = "center");
        }
    }
}

// ---------------------------------------------------------------------
//  Placement + bed trim (world coordinates, flat bottom on Z = 0)
// ---------------------------------------------------------------------
module bed_trim() {
    translate([-2000, -2000, -2000]) cube([4000, 4000, 2000]);
}

module placed(y0) {
    translate([0, 0, z0])
        rotate([tilt, 0, 0])
            translate([0, y0, 0])
                children();
}

module t8_world() {
    difference() { placed(t8_Y0) t8_module_local(); bed_trim(); }
}

module fm1_world() {
    difference() { placed(fm1_Y0) fm1_module_local(); bed_trim(); }
}

module bay_world() {
    difference() { placed(bay_Y0) bay_module_local(); bed_trim(); }
}

// Cartridge seated in the bay socket (bay-local placement)
module cradle_in_socket(kind = "nts3") {
    translate([0, 0, z0])
        rotate([tilt, 0, 0])
            translate([0, bay_Y0, 0])
                translate([socket_x0 + cart_clr, socket_y0 + cart_clr,
                           rim_h - socket_depth]) {
                    if (kind == "nts3") cradle_nts3_local();
                    else if (kind == "rg34xx") cradle_rg34xx_local();
                }
}

// ---------------------------------------------------------------------
//  Preview device solids (for renders only, not for printing)
// ---------------------------------------------------------------------
module dev_box(w, d, t) {
    translate([-w/2, -d/2, 0]) cube([w, d, t]);
}

module dev_t8_world() {
    placed(t8_Y0)
        translate([wall_w/2, front_rim + t8_pd/2, 0])
            dev_box(t8_w, t8_d, t8_t);
}

module dev_fm1_world() {
    placed(fm1_Y0)
        translate([wall_w/2, front_rim + fm1_pd/2, 0])
            dev_box(fm1_w, fm1_d, fm1_t);
}

module dev_in_cart(w, d, t, pw, pd) {
    // cartridge-local frame: device centred in its pocket, on the pocket floor
    translate([cart_w/2, (cart_d - pd)/2 + pd/2, cradle_floor])
        dev_box(w, d, t);
}

module dev_nts3_world() {
    placed(bay_Y0)
        translate([socket_x0 + cart_clr, socket_y0 + cart_clr,
                   rim_h - socket_depth])
            dev_in_cart(nts_w, nts_d, nts_t, nts_pw, nts_pd);
}

module dev_rg34xx_world() {
    placed(bay_Y0)
        translate([socket_x0 + cart_clr, socket_y0 + cart_clr,
                   rim_h - socket_depth])
            dev_in_cart(rg_w, rg_d, rg_t, rg_pw, rg_pd);
}

// Layout echo (parsed by tools/render_dock.py; harmless for STL export)
echo(REPLICANT_LAYOUT = [tilt, z0, rim_h, socket_x0, bay_Y0, socket_y0,
                         rim_h - socket_depth, wall_w, total_D]);
// Device anchor frames: [module_Y0, local_x, local_y, local_z, w, d, t]
echo(REPLICANT_FRAMES = [
    [t8_Y0,  wall_w/2, front_rim + t8_pd/2, 0, t8_w, t8_d, t8_t],
    [fm1_Y0, wall_w/2, front_rim + fm1_pd/2, 0, fm1_w, fm1_d, fm1_t],
    [bay_Y0, socket_x0 + cart_clr + cart_w/2, socket_y0 + cart_clr + cart_d/2,
     (rim_h - socket_depth) + cradle_floor, nts_w, nts_d, nts_t],
    [bay_Y0, socket_x0 + cart_clr + cart_w/2, socket_y0 + cart_clr + cart_d/2,
     (rim_h - socket_depth) + cradle_floor, rg_w, rg_d, rg_t]
]);
// ---------------------------------------------------------------------
//  Output selection
// ---------------------------------------------------------------------
if (part == "t8") t8_world();
else if (part == "fm1") fm1_world();
else if (part == "bay") bay_world();
else if (part == "cradle_nts3") cradle_nts3_local();
else if (part == "cradle_rg34xx") cradle_rg34xx_local();
else if (part == "dev_t8") dev_t8_world();
else if (part == "dev_fm1") dev_fm1_world();
else if (part == "dev_nts3") dev_nts3_world();
else if (part == "dev_rg34xx") dev_rg34xx_world();
else if (part == "preview") {
    color([0.16, 0.17, 0.19]) t8_world();
    color([0.20, 0.21, 0.24]) fm1_world();
    color([0.14, 0.15, 0.17]) bay_world();
    if (preview_cradle != "none")
        color([0.75, 0.45, 0.15]) cradle_in_socket(preview_cradle);
}
