const std = @import("std");
const core = @import("core.zig");
const iso = @import("iso.zig");
const draw = @import("draw.zig");
const rl = @import("rl.zig").c;

const Vec2 = core.Vec2;
const Color = core.Color;

const Palette = struct {
    skin: Color,
    hair: Color,
    primary: Color,
    secondary: Color,
    accent: Color,
    metal: Color,
    cloak: Color,
    eye: Color,
};

const Weapon = enum { none, sword, staff, bow, crossbow, axe, club, dagger };

const Style = struct {
    robe: bool = false,
    dress: bool = false,
    cloak: bool = false,
    hood: bool = false,
    helmet: bool = false,
    crown: bool = false,
    circlet: bool = false,
    beard: bool = false,
    headscarf: bool = false,
    hat: bool = false,
    bulk: f32 = 1.0,
    weapon: Weapon = .none,
    glow_eyes: bool = false,
    aura: bool = false,
    tattered: bool = false,
    floating: bool = false,
};

fn pal(skin: Color, hair: Color, primary: Color, secondary: Color, accent: Color, metal: Color, cloak: Color, eye: Color) Palette {
    return .{ .skin = skin, .hair = hair, .primary = primary, .secondary = secondary, .accent = accent, .metal = metal, .cloak = cloak, .eye = eye };
}

