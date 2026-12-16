// =====================================================================
//  REPLICANT RACK 01  -  T-8 + FM-1 + NTS-3 / RG34XX
//  Parametric upright desktop rack (OpenSCAD 2021.01+)
//
//  Layout (bottom -> top, rack leaning back 60 deg, facing the user):
//    01  Roland T-8     (188 x 106 x 36.2 mm)
//    02  M-VAVE FM-1    (161.5 x 96.5 x 28.6 mm)
//    03  Bay module:  Korg NTS-3 kaoss pad (104 x 101 x 39 mm)
//                     OR Anbernic RG34XX (144.6 x 81.8 x 24.8 mm)
//                     via one of two drop-in cartridges
//  Two screw-free dovetail legs hold the rack upright at the back.
//
//  Print:  every part prints flat on Z = 0, no supports.
//          STLs are exported in their own flat print frame:
//            modules/cartridges: X width, Y up-slope, Z plate thickness
//            leg:  X = world Y (depth), Y = world Z (height), Z = thickness
//          Select a part with -D 'part="t8"' or in the Customizer.
// =====================================================================

/* [Part selection] */
part = "preview"; // [preview:Assembled preview, t8:T-8 module, fm1:FM-1 module, bay:Bay module, cradle_nts3:NTS-3 cartridge, cradle_rg34xx:RG34XX cartridge, leg:Rear leg (print 2)]

/* [Rack geometry] */
tilt = 60;          // rack angle from horizontal (deg)
wall_w = 208;       // overall rack width (mm)
plate_t = 14;       // module / cartridge plate thickness (mm)
rim_h = 9;          // pocket rim above the pocket floor (mm)
rim_fb = 10;        // rim in front of / behind each device pocket (mm)
outer_r = 4;        // outer corner radius (mm)
pocket_r = 1;       // pocket corner radius (mm)
fit = 1.5;          // device clearance per side (mm)
gap = 6;            // cable gap between modules (mm)
foot_cut = 2;       // bottom trim for a flat desk pad (mm)
label_depth = 0.6;  // engraving depth (mm)
show_labels = true;

/* [Dovetail joints] */
engage = 5;         // tab engagement into the module below (mm)
dt_clr = 0.3;       // joint clearance per side (mm)
dt_root = 20;       // tab width at the module face (mm)
dt_tip = 28;        // tab width at the tip (mm)
dt_span = 55;       // half distance between the two tabs (mm)
tab_l = gap + engage;

/* [Devices] (official dimensions, mm) */
t8_w = 188.0;   t8_d = 106.0;  t8_t = 36.2;
fm1_w = 161.5;  fm1_d = 96.5;  fm1_t = 28.6;
nts_w = 104.0;  nts_d = 101.0; nts_t = 39.0;
rg_w = 144.6;   rg_d = 81.8;   rg_t = 24.8;

/* [Bay cartridge socket] */
cart_w = 156;        // cartridge width (mm)
cart_d = 116;        // cartridge height along the slope (mm)
cart_clr = 0.3;      // cartridge clearance per side (mm)
bay_membrane = 2;    // back membrane behind the cartridge (mm)
bay_bottom_rim = 10; // rim below the socket (mm)
bay_top_lip = 6;     // side posts above the seated cartridge (mm)

/* [Rear legs] */
leg_t = 10;          // leg thickness (mm)
leg_top = 20;        // leg top face width along the slope (mm)
leg_foot = 40;       // foot length on the desk (mm)
leg_foot_back = 215; // world Y of the rear foot edge (mm)
leg_x = 14;          // inset of the left leg from the rack side (mm)
groove_mouth = 4;    // dovetail groove width at the back face (mm)
groove_bottom = 7;   // dovetail groove width at the groove bottom (mm)
groove_depth = 6;    // dovetail groove depth into the plate (mm)
groove_clr = 0.25;   // dovetail clearance (mm)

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
tan_t = tan(tilt);

// Device pockets
t8_pw = t8_w + 2*fit;   t8_pd = t8_d + 2*fit;
fm1_pw = fm1_w + 2*fit; fm1_pd = fm1_d + 2*fit;
nts_pw = nts_w + 2*fit; nts_pd = nts_d + 2*fit;
rg_pw = rg_w + 2*fit;   rg_pd = rg_d + 2*fit;

// Module depths along the slope
t8_W = wall_w;  t8_D = t8_pd + 2*rim_fb;
fm1_W = wall_w; fm1_D = fm1_pd + 2*rim_fb;
bay_W = wall_w; bay_D = cart_d + 2*cart_clr + bay_bottom_rim + bay_top_lip;