fn paletteFor(c: core.CharId) Palette {
    return switch (c) {
        .eliab => pal(core.rgba(151, 100, 68, 255), core.rgba(38, 29, 26, 255), core.rgba(184, 168, 137, 255), core.rgba(94, 76, 58, 255), core.rgba(148, 54, 48, 255), core.rgba(181, 180, 168, 255), core.rgba(78, 62, 48, 255), core.rgba(40, 26, 22, 255)),
        .vane => pal(core.rgba(190, 160, 137, 255), core.rgba(198, 199, 203, 255), core.rgba(48, 63, 92, 255), core.rgba(29, 35, 49, 255), core.rgba(132, 47, 54, 255), core.rgba(185, 190, 198, 255), core.rgba(25, 31, 46, 255), core.rgba(60, 78, 100, 255)),
        .mara => pal(core.rgba(123, 82, 55, 255), core.rgba(180, 178, 168, 255), core.rgba(91, 101, 73, 255), core.rgba(61, 68, 51, 255), core.rgba(155, 132, 85, 255), core.rgba(145, 139, 120, 255), core.rgba(63, 69, 53, 255), core.rgba(43, 31, 25, 255)),
        .grim => pal(core.rgba(160, 110, 78, 255), core.rgba(67, 49, 40, 255), core.rgba(96, 71, 53, 255), core.rgba(58, 44, 35, 255), core.rgba(136, 82, 48, 255), core.rgba(142, 130, 108, 255), core.rgba(54, 43, 34, 255), core.rgba(38, 27, 21, 255)),
        .anselm => pal(core.rgba(176, 137, 106, 255), core.rgba(213, 208, 196, 255), core.rgba(99, 88, 72, 255), core.rgba(67, 59, 49, 255), core.rgba(158, 137, 94, 255), core.rgba(147, 141, 122, 255), core.rgba(73, 67, 57, 255), core.rgba(54, 41, 31, 255)),
        .amara => pal(core.rgba(126, 79, 57, 255), core.rgba(42, 31, 28, 255), core.rgba(218, 201, 174, 255), core.rgba(167, 128, 105, 255), core.rgba(214, 172, 88, 255), core.rgba(210, 184, 111, 255), core.rgba(64, 100, 86, 255), core.rgba(44, 29, 25, 255)),
        .aldric => pal(core.rgba(190, 155, 124, 255), core.rgba(179, 175, 165, 255), core.rgba(92, 60, 112, 255), core.rgba(58, 38, 73, 255), core.rgba(207, 172, 78, 255), core.rgba(204, 177, 93, 255), core.rgba(48, 29, 57, 255), core.rgba(53, 43, 37, 255)),
        .morvane => pal(core.rgba(196, 185, 173, 255), core.rgba(31, 26, 30, 255), core.rgba(61, 20, 30, 255), core.rgba(35, 14, 20, 255), core.rgba(154, 39, 49, 255), core.rgba(112, 91, 77, 255), core.rgba(37, 10, 18, 255), core.rgba(155, 35, 40, 255)),
        .darius => pal(core.rgba(180, 145, 119, 255), core.rgba(79, 50, 35, 255), core.rgba(94, 31, 45, 255), core.rgba(56, 20, 30, 255), core.rgba(186, 135, 70, 255), core.rgba(157, 139, 111, 255), core.rgba(46, 16, 26, 255), core.rgba(58, 38, 27, 255)),
        .lys => pal(core.rgba(151, 105, 79, 255), core.rgba(91, 59, 43, 255), core.rgba(66, 108, 105, 255), core.rgba(43, 75, 74, 255), core.rgba(202, 182, 141, 255), core.rgba(154, 150, 133, 255), core.rgba(45, 83, 81, 255), core.rgba(46, 33, 26, 255)),
        .guard => pal(core.rgba(149, 109, 78, 255), core.rgba(57, 47, 38, 255), core.rgba(91, 97, 104, 255), core.rgba(54, 60, 67, 255), core.rgba(132, 42, 43, 255), core.rgba(165, 169, 173, 255), core.rgba(45, 50, 56, 255), core.rgba(33, 26, 22, 255)),
        .hound => pal(core.rgba(80, 63, 55, 255), core.rgba(47, 37, 33, 255), core.rgba(95, 74, 62, 255), core.rgba(58, 44, 38, 255), core.rgba(145, 48, 44, 255), core.rgba(120, 112, 96, 255), core.rgba(50, 39, 34, 255), core.rgba(205, 76, 54, 255)),
        .archer => pal(core.rgba(157, 116, 82, 255), core.rgba(70, 52, 38, 255), core.rgba(64, 88, 63, 255), core.rgba(43, 59, 44, 255), core.rgba(167, 136, 75, 255), core.rgba(133, 132, 114, 255), core.rgba(47, 65, 47, 255), core.rgba(36, 27, 22, 255)),
        .cultist => pal(core.rgba(173, 156, 142, 255), core.rgba(41, 29, 32, 255), core.rgba(73, 25, 35, 255), core.rgba(43, 15, 22, 255), core.rgba(147, 43, 50, 255), core.rgba(97, 82, 75, 255), core.rgba(48, 14, 22, 255), core.rgba(196, 57, 56, 255)),
        .brute => pal(core.rgba(146, 101, 70, 255), core.rgba(57, 40, 32, 255), core.rgba(88, 54, 46, 255), core.rgba(53, 34, 30, 255), core.rgba(112, 55, 44, 255), core.rgba(131, 119, 100, 255), core.rgba(51, 34, 30, 255), core.rgba(43, 29, 22, 255)),
        .wraith => pal(core.rgba(100, 112, 111, 255), core.rgba(31, 39, 41, 255), core.rgba(42, 54, 57, 255), core.rgba(27, 35, 38, 255), core.rgba(73, 151, 143, 255), core.rgba(88, 105, 103, 255), core.rgba(29, 39, 42, 255), core.rgba(111, 226, 211, 255)),
        .bandit => pal(core.rgba(155, 111, 76, 255), core.rgba(63, 45, 35, 255), core.rgba(92, 70, 48, 255), core.rgba(55, 42, 32, 255), core.rgba(147, 58, 45, 255), core.rgba(133, 123, 101, 255), core.rgba(56, 43, 34, 255), core.rgba(40, 29, 23, 255)),
        .captain => pal(core.rgba(161, 116, 79, 255), core.rgba(57, 40, 31, 255), core.rgba(66, 48, 39, 255), core.rgba(39, 29, 24, 255), core.rgba(166, 50, 43, 255), core.rgba(159, 146, 120, 255), core.rgba(43, 31, 26, 255), core.rgba(36, 25, 20, 255)),
        .assassin => pal(core.rgba(158, 127, 103, 255), core.rgba(36, 28, 31, 255), core.rgba(40, 32, 46, 255), core.rgba(24, 20, 30, 255), core.rgba(111, 48, 89, 255), core.rgba(126, 123, 132, 255), core.rgba(25, 20, 30, 255), core.rgba(46, 30, 39, 255)),
        .crier => pal(core.rgba(169, 128, 94, 255), core.rgba(94, 63, 43, 255), core.rgba(160, 139, 72, 255), core.rgba(91, 71, 47, 255), core.rgba(102, 65, 121, 255), core.rgba(155, 142, 108, 255), core.rgba(89, 68, 44, 255), core.rgba(47, 33, 26, 255)),
        .beggar => pal(core.rgba(143, 109, 82, 255), core.rgba(91, 77, 63, 255), core.rgba(97, 82, 64, 255), core.rgba(68, 58, 46, 255), core.rgba(119, 94, 64, 255), core.rgba(115, 106, 90, 255), core.rgba(67, 58, 48, 255), core.rgba(42, 31, 25, 255)),
        .priest => pal(core.rgba(183, 150, 119, 255), core.rgba(187, 184, 174, 255), core.rgba(209, 203, 184, 255), core.rgba(154, 146, 127, 255), core.rgba(192, 163, 88, 255), core.rgba(191, 183, 155, 255), core.rgba(157, 150, 133, 255), core.rgba(50, 38, 30, 255)),
        .citizen => pal(core.rgba(166, 124, 91, 255), core.rgba(72, 52, 39, 255), core.rgba(104, 88, 71, 255), core.rgba(70, 60, 49, 255), core.rgba(133, 105, 66, 255), core.rgba(136, 128, 110, 255), core.rgba(72, 62, 51, 255), core.rgba(43, 32, 25, 255)),
    };
}

fn styleFor(c: core.CharId) Style {
    return switch (c) {
        .eliab => .{ .cloak = true, .weapon = .sword },
        .vane => .{ .cloak = true, .beard = false, .weapon = .sword, .aura = true },
        .mara => .{ .dress = true, .headscarf = true },
        .grim => .{ .bulk = 1.15, .beard = true, .weapon = .club },
        .anselm => .{ .robe = true, .beard = true, .weapon = .staff, .hood = false },
        .amara => .{ .dress = true, .circlet = true, .weapon = .none },
        .aldric => .{ .robe = true, .crown = true, .beard = true, .weapon = .sword },
        .morvane => .{ .robe = true, .crown = true, .weapon = .staff, .glow_eyes = true, .aura = true, .tattered = true },
        .darius => .{ .cloak = true, .weapon = .crossbow, .aura = true },
        .lys => .{ .dress = true, .headscarf = true },
        .guard => .{ .helmet = true, .weapon = .sword },
        .hound => .{},
        .archer => .{ .hood = true, .weapon = .bow },
        .cultist => .{ .robe = true, .hood = true, .weapon = .staff, .glow_eyes = true, .tattered = true },
        .brute => .{ .bulk = 1.5, .weapon = .club, .beard = true },
        .wraith => .{ .robe = true, .hood = true, .glow_eyes = true, .floating = true, .tattered = true, .aura = true },
        .bandit => .{ .hood = true, .weapon = .sword },
        .captain => .{ .bulk = 1.25, .weapon = .axe, .hat = true, .aura = true },
        .assassin => .{ .hood = true, .weapon = .dagger, .cloak = true },
        .crier => .{ .hat = true, .weapon = .none },
        .beggar => .{ .hood = true, .weapon = .staff },
        .priest => .{ .robe = true, .weapon = .none },
        .citizen => .{ .weapon = .none },
    };
}