// Stations along the slope (assembled, 0 = bottom of the T-8)
t8_Y0 = 0;
fm1_Y0 = t8_D + gap;
bay_Y0 = fm1_Y0 + fm1_D + gap;
total_S = bay_Y0 + bay_D;

// Plate thicknesses
socket_depth = plate_t - bay_membrane;   // cartridge thickness
cart_t = socket_depth;

// Cartridge socket in the bay module
socket_x0 = (bay_W - (cart_w + 2*cart_clr))/2;
cart_x = socket_x0 + cart_clr;
cart_y = bay_bottom_rim + cart_clr;
cart_z = bay_membrane;

// Leg placement
leg_l_x = leg_x;
leg_r_x = wall_w - leg_x - leg_t;
leg_s = fm1_Y0 + rim_fb/2;               // groove centre along the slope

// Leg attachment point P in world (Y, Z) on the back face
P_y = leg_s*cos_t;
P_z = leg_s*sin_t - foot_cut;
U = [cos_t, sin_t];                      // up-slope unit vector (Y, Z)
M = [-sin_t, cos_t];                     // inward normal into the panel

// Groove / tenon cross-section width functions
function hw(t) = groove_mouth/2 + (groove_bottom - groove_mouth)/2 * t / groove_depth;
ten_t_end = groove_depth - groove_clr;
function ten_hw(t) = hw(t) - groove_clr;

// Point in the leg frame: u along the slope, t into the panel (t < 0 outward)
function ut_pt(u, t) = [P_y + u*U[0] + t*M[0], P_z + u*U[1] + t*M[1]];

// Point on the desk (world Z = 0) at world Y = yd, expressed in (u, t)
function desk_pt(yd) =
    let (u = (yd - P_y - P_z*tan_t)*cos_t,
         t = -(P_z + u*sin_t)/cos_t)
    ut_pt(u, t);