fn ca(c: Color, a: u8) Color {
    return core.alpha(c, a);
}

const Ctx = struct {
    base: Vec2,
    scale: f32,
    flip: f32,
    alpha: u8,
    flash: f32,
    lift: f32,
};

fn pt(c: Ctx, x: f32, y: f32) Vec2 {
    return .{ .x = c.base.x + x * c.scale * c.flip, .y = c.base.y + (y - c.lift) * c.scale };
}

fn cc(c: Ctx, color: Color) Color {
    var out = color;
    if (c.flash > 0) out = core.mixColor(out, core.WHITE, core.clamp(c.flash, 0, 1) * 0.85);
    out.a = @intFromFloat(@as(f32, @floatFromInt(out.a)) * @as(f32, @floatFromInt(c.alpha)) / 255.0);
    return out;
}

fn line(c: Ctx, x1: f32, y1: f32, x2: f32, y2: f32, thick: f32, color: Color) void {
    rl.DrawLineEx(iso.toRl(pt(c, x1, y1)), iso.toRl(pt(c, x2, y2)), thick * c.scale, cc(c, color));
}

fn circle(c: Ctx, x: f32, y: f32, r: f32, color: Color) void {
    rl.DrawCircleV(iso.toRl(pt(c, x, y)), r * c.scale, cc(c, color));
}

fn circleLine(c: Ctx, x: f32, y: f32, r: f32, color: Color) void {
    rl.DrawCircleLines(@intFromFloat(pt(c, x, y).x), @intFromFloat(pt(c, x, y).y), r * c.scale, cc(c, color));
}

fn quad(c: Ctx, ax: f32, ay: f32, bx: f32, by: f32, cx: f32, cy: f32, dx: f32, dy: f32, color: Color) void {
    const a = iso.toRl(pt(c, ax, ay));
    const b = iso.toRl(pt(c, bx, by));
    const ccx = iso.toRl(pt(c, cx, cy));
    const d = iso.toRl(pt(c, dx, dy));
    const col = cc(c, color);
    rl.DrawTriangle(a, b, ccx, col);
    rl.DrawTriangle(a, ccx, d, col);
}

fn shadow(base: Vec2, scale: f32, alpha: u8, wide: f32) void {
    rl.DrawEllipse(@intFromFloat(base.x), @intFromFloat(base.y), 17 * scale * wide, 6.5 * scale, core.rgba(0, 0, 0, @intFromFloat(85.0 * @as(f32, @floatFromInt(alpha)) / 255.0)));
}

fn drawSword(c: Ctx, hand_x: f32, hand_y: f32, attack: f32, pal_: Palette) void {
    const len: f32 = 27;
    const angle = if (attack > 0.01) core.lerp(-2.45, 0.95, core.smoothstep(attack)) else 0.62;
    const tx = hand_x + @cos(angle) * len;
    const ty = hand_y + @sin(angle) * len;
    line(c, hand_x, hand_y, tx, ty, 4.0, core.rgba(16, 14, 16, 255));
    line(c, hand_x, hand_y, tx, ty, 2.4, pal_.metal);
    line(c, hand_x, hand_y, tx, ty, 0.8, core.mixColor(pal_.metal, core.WHITE, 0.5));
    // Crossguard.
    const gx = @cos(angle + std.math.pi * 0.5) * 4.5;
    const gy = @sin(angle + std.math.pi * 0.5) * 4.5;
    line(c, hand_x - gx, hand_y - gy, hand_x + gx, hand_y + gy, 2.0, pal_.accent);
    circle(c, tx, ty, 1.1, core.WHITE);
}

fn drawStaff(c: Ctx, hand_x: f32, hand_y: f32, pal_: Palette) void {
    line(c, hand_x, hand_y, hand_x + 2, hand_y - 36, 3.4, core.rgba(45, 31, 22, 255));
    line(c, hand_x, hand_y, hand_x + 2, hand_y - 36, 1.5, core.rgba(119, 87, 57, 255));
    circle(c, hand_x + 2, hand_y - 38, 4.2, ca(pal_.accent, 90));
    circle(c, hand_x + 2, hand_y - 38, 2.4, pal_.accent);
    circle(c, hand_x + 2, hand_y - 38, 1.0, core.WHITE);
}

fn drawBow(c: Ctx, hand_x: f32, hand_y: f32, pal_: Palette) void {
    const top = pt(c, hand_x + 1, hand_y - 16);
    const bottom = pt(c, hand_x + 1, hand_y + 14);
    const mid = pt(c, hand_x - 8, hand_y - 1);
    rl.DrawLineEx(iso.toRl(top), iso.toRl(mid), 2.0, cc(c, core.rgba(108, 77, 45, 255)));
    rl.DrawLineEx(iso.toRl(mid), iso.toRl(bottom), 2.0, cc(c, core.rgba(108, 77, 45, 255)));
    rl.DrawLineEx(iso.toRl(top), iso.toRl(bottom), 1.0, cc(c, pal_.metal));
}