// ---------------------------------------------------------------------
//  2D helpers
// ---------------------------------------------------------------------
module rrect(x0, y0, w, d, r) {
    translate([x0, y0])
        offset(r = r)
            offset(delta = -r)
                square([w, d]);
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

function tab_w(t) = dt_root + (dt_tip - dt_root) * t / tab_l;

// Dovetail groove sketch (clearance included), mouth at y = 0, bottom at y = -engage
module slope_groove_2d() {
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

// Dovetail groove cross-section for the legs, in (slope y, depth z), centred at y = 0
module leg_groove_2d() {
    polygon([
        [-groove_mouth/2, -1],
        [ groove_mouth/2, -1],
        [ groove_mouth/2,  0],
        [ groove_bottom/2, groove_depth],
        [-groove_bottom/2, groove_depth],
        [-groove_mouth/2,  0]
    ]);
}

// Extrude a 2D shape drawn in (p, q) along local X from x0 to x1,
// mapping (p, q, r) -> (x0 + r, p, q). Used for Y-Z profile features.
module yz_extrude_x(x0, x1) {
    multmatrix([[0, 0, 1, x0],
                [1, 0, 0, 0],
                [0, 1, 0, 0],
                [0, 0, 0, 1]])
        linear_extrude(height = x1 - x0, convexity = 4)
            children();
}

// ---------------------------------------------------------------------
//  Generic module builders (module-local flat frame, z = 0 on the bed)
// ---------------------------------------------------------------------
module pocket_cut(w, d, x0, y0) {
    translate([0, 0, plate_t - rim_h])
        linear_extrude(height = rim_h + 1)
            rrect(x0, y0, w, d, pocket_r);
}

module label(txt, sz, x, y, rot = 0, ztop = plate_t) {
    if (show_labels) {
        translate([x, y, ztop - label_depth])
            rotate([0, 0, rot])
                linear_extrude(height = label_depth + 0.4, convexity = 4)
                    text(txt, size = sz, font = fontname,
                         halign = "center", valign = "center");
    }
}

// Tabs on the down-slope face (protrude to local y < 0), full plate thickness
module front_tabs() {
    for (xc = [wall_w/2 - dt_span, wall_w/2 + dt_span]) {
        translate([xc, 0, 0])
            linear_extrude(height = plate_t)
                dovetail_2d();
    }
}

// Matching grooves cut into the up-slope face (local y = D)
module slope_grooves(D) {
    for (xc = [wall_w/2 - dt_span, wall_w/2 + dt_span]) {
        translate([xc, D, -1])
            linear_extrude(height = plate_t + 2)
                slope_groove_2d();
    }
}

// World-horizontal foot trim: removes the wedge y*sin(tilt) + z*cos(tilt) < foot_cut
module foot_trim() {
    yA = foot_cut/sin_t;
    zA = foot_cut/cos_t;
    yz_extrude_x(-1, wall_w + 1)
        polygon([
            [-1, -1],
            [yA + 2, -1],
            [yA, 0],
            [0, zA],
            [-1, zA + 2]
        ]);
}

// Finger scoop in the up-slope rim of a cartridge pocket
module top_scoop(x, y_pocket_top, y_rim_end, w = 28, depth = 3) {
    translate([x - w/2, y_pocket_top - 3, plate_t - rim_h + depth])
        cube([w, (y_rim_end - y_pocket_top) + 4, rim_h + 2]);
}

// ---------------------------------------------------------------------
//  Module 01 : Roland T-8   (bottom of the rack)
// ---------------------------------------------------------------------
module t8_module_local() {
    x0 = (t8_W - t8_pw)/2;
    y0 = rim_fb;
    difference() {
        linear_extrude(height = plate_t)
            rrect(0, 0, t8_W, t8_D, outer_r);
        pocket_cut(t8_pw, t8_pd, x0, y0);
        foot_trim();
        slope_grooves(t8_D);
        label("ROLAND T-8  BEAT MACHINE", 4.0, t8_W/2, rim_fb/2);
        label("REPLICANT", 4.6, 4.25, t8_D/2, rot = 90);
        label("RACK 01", 4.6, t8_W - 4.25, t8_D/2, rot = -90);
    }
}

// ---------------------------------------------------------------------
//  Module 02 : M-VAVE FM-1   (middle of the rack + leg mounts)
// ---------------------------------------------------------------------
module fm1_module_local() {
    x0 = (fm1_W - fm1_pw)/2;
    y0 = rim_fb;
    difference() {
        union() {
            linear_extrude(height = plate_t)
                rrect(0, 0, fm1_W, fm1_D, outer_r);
            front_tabs();
        }
        pocket_cut(fm1_pw, fm1_pd, x0, y0);
        slope_grooves(fm1_D);
        // leg dovetail grooves in the back face of the bottom rim
        // left leg enters from the left side, right leg from the right side
        yz_extrude_x(-1, leg_l_x + leg_t)
            translate([rim_fb/2, 0]) leg_groove_2d();
        yz_extrude_x(leg_r_x, fm1_W + 1)
            translate([rim_fb/2, 0]) leg_groove_2d();
        label("M-VAVE FM-1  SYNTHESIZER", 4.0, fm1_W/2, rim_fb/2);
        label("REPLICANT", 4.6, 4.25, fm1_D/2, rot = 90);
        label("RACK 01", 4.6, fm1_W - 4.25, fm1_D/2, rot = -90);
    }
}

// ---------------------------------------------------------------------
//  Module 03 : Bay   (top of the rack, cartridge socket)
// ---------------------------------------------------------------------
module bay_module_local() {
    difference() {
        union() {
            linear_extrude(height = plate_t)
                rrect(0, 0, bay_W, bay_D, outer_r);
            front_tabs();
        }
        // cartridge socket: open at the top, 2 mm back membrane, side posts stay
        translate([0, 0, bay_membrane])
            linear_extrude(height = plate_t - bay_membrane + 1)
                rrect(socket_x0, bay_bottom_rim,
                      cart_w + 2*cart_clr,
                      (bay_D - bay_bottom_rim) + 1,
                      outer_r + 0.35);
        label("KORG NTS-3 / ANBERNIC RG34XX", 3.8, bay_W/2, bay_bottom_rim/2);
        label("REPLICANT", 4.6, 4.25, bay_D/2, rot = 90);
        label("RACK 01", 4.6, bay_W - 4.25, bay_D/2, rot = -90);
    }
}

// ---------------------------------------------------------------------
//  Drop-in cartridges (flat print frame, z = 0 on the bed)
// ---------------------------------------------------------------------
module cradle_nts3_local() {
    x0 = (cart_w - nts_pw)/2;
    y0 = (cart_d - nts_pd)/2;
    difference() {
        linear_extrude(height = cart_t)
            rrect(0, 0, cart_w, cart_d, outer_r);
        translate([0, 0, cart_t - rim_h])
            linear_extrude(height = rim_h + 1)
                rrect(x0, y0, nts_pw, nts_pd, pocket_r);
        top_scoop(cart_w/2, y0 + nts_pd, cart_d);
        label("KORG NTS-3", 4.2, x0/2, cart_d/2, rot = 90, ztop = cart_t);
        label("KAOSS PAD", 4.2, cart_w - x0/2, cart_d/2, rot = -90, ztop = cart_t);
    }
}

module cradle_rg34xx_local() {
    x0 = (cart_w - rg_pw)/2;
    y0 = (cart_d - rg_pd)/2;
    difference() {
        linear_extrude(height = cart_t)
            rrect(0, 0, cart_w, cart_d, outer_r);
        translate([0, 0, cart_t - rim_h])
            linear_extrude(height = rim_h + 1)
                rrect(x0, y0, rg_pw, rg_pd, pocket_r);
        top_scoop(cart_w/2, y0 + rg_pd, cart_d);
        // USB-C cable notch in the centre of the bottom rim
        translate([cart_w/2 - 9, -1, cart_t - rim_h + 2.6])
            cube([18, y0 + 4, rim_h + 2]);
        label("ANBERNIC", 4.0, cart_w/2 - 36, cart_d - 7, ztop = cart_t);
        label("RG34XX", 4.0, cart_w/2 + 36, cart_d - 7, ztop = cart_t);
    }
}

// ---------------------------------------------------------------------
//  Rear leg (flat print frame: x = world Y, y = world Z, z = thickness)
// ---------------------------------------------------------------------
module leg_local() {
    th = leg_top/2;
    difference() {
        linear_extrude(height = leg_t)
            polygon([
                ut_pt(-th, 0),
                ut_pt(-(ten_hw(0)), 0),
                ut_pt(-(ten_hw(ten_t_end)), ten_t_end),
                ut_pt( (ten_hw(ten_t_end)), ten_t_end),
                ut_pt( (ten_hw(0)), 0),
                ut_pt(th, 0),
                desk_pt(leg_foot_back),
                desk_pt(leg_foot_back - leg_foot)
            ]);
        if (show_labels) {
            // small orientation mark on the outer face
            translate([P_y - 18, P_z - 80, leg_t - label_depth])
                rotate([0, 0, -18])
                    linear_extrude(height = label_depth + 0.4)
                        text("R01", size = 6, font = fontname,
                             halign = "center", valign = "center");
        }
    }
}

// ---------------------------------------------------------------------
//  Assembly placement (world coordinates; desk plane at Z = 0)
// ---------------------------------------------------------------------
module rack_place(Y0) {
    translate([0, 0, -foot_cut])
        rotate([tilt, 0, 0])
            translate([0, Y0, 0])
                children();
}

module cartridge_in_socket(kind = "nts3") {
    rack_place(bay_Y0)
        translate([cart_x, cart_y, cart_z]) {
            if (kind == "nts3") cradle_nts3_local();
            else if (kind == "rg34xx") cradle_rg34xx_local();
        }
}

module leg_world(x_pos) {
    multmatrix([[0, 0, 1, x_pos],
                [1, 0, 0, 0],
                [0, 1, 0, 0],
                [0, 0, 0, 1]])
        leg_local();
}

// Layout echo for tools/render_rack.py (harmless for STL export)
echo(REPLICANT_LAYOUT = [tilt, foot_cut, wall_w, t8_Y0, fm1_Y0, bay_Y0,
                         cart_x, cart_y, cart_z, leg_l_x, leg_r_x, leg_t]);
// Device anchor frames: [station_Y0, local_x, local_y, local_z, w, d, t]
echo(REPLICANT_FRAMES = [
    [t8_Y0, wall_w/2, rim_fb + t8_pd/2, plate_t - rim_h, t8_w, t8_d, t8_t],
    [fm1_Y0, wall_w/2, rim_fb + fm1_pd/2, plate_t - rim_h, fm1_w, fm1_d, fm1_t],
    [bay_Y0, cart_x + cart_w/2,
     cart_y + cart_d/2, cart_z + cart_t - rim_h,
     nts_w, nts_d, nts_t],
    [bay_Y0, cart_x + cart_w/2,
     cart_y + cart_d/2, cart_z + cart_t - rim_h,
     rg_w, rg_d, rg_t]
]);

// ---------------------------------------------------------------------
//  Output selection
// ---------------------------------------------------------------------
if (part == "t8") t8_module_local();
else if (part == "fm1") fm1_module_local();
else if (part == "bay") bay_module_local();
else if (part == "cradle_nts3") cradle_nts3_local();
else if (part == "cradle_rg34xx") cradle_rg34xx_local();
else if (part == "leg") leg_local();
else if (part == "preview") {
    color([0.16, 0.17, 0.19]) rack_place(t8_Y0) t8_module_local();
    color([0.20, 0.21, 0.24]) rack_place(fm1_Y0) fm1_module_local();
    color([0.14, 0.15, 0.17]) rack_place(bay_Y0) bay_module_local();
    color([0.55, 0.57, 0.60]) leg_world(leg_l_x);
    color([0.55, 0.57, 0.60]) leg_world(leg_r_x);
    if (preview_cradle != "none")
        color([0.75, 0.45, 0.15]) cartridge_in_socket(preview_cradle);
}