fn drawCrossbow(c: Ctx, hand_x: f32, hand_y: f32, pal_: Palette) void {
    line(c, hand_x - 5, hand_y - 1, hand_x + 11, hand_y - 1, 3.0, core.rgba(70, 45, 30, 255));
    line(c, hand_x + 2, hand_y - 8, hand_x + 2, hand_y + 6, 2.0, pal_.metal);
    line(c, hand_x + 2, hand_y - 8, hand_x + 10, hand_y - 8, 1.5, pal_.metal);
    line(c, hand_x + 2, hand_y + 6, hand_x + 10, hand_y + 6, 1.5, pal_.metal);
}

fn drawAxe(c: Ctx, hand_x: f32, hand_y: f32, pal_: Palette) void {
    line(c, hand_x, hand_y, hand_x + 2, hand_y - 30, 3.2, core.rgba(82, 58, 37, 255));
    quad(c, hand_x + 1, hand_y - 28, hand_x + 13, hand_y - 31, hand_x + 12, hand_y - 20, hand_x + 1, hand_y - 22, pal_.metal);
    line(c, hand_x + 1, hand_y - 28, hand_x + 13, hand_y - 31, 1.2, core.rgba(210, 212, 210, 255));
}

fn drawClub(c: Ctx, hand_x: f32, hand_y: f32, pal_: Palette) void {
    line(c, hand_x, hand_y, hand_x + 7, hand_y - 25, 5.5, core.rgba(70, 50, 35, 255));
    circle(c, hand_x + 7, hand_y - 25, 4.8, core.rgba(90, 67, 46, 255));
    _ = pal_;
}

fn drawWeapon(c: Ctx, st: Style, pal_: Palette, attack: f32) void {
    const hand_x: f32 = 11.5;
    const hand_y: f32 = -31.0;
    switch (st.weapon) {
        .sword => drawSword(c, hand_x, hand_y, attack, pal_),
        .staff => drawStaff(c, hand_x, hand_y, pal_),
        .bow => drawBow(c, hand_x, hand_y, pal_),
        .crossbow => drawCrossbow(c, hand_x, hand_y, pal_),
        .axe => drawAxe(c, hand_x, hand_y, pal_),
        .club => drawClub(c, hand_x, hand_y, pal_),
        .dagger => drawSword(c, hand_x, hand_y, attack, pal_),
        .none => {},
    }
}

fn drawHumanoid(base: Vec2, scale: f32, facing: Vec2, anim_t: f32, moving: bool, attack: f32, hurt: f32, alpha: u8, pal_: Palette, st: Style) void {
    const screen_dx = facing.x - facing.y;
    const flip: f32 = if (screen_dx < 0) -1 else 1;
    const bob = if (st.floating) @sin(anim_t * 2.4) * 3.0 else if (moving) @abs(@sin(anim_t * 10.0)) * 1.8 else @sin(anim_t * 2.2) * 0.8;
    const lift = if (st.floating) 8.0 + bob else bob;
    const c = Ctx{ .base = base, .scale = scale, .flip = flip, .alpha = alpha, .flash = hurt, .lift = lift };
    const outline = core.rgba(20, 17, 20, 255);

    shadow(base, scale, alpha, if (st.floating) 0.7 else 1.0);

    if (st.aura) {
        const pulse = 0.65 + @sin(anim_t * 3.2) * 0.15;
        rl.DrawEllipse(@intFromFloat(base.x), @intFromFloat(base.y - 2), 26 * scale * pulse, 9 * scale * pulse, core.alpha(pal_.accent, @intFromFloat(32.0 * @as(f32, @floatFromInt(alpha)) / 255.0)));
    }

    // Cloak or robe back layer.
    if (st.cloak) {
        const sway = @sin(anim_t * 3.1) * 2.0;
        quad(c, -8, -45, 8, -45, 13 + sway, -8, -12 + sway, -8, pal_.cloak);
        line(c, -8, -44, -12 + sway, -8, 1.2, core.shadeColor(pal_.cloak, 0.7));
    }

    const stride = @sin(anim_t * 10.0) * (if (moving) @as(f32, 4.0) else 0.35);
    const swing = @sin(anim_t * 10.0) * (if (moving) @as(f32, 3.0) else 0.2);

    if (st.robe or st.dress) {
        const width: f32 = if (st.dress) 14.0 else 11.0;
        quad(c, -7, -27, 7, -27, width, 1.0, -width, 1.0, pal_.primary);
        line(c, -7, -27, -width, 1, 1.1, core.shadeColor(pal_.primary, 0.72));
        line(c, 7, -27, width, 1, 1.1, core.shadeColor(pal_.primary, 0.72));
        line(c, -3, -20, -5, 0, 0.8, core.alpha(core.shadeColor(pal_.primary, 0.6), 120));
        line(c, 3, -20, 5, 0, 0.8, core.alpha(core.shadeColor(pal_.primary, 0.6), 120));
        if (st.tattered) {
            line(c, -width, 1, -width + 2, 4, 1.4, pal_.primary);
            line(c, 0, 1, 1, 5, 1.4, pal_.primary);
            line(c, width, 1, width - 2, 4, 1.4, pal_.primary);
        }
    } else {
        // Legs.
        const lx1 = -4.5;
        const rx1 = 4.5;
        line(c, lx1, -25, lx1 + stride, -2, 6.2, outline);
        line(c, lx1, -25, lx1 + stride, -2, 3.8, pal_.secondary);
        line(c, rx1, -25, rx1 - stride, -2, 6.2, outline);
        line(c, rx1, -25, rx1 - stride, -2, 3.8, core.shadeColor(pal_.secondary, 1.1));
        circle(c, lx1 + stride, -1.5, 3.0, outline);
        circle(c, rx1 - stride, -1.5, 3.0, core.shadeColor(pal_.secondary, 0.7));
    }

    // Torso.
    const bulk = st.bulk;
    quad(c, -9.5 * bulk, -46, 9.5 * bulk, -46, 7.5 * bulk, -25, -7.5 * bulk, -25, outline);
    quad(c, -8.2 * bulk, -44.5, 8.2 * bulk, -44.5, 6.2 * bulk, -26, -6.2 * bulk, -26, pal_.primary);
    line(c, -7.5 * bulk, -31, 7.5 * bulk, -31, 2.0, pal_.secondary);
    line(c, -6.0 * bulk, -29.5, 6.0 * bulk, -29.5, 1.0, pal_.accent);
    if (st.robe or st.dress) {
        line(c, 0, -44, 0, -27, 1.0, core.alpha(core.shadeColor(pal_.primary, 0.65), 140));
    }

    // Arms.
    const shoulder_y = -42.0;
    const left_hand_y = -30.0 + swing * 0.4;
    const right_hand_y = -30.0 - swing * 0.4;
    line(c, -7.5 * bulk, shoulder_y, -11.5, left_hand_y, 5.0, outline);
    line(c, -7.5 * bulk, shoulder_y, -11.5, left_hand_y, 3.0, pal_.skin);
    line(c, 7.5 * bulk, shoulder_y, 11.5, right_hand_y, 5.0, outline);
    line(c, 7.5 * bulk, shoulder_y, 11.5, right_hand_y, 3.0, pal_.skin);
    circle(c, -11.5, left_hand_y, 1.8, pal_.skin);
    circle(c, 11.5, right_hand_y, 1.8, pal_.skin);

    // Head.
    const head_y = -55.0;
    const head_r = 8.4;
    if (st.hood) {
        quad(c, -10, -62, 10, -62, 8, -48, -8, -48, core.shadeColor(pal_.primary, 0.8));
        circle(c, 0, head_y - 2, head_r + 2.4, core.shadeColor(pal_.primary, 0.75));
    } else if (st.helmet) {
        circle(c, 0, head_y - 1, head_r + 2.0, pal_.metal);
        quad(c, -9, -57, 9, -57, 8, -62, -8, -62, core.shadeColor(pal_.metal, 0.85));
    } else {
        circle(c, 0, head_y - 1.0, head_r + 1.8, outline);
        circle(c, 0, head_y, head_r, pal_.skin);
        // Hair cap.
        circle(c, 0, head_y - 3.0, head_r + 0.5, pal_.hair);
        circle(c, 0, head_y - 1.0, head_r - 0.8, pal_.skin);
        if (st.dress or st.headscarf) {
            circle(c, 0, head_y - 2.0, head_r + 0.2, pal_.hair);
        }
    }

    if (st.headscarf) {
        circle(c, 0, head_y - 4.0, head_r + 1.5, pal_.accent);
        line(c, -8, head_y - 5, -11, head_y + 3, 2.0, pal_.accent);
    }
    if (st.crown) {
        const cy = head_y - head_r - 1.5;
        line(c, -6, cy, -6, cy - 5, 1.6, pal_.metal);
        line(c, 0, cy, 0, cy - 7, 1.6, pal_.metal);
        line(c, 6, cy, 6, cy - 5, 1.6, pal_.metal);
        line(c, -7, cy, 7, cy, 2.0, pal_.metal);
        circle(c, 0, cy - 7, 1.2, pal_.accent);
    }
    if (st.circlet) {
        line(c, -7.5, head_y - 4, 7.5, head_y - 4, 1.2, pal_.metal);
        circle(c, 0, head_y - 5, 1.2, pal_.accent);
    }
    if (st.hat) {
        line(c, -10, head_y - 6, 10, head_y - 6, 2.0, pal_.secondary);
        quad(c, -6, head_y - 7, 6, head_y - 7, 3, head_y - 16, -3, head_y - 16, pal_.accent);
    }
    if (st.beard) {
        quad(c, -6, head_y + 2, 6, head_y + 2, 2.5, head_y + 12, -2.5, head_y + 12, pal_.hair);
    }

    // Face.
    const eye_y = head_y - 0.5;
    const eye_col = if (st.glow_eyes) pal_.eye else core.rgba(30, 22, 20, 255);
    if (st.glow_eyes) {
        circle(c, -3.0, eye_y, 1.8, ca(pal_.eye, 60));
        circle(c, 3.0, eye_y, 1.8, ca(pal_.eye, 60));
    }
    circle(c, -3.0, eye_y, 1.0, eye_col);
    circle(c, 3.0, eye_y, 1.0, eye_col);
    line(c, -2.0, head_y + 4.0, 2.0, head_y + 4.0, 0.9, core.shadeColor(pal_.skin, 0.55));

    if (st.weapon != .none) drawWeapon(c, st, pal_, attack);

    if (st.floating) {
        line(c, -8, -8, -11, 4, 1.4, core.alpha(pal_.primary, 150));
        line(c, 8, -8, 11, 4, 1.4, core.alpha(pal_.primary, 150));
    }
}

fn drawHound(base: Vec2, scale: f32, facing: Vec2, anim_t: f32, moving: bool, attack: f32, hurt: f32, alpha: u8, pal_: Palette) void {
    const flip: f32 = if (facing.x - facing.y < 0) -1 else 1;
    const c = Ctx{ .base = base, .scale = scale, .flip = flip, .alpha = alpha, .flash = hurt, .lift = if (moving) @abs(@sin(anim_t * 12.0)) * 2.0 else 0 };
    const outline = core.rgba(20, 16, 16, 255);
    shadow(base, scale, alpha, 1.25);
    const stride = @sin(anim_t * 12.0) * (if (moving) @as(f32, 5.0) else 0.4);
    // Legs.
    line(c, -8, -12, -8 + stride, -1, 3.6, outline);
    line(c, -8, -12, -8 + stride, -1, 2.0, pal_.secondary);
    line(c, 8, -12, 8 - stride, -1, 3.6, outline);
    line(c, 8, -12, 8 - stride, -1, 2.0, pal_.secondary);
    // Body.
    rl.DrawEllipse(@intFromFloat(pt(c, 0, -15).x), @intFromFloat(pt(c, 0, -15).y), 16 * scale, 7.5 * scale, cc(c, pal_.primary));
    rl.DrawEllipseLines(@intFromFloat(pt(c, 0, -15).x), @intFromFloat(pt(c, 0, -15).y), 16 * scale, 7.5 * scale, cc(c, outline));
    // Tail.
    line(c, 15, -16, 23 + @sin(anim_t * 6) * 3, -23, 2.0, pal_.secondary);
    // Head.
    circle(c, 14, -21, 7.4, outline);
    circle(c, 14, -21, 6.2, pal_.primary);
    quad(c, 14, -22, 25, -20, 25, -16, 14, -16, core.shadeColor(pal_.primary, 0.9));
    // Ears.
    quad(c, 9, -27, 12, -33, 14, -26, 11, -25, pal_.secondary);
    quad(c, 15, -27, 18, -32, 19, -25, 16, -24, pal_.secondary);
    circle(c, 18, -22, 1.4, pal_.eye);
    circle(c, 24, -18, 1.2, core.rgba(24, 18, 16, 255));
    if (attack > 0.4) {
        quad(c, 22, -18, 27, -17, 26, -13, 21, -14, core.rgba(40, 25, 24, 255));
    }
}

fn drawWraith(base: Vec2, scale: f32, facing: Vec2, anim_t: f32, attack: f32, hurt: f32, alpha: u8, pal_: Palette) void {
    const flip: f32 = if (facing.x - facing.y < 0) -1 else 1;
    const bob = @sin(anim_t * 2.6) * 3.0;
    const c = Ctx{ .base = base, .scale = scale, .flip = flip, .alpha = alpha, .flash = hurt, .lift = 10.0 + bob };
    const outline = core.rgba(16, 22, 24, 255);
    shadow(base, scale, @intFromFloat(@as(f32, @floatFromInt(alpha)) * 0.5), 0.8);
    rl.DrawEllipse(@intFromFloat(base.x), @intFromFloat(base.y - 3), 22 * scale, 8 * scale, core.alpha(pal_.accent, 30));
    quad(c, -9, -44, 9, -44, 15, -2, -15, -2, outline);
    quad(c, -7, -42, 7, -42, 12, -4, -12, -4, pal_.primary);
    line(c, -10, -12, -14, 5, 2.0, core.alpha(pal_.primary, 160));
    line(c, 8, -10, 13, 5, 2.0, core.alpha(pal_.primary, 160));
    line(c, 0, -20, 0, 0, 1.0, core.alpha(core.shadeColor(pal_.primary, 0.6), 120));
    circle(c, 0, -49, 9.5, core.shadeColor(pal_.primary, 0.6));
    quad(c, -10, -55, 10, -55, 7, -42, -7, -42, core.shadeColor(pal_.primary, 0.45));
    circle(c, -3, -48, 1.6, pal_.eye);
    circle(c, 3, -48, 1.6, pal_.eye);
    if (attack > 0.35) {
        line(c, -8, -31, -22, -24, 2.0, pal_.eye);
        line(c, 8, -31, 22, -24, 2.0, pal_.eye);
    }
}

fn drawDead(base: Vec2, scale: f32, death_t: f32, alpha: u8, pal_: Palette, st: Style) void {
    const a: u8 = @intFromFloat(@max(0.0, 1.0 - death_t) * @as(f32, @floatFromInt(alpha)));
    if (a == 0) return;
    shadow(base, scale, a, 1.2);
    rl.DrawEllipse(@intFromFloat(base.x), @intFromFloat(base.y - 3 * scale), 20 * scale, 6 * scale, core.alpha(pal_.primary, a));
    rl.DrawCircleV(.{ .x = base.x - 15 * scale, .y = base.y - 5 * scale }, 5.5 * scale, core.alpha(pal_.skin, a));
    rl.DrawCircleV(.{ .x = base.x + 16 * scale, .y = base.y - 3 * scale }, 3.5 * scale, core.alpha(pal_.secondary, a));
    if (st.weapon == .sword or st.weapon == .dagger) {
        rl.DrawLineEx(.{ .x = base.x + 12 * scale, .y = base.y - 1 }, .{ .x = base.x + 34 * scale, .y = base.y + 1 }, 2.0 * scale, core.alpha(pal_.metal, a));
    }
}

pub fn drawCharacter(char: core.CharId, base: Vec2, scale: f32, facing: Vec2, anim_t: f32, moving: bool, attack: f32, hurt: f32, dead: bool, death_t: f32, alpha: u8) void {
    const pal_ = paletteFor(char);
    const st = styleFor(char);
    if (dead) {
        drawDead(base, scale, death_t, alpha, pal_, st);
        return;
    }
    if (char == .hound) {
        drawHound(base, scale, facing, anim_t, moving, attack, hurt, alpha, pal_);
    } else if (char == .wraith) {
        drawWraith(base, scale, facing, anim_t, attack, hurt, alpha, pal_);
    } else {
        drawHumanoid(base, scale, facing, anim_t, moving, attack, hurt, alpha, pal_, st);
    }
}

pub fn drawPortrait(char: core.CharId, r: core.Rect, t: f32, alpha: u8) void {
    const pal_ = paletteFor(char);
    const st = styleFor(char);
    rl.BeginScissorMode(@intFromFloat(r.x), @intFromFloat(r.y), @intFromFloat(r.w), @intFromFloat(r.h));
    defer rl.EndScissorMode();

    draw.gradientV(r.x, r.y, r.w, r.h, core.rgba(20, 22, 28, 255), core.rgba(12, 13, 18, 255), 12);
    const cx = r.x + r.w * 0.5;
    rl.DrawCircleV(.{ .x = cx, .y = r.y + r.h * 0.45 }, r.w * 0.42, core.alpha(pal_.accent, 20));
    rl.DrawCircleV(.{ .x = cx, .y = r.y + r.h * 0.45 }, r.w * 0.28, core.alpha(pal_.accent, 18));

    const bob = @sin(t * 1.7) * 2.0;
    const base_y = r.y + r.h + 12 + bob;
    const s = r.w / 150.0;

    // Shoulders.
    rl.DrawTriangle(.{ .x = cx - 62 * s, .y = base_y }, .{ .x = cx - 20 * s, .y = base_y - 54 * s }, .{ .x = cx + 20 * s, .y = base_y - 54 * s }, core.alpha(pal_.primary, alpha));
    rl.DrawTriangle(.{ .x = cx - 62 * s, .y = base_y }, .{ .x = cx + 20 * s, .y = base_y - 54 * s }, .{ .x = cx + 62 * s, .y = base_y }, core.alpha(pal_.primary, alpha));
    rl.DrawTriangle(.{ .x = cx - 18 * s, .y = base_y - 54 * s }, .{ .x = cx + 18 * s, .y = base_y - 54 * s }, .{ .x = cx, .y = base_y - 34 * s }, core.alpha(pal_.secondary, alpha));

    // Neck.
    rl.DrawRectangleRec(.{ .x = cx - 10 * s, .y = base_y - 66 * s, .width = 20 * s, .height = 24 * s }, core.alpha(pal_.skin, alpha));

    const head_y = base_y - 94 * s;
    const head_r = 28 * s;
    if (st.hood) {
        rl.DrawCircleV(.{ .x = cx, .y = head_y - 2 * s }, head_r + 9 * s, core.alpha(core.shadeColor(pal_.primary, 0.72), alpha));
        rl.DrawTriangle(.{ .x = cx - 35 * s, .y = base_y - 42 * s }, .{ .x = cx, .y = head_y - 44 * s }, .{ .x = cx + 35 * s, .y = base_y - 42 * s }, core.alpha(core.shadeColor(pal_.primary, 0.5), alpha));
    } else if (st.helmet) {
        rl.DrawCircleV(.{ .x = cx, .y = head_y - 3 * s }, head_r + 5 * s, core.alpha(pal_.metal, alpha));
        rl.DrawRectangleRec(.{ .x = cx - 4 * s, .y = head_y, .width = 8 * s, .height = 24 * s }, core.alpha(core.shadeColor(pal_.metal, 0.8), alpha));
    } else {
        rl.DrawCircleV(.{ .x = cx, .y = head_y - 2 * s }, head_r + 4 * s, core.alpha(core.rgba(15, 13, 16, 255), alpha));
        rl.DrawCircleV(.{ .x = cx, .y = head_y }, head_r, core.alpha(pal_.skin, alpha));
        rl.DrawCircleV(.{ .x = cx, .y = head_y - 6 * s }, head_r + 1 * s, core.alpha(pal_.hair, alpha));
        rl.DrawCircleV(.{ .x = cx, .y = head_y - 1 * s }, head_r - 1 * s, core.alpha(pal_.skin, alpha));
        if (char == .amara) {
            rl.DrawRectangleRec(.{ .x = cx - 31 * s, .y = head_y - 2 * s, .width = 10 * s, .height = 42 * s }, core.alpha(pal_.hair, alpha));
            rl.DrawRectangleRec(.{ .x = cx + 21 * s, .y = head_y - 2 * s, .width = 10 * s, .height = 42 * s }, core.alpha(pal_.hair, alpha));
            rl.DrawCircleV(.{ .x = cx - 26 * s, .y = head_y + 34 * s }, 3.2 * s, core.alpha(pal_.accent, alpha));
            rl.DrawCircleV(.{ .x = cx + 26 * s, .y = head_y + 34 * s }, 3.2 * s, core.alpha(pal_.accent, alpha));
        }
        if (char == .anselm or char == .aldric or char == .grim) {
            rl.DrawTriangle(.{ .x = cx - 18 * s, .y = head_y + 16 * s }, .{ .x = cx + 18 * s, .y = head_y + 16 * s }, .{ .x = cx, .y = head_y + 54 * s }, core.alpha(pal_.hair, alpha));
        }
        if (char == .mara or char == .lys) {
            rl.DrawCircleV(.{ .x = cx, .y = head_y - 9 * s }, head_r + 3 * s, core.alpha(pal_.accent, alpha));
            rl.DrawRectangleRec(.{ .x = cx - head_r - 4 * s, .y = head_y - 9 * s, .width = head_r * 2 + 8 * s, .height = 12 * s }, core.alpha(pal_.accent, alpha));
        }
    }

    if (st.crown) {
        const crown_y = head_y - head_r - 8 * s;
        rl.DrawRectangleRec(.{ .x = cx - 22 * s, .y = crown_y, .width = 44 * s, .height = 7 * s }, core.alpha(pal_.metal, alpha));
        rl.DrawTriangle(.{ .x = cx - 22 * s, .y = crown_y }, .{ .x = cx - 15 * s, .y = crown_y - 18 * s }, .{ .x = cx - 8 * s, .y = crown_y }, core.alpha(pal_.metal, alpha));
        rl.DrawTriangle(.{ .x = cx - 8 * s, .y = crown_y }, .{ .x = cx, .y = crown_y - 24 * s }, .{ .x = cx + 8 * s, .y = crown_y }, core.alpha(pal_.metal, alpha));
        rl.DrawTriangle(.{ .x = cx + 8 * s, .y = crown_y }, .{ .x = cx + 15 * s, .y = crown_y - 18 * s }, .{ .x = cx + 22 * s, .y = crown_y }, core.alpha(pal_.metal, alpha));
        rl.DrawCircleV(.{ .x = cx, .y = crown_y - 24 * s }, 3.0 * s, core.alpha(pal_.accent, alpha));
    }
    if (st.circlet) {
        rl.DrawRectangleRec(.{ .x = cx - 23 * s, .y = head_y - 16 * s, .width = 46 * s, .height = 3 * s }, core.alpha(pal_.metal, alpha));
        rl.DrawCircleV(.{ .x = cx, .y = head_y - 18 * s }, 3.4 * s, core.alpha(pal_.accent, alpha));
    }
    if (st.hat) {
        rl.DrawRectangleRec(.{ .x = cx - 38 * s, .y = head_y - 28 * s, .width = 76 * s, .height = 7 * s }, core.alpha(pal_.secondary, alpha));
        rl.DrawTriangle(.{ .x = cx - 22 * s, .y = head_y - 28 * s }, .{ .x = cx + 22 * s, .y = head_y - 28 * s }, .{ .x = cx + 3 * s, .y = head_y - 58 * s }, core.alpha(pal_.accent, alpha));
    }
    if (st.beard) {
        rl.DrawTriangle(.{ .x = cx - 18 * s, .y = head_y + 10 * s }, .{ .x = cx + 18 * s, .y = head_y + 10 * s }, .{ .x = cx, .y = head_y + 56 * s }, core.alpha(pal_.hair, alpha));
    }

    // Face.
    const blink = @mod(t + @as(f32, @floatFromInt(@intFromEnum(char))) * 0.7, @as(f32, 4.4)) < 0.12;
    const eye_y = head_y - 2 * s;
    if (blink) {
        rl.DrawLineEx(.{ .x = cx - 13 * s, .y = eye_y }, .{ .x = cx - 5 * s, .y = eye_y }, 1.6 * s, core.alpha(core.rgba(35, 25, 22, 255), alpha));
        rl.DrawLineEx(.{ .x = cx + 5 * s, .y = eye_y }, .{ .x = cx + 13 * s, .y = eye_y }, 1.6 * s, core.alpha(core.rgba(35, 25, 22, 255), alpha));
    } else {
        const eye_col = if (st.glow_eyes) core.alpha(pal_.eye, alpha) else core.alpha(core.rgba(28, 21, 19, 255), alpha);
        rl.DrawCircleV(.{ .x = cx - 9 * s, .y = eye_y }, 2.4 * s, eye_col);
        rl.DrawCircleV(.{ .x = cx + 9 * s, .y = eye_y }, 2.4 * s, eye_col);
    }
    rl.DrawLineEx(.{ .x = cx - 3 * s, .y = head_y + 9 * s }, .{ .x = cx + 3 * s, .y = head_y + 9 * s }, 1.3 * s, core.alpha(core.shadeColor(pal_.skin, 0.55), alpha));
    rl.DrawLineEx(.{ .x = cx - 7 * s, .y = head_y + 20 * s }, .{ .x = cx + 7 * s, .y = head_y + 20 * s }, 1.4 * s, core.alpha(core.shadeColor(pal_.skin, 0.45), alpha));
    if (char == .vane) {
        rl.DrawLineEx(.{ .x = cx + 4 * s, .y = head_y - 13 * s }, .{ .x = cx + 16 * s, .y = head_y + 8 * s }, 1.3 * s, core.alpha(core.rgba(124, 73, 66, 255), alpha));
    }

    // Collar and clasp.
    rl.DrawLineEx(.{ .x = cx - 26 * s, .y = base_y - 47 * s }, .{ .x = cx + 26 * s, .y = base_y - 47 * s }, 2.0 * s, core.alpha(pal_.accent, alpha));
    rl.DrawCircleV(.{ .x = cx, .y = base_y - 45 * s }, 3.0 * s, core.alpha(pal_.metal, alpha));
}
