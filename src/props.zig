const std = @import("std");
const core = @import("core.zig");
const iso = @import("iso.zig");
const draw = @import("draw.zig");
const rl = @import("rl.zig").c;

const Vec2 = core.Vec2;
const Color = core.Color;

fn tinted(base: Color, tint: Color) Color {
    if (tint.r == 255 and tint.g == 255 and tint.b == 255) return base;
    return core.mixColor(base, tint, 0.28);
}

fn shadow(p: core.Prop) void {
    const s = iso.worldToIso(p.pos, 0);
    const rx = @max(p.half.x * core.TILE_W * 0.62, 5);
    const ry = @max(p.half.y * core.TILE_H * 0.62, 3);
    rl.DrawEllipse(@intFromFloat(s.x), @intFromFloat(s.y + 2), rx, ry, core.rgba(0, 0, 0, 62));
}

fn flame(art: *const draw.Art, base: Vec2, scale: f32, time: f32, warm: bool) void {
    const flick = @sin(time * 12.0) * 0.12 + @sin(time * 19.3) * 0.06;
    const h = (18.0 + flick * 30.0) * scale;
    const w = (7.0 + @sin(time * 8.0) * 0.8) * scale;
    const c1 = if (warm) core.rgba(255, 177, 66, 220) else core.rgba(120, 190, 255, 220);
    const c2 = if (warm) core.rgba(255, 224, 140, 230) else core.rgba(220, 240, 255, 230);
    const c3 = if (warm) core.rgba(190, 64, 40, 180) else core.rgba(80, 130, 220, 180);
    draw.glowAdditive(art, .{ .x = base.x, .y = base.y - h * 0.4 }, 30 * scale, core.alpha(if (warm) core.rgba(255, 150, 50, 255) else core.rgba(100, 170, 255, 255), 95));
    rl.DrawTriangle(.{ .x = base.x - w, .y = base.y }, .{ .x = base.x + w, .y = base.y }, .{ .x = base.x + @sin(time * 7.0) * 2, .y = base.y - h }, c3);
    rl.DrawTriangle(.{ .x = base.x - w * 0.62, .y = base.y }, .{ .x = base.x + w * 0.62, .y = base.y }, .{ .x = base.x + @sin(time * 9.0) * 1.5, .y = base.y - h * 0.72 }, c1);
    rl.DrawTriangle(.{ .x = base.x - w * 0.28, .y = base.y }, .{ .x = base.x + w * 0.28, .y = base.y }, .{ .x = base.x + @sin(time * 11.0) * 1.0, .y = base.y - h * 0.45 }, c2);
}

const Box = struct {
    a: Vec2,
    b: Vec2,
    c: Vec2,
    d: Vec2,
    at: Vec2,
    bt: Vec2,
    ct: Vec2,
    dt: Vec2,
};

fn boxPoints(p: core.Prop, z0: f32, z1: f32) Box {
    const x0 = p.pos.x - p.half.x;
    const x1 = p.pos.x + p.half.x;
    const y0 = p.pos.y - p.half.y;
    const y1 = p.pos.y + p.half.y;
    return .{
        .a = iso.worldToIso(.{ .x = x0, .y = y0 }, z0),
        .b = iso.worldToIso(.{ .x = x1, .y = y0 }, z0),
        .c = iso.worldToIso(.{ .x = x1, .y = y1 }, z0),
        .d = iso.worldToIso(.{ .x = x0, .y = y1 }, z0),
        .at = iso.worldToIso(.{ .x = x0, .y = y0 }, z1),
        .bt = iso.worldToIso(.{ .x = x1, .y = y0 }, z1),
        .ct = iso.worldToIso(.{ .x = x1, .y = y1 }, z1),
        .dt = iso.worldToIso(.{ .x = x0, .y = y1 }, z1),
    };
}

fn drawBox(p: core.Prop, wall: Color, top: Color, outline: Color) void {
    const b = boxPoints(p, 0, p.height);
    // East side (b-c).
    iso.drawQuad(b.b, b.c, b.ct, b.bt, core.shadeColor(wall, 0.68));
    // South side (c-d).
    iso.drawQuad(b.c, b.d, b.dt, b.ct, core.shadeColor(wall, 0.82));
    // Top.
    iso.drawQuad(b.at, b.bt, b.ct, b.dt, top);
    iso.drawQuadLines(b.b, b.c, b.ct, b.bt, outline);
    iso.drawQuadLines(b.c, b.d, b.dt, b.ct, outline);
    iso.drawQuadLines(b.at, b.bt, b.ct, b.dt, outline);
}

fn drawBoxWithWindows(art: ?*const draw.Art, p: core.Prop, wall: Color, top: Color, outline: Color, time: f32) void {
    drawBox(p, wall, top, outline);
    if (p.glow <= 0) return;
    const b = boxPoints(p, p.height * 0.35, p.height * 0.72);
    const wc = core.rgba(255, 205, 112, 235);
    const frame = core.rgba(38, 30, 25, 220);
    // South face windows.
    var i: usize = 0;
    const n: usize = if (p.half.x > 3) 3 else 2;
    while (i < n) : (i += 1) {
        const t0 = 0.16 + 0.66 * @as(f32, @floatFromInt(i)) / @as(f32, @floatFromInt(n));
        const t1 = t0 + 0.11;
        const a = b.c.add(b.d.sub(b.c).mul(t0));
        const bb = b.c.add(b.d.sub(b.c).mul(t1));
        const at = b.ct.add(b.dt.sub(b.ct).mul(t0));
        const bt = b.ct.add(b.dt.sub(b.ct).mul(t1));
        iso.drawQuad(a, bb, bt, at, frame);
        const inset = 0.018;
        const ia = a.add(at.sub(a).mul(inset));
        const ib = bb.add(bt.sub(bb).mul(inset));
        const iat = at.add(a.sub(at).mul(inset));
        const ibt = bt.add(bb.sub(bt).mul(inset));
        iso.drawQuad(ia, ib, ibt, iat, wc);
    }
    if (art) |a| draw.glowAdditive(a, iso.worldToIso(p.pos, p.height * 0.55), 48, core.rgba(255, 170, 70, 38));
    _ = time;
}

fn roofPyramid(p: core.Prop, z: f32, height: f32, color: Color, outline: Color) void {
    const b = boxPoints(p, z, z);
    const apex = iso.worldToIso(p.pos, z + height);
    const c1 = core.shadeColor(color, 0.72);
    const c2 = core.shadeColor(color, 0.9);
    const c3 = core.shadeColor(color, 1.02);
    rl.DrawTriangle(iso.toRl(b.b), iso.toRl(b.c), iso.toRl(apex), c1);
    rl.DrawTriangle(iso.toRl(b.c), iso.toRl(b.d), iso.toRl(apex), c2);
    rl.DrawTriangle(iso.toRl(b.d), iso.toRl(b.a), iso.toRl(apex), c3);
    rl.DrawTriangle(iso.toRl(b.a), iso.toRl(b.b), iso.toRl(apex), c2);
    iso.drawQuadLines(b.a, b.b, b.c, b.d, outline);
    rl.DrawLineEx(iso.toRl(b.c), iso.toRl(apex), 1.0, outline);
    rl.DrawLineEx(iso.toRl(b.d), iso.toRl(apex), 1.0, outline);
}

fn tree(art: *const draw.Art, p: core.Prop, time: f32) void {
    const base = iso.worldToIso(p.pos, 0);
    const scale = @max(p.height / 3.0, 0.6);
    const sway = @sin(time * 0.8 + @as(f32, @floatFromInt(p.seed % 100)) * 0.2) * 2.0;
    shadow(p);
    // Trunk.
    rl.DrawRectangleRec(.{ .x = base.x - 4 * scale, .y = base.y - 28 * scale, .width = 8 * scale, .height = 28 * scale }, core.rgba(65, 47, 34, 255));
    rl.DrawRectangleRec(.{ .x = base.x - 2 * scale, .y = base.y - 27 * scale, .width = 3 * scale, .height = 26 * scale }, core.rgba(99, 73, 49, 255));
    const canopy = core.mixColor(core.rgba(48, 82, 52, 255), p.tint, 0.22);
    const dark = core.shadeColor(canopy, 0.66);
    const light = core.mixColor(canopy, core.rgba(136, 173, 92, 255), 0.28);
    const cx = base.x + sway;
    const cy = base.y - 48 * scale;
    rl.DrawCircleV(.{ .x = cx - 14 * scale, .y = cy + 9 * scale }, 17 * scale, dark);
    rl.DrawCircleV(.{ .x = cx + 13 * scale, .y = cy + 6 * scale }, 15 * scale, dark);
    rl.DrawCircleV(.{ .x = cx, .y = cy - 3 * scale }, 20 * scale, canopy);
    rl.DrawCircleV(.{ .x = cx - 9 * scale, .y = cy - 8 * scale }, 10 * scale, light);
    rl.DrawCircleV(.{ .x = cx + 9 * scale, .y = cy - 2 * scale }, 8 * scale, core.mixColor(light, core.rgba(60, 100, 60, 255), 0.35));
    if (p.seed % 3 == 0) {
        draw.glowAdditive(art, .{ .x = cx, .y = cy }, 26 * scale, core.rgba(120, 180, 100, 12));
    }
}

fn pine(p: core.Prop, time: f32) void {
    const base = iso.worldToIso(p.pos, 0);
    const scale = @max(p.height / 3.2, 0.6);
    const sway = @sin(time * 0.7 + @as(f32, @floatFromInt(p.seed % 100)) * 0.17) * 1.6;
    shadow(p);
    rl.DrawRectangleRec(.{ .x = base.x - 3 * scale, .y = base.y - 16 * scale, .width = 6 * scale, .height = 16 * scale }, core.rgba(62, 45, 33, 255));
    const col = core.mixColor(core.rgba(37, 67, 48, 255), p.tint, 0.22);
    const light = core.mixColor(col, core.rgba(88, 130, 82, 255), 0.3);
    var i: usize = 0;
    while (i < 3) : (i += 1) {
        const w = (22.0 - @as(f32, @floatFromInt(i)) * 5.0) * scale;
        const y = base.y - (22.0 + @as(f32, @floatFromInt(i)) * 17.0) * scale;
        const h = 34 * scale;
        rl.DrawTriangle(.{ .x = base.x - w + sway, .y = y }, .{ .x = base.x + w + sway, .y = y }, .{ .x = base.x + sway, .y = y - h }, if (i == 1) light else col);
    }
}

fn rock(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    const s = @max(p.half.x, 0.3) * 18;
    rl.DrawTriangle(.{ .x = base.x - s, .y = base.y }, .{ .x = base.x - s * 0.4, .y = base.y - s * 1.2 }, .{ .x = base.x + s * 0.7, .y = base.y - s * 0.6 }, core.rgba(99, 96, 91, 255));
    rl.DrawTriangle(.{ .x = base.x - s, .y = base.y }, .{ .x = base.x + s * 0.7, .y = base.y - s * 0.6 }, .{ .x = base.x + s, .y = base.y }, core.rgba(71, 70, 67, 255));
    rl.DrawTriangle(.{ .x = base.x - s * 0.4, .y = base.y - s * 1.2 }, .{ .x = base.x + s * 0.7, .y = base.y - s * 0.6 }, .{ .x = base.x + s * 0.2, .y = base.y - s * 0.15 }, core.rgba(122, 117, 109, 255));
}

fn barrel(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    const s = @max(p.half.x, 0.3) * 28;
    rl.DrawRectangleRec(.{ .x = base.x - s * 0.55, .y = base.y - s * 1.35, .width = s * 1.1, .height = s * 1.3 }, core.rgba(105, 73, 46, 255));
    rl.DrawEllipse(@intFromFloat(base.x), @intFromFloat(base.y - s * 1.35), s * 0.55, s * 0.22, core.rgba(129, 92, 58, 255));
    rl.DrawEllipseLines(@intFromFloat(base.x), @intFromFloat(base.y - s * 1.35), s * 0.55, s * 0.22, core.rgba(54, 38, 26, 255));
    rl.DrawLineEx(.{ .x = base.x - s * 0.55, .y = base.y - s * 0.35 }, .{ .x = base.x + s * 0.55, .y = base.y - s * 0.35 }, 2, core.rgba(63, 54, 44, 255));
    rl.DrawLineEx(.{ .x = base.x - s * 0.55, .y = base.y - s * 0.9 }, .{ .x = base.x + s * 0.55, .y = base.y - s * 0.9 }, 2, core.rgba(63, 54, 44, 255));
}

fn crate(p: core.Prop) void {
    drawBox(p, core.rgba(117, 84, 53, 255), core.rgba(143, 105, 67, 255), core.rgba(58, 42, 28, 255));
    const b = boxPoints(p, 0.08, 0.08);
    iso.drawQuadLines(b.a, b.b, b.c, b.d, core.rgba(70, 50, 33, 200));
}

fn well(art: *const draw.Art, p: core.Prop, time: f32) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    rl.DrawEllipse(@intFromFloat(base.x), @intFromFloat(base.y), 28, 12, core.rgba(88, 86, 78, 255));
    rl.DrawEllipse(@intFromFloat(base.x), @intFromFloat(base.y - 4), 24, 9, core.rgba(24, 35, 42, 255));
    rl.DrawEllipseLines(@intFromFloat(base.x), @intFromFloat(base.y), 28, 12, core.rgba(51, 50, 47, 255));
    rl.DrawRectangleRec(.{ .x = base.x - 25, .y = base.y - 55, .width = 5, .height = 55 }, core.rgba(76, 53, 36, 255));
    rl.DrawRectangleRec(.{ .x = base.x + 20, .y = base.y - 55, .width = 5, .height = 55 }, core.rgba(76, 53, 36, 255));
    rl.DrawTriangle(.{ .x = base.x - 36, .y = base.y - 54 }, .{ .x = base.x + 36, .y = base.y - 54 }, .{ .x = base.x, .y = base.y - 78 }, core.rgba(75, 55, 40, 255));
    rl.DrawLineEx(.{ .x = base.x, .y = base.y - 55 }, .{ .x = base.x, .y = base.y - 8 }, 1.5, core.rgba(178, 164, 132, 255));
    rl.DrawRectangleRec(.{ .x = base.x - 5, .y = base.y - 26, .width = 10, .height = 8 }, core.rgba(92, 66, 42, 255));
    _ = time;
    _ = art;
}

fn campfire(art: *const draw.Art, p: core.Prop, time: f32) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    rl.DrawEllipse(@intFromFloat(base.x), @intFromFloat(base.y), 22, 9, core.rgba(33, 30, 28, 255));
    var i: usize = 0;
    while (i < 6) : (i += 1) {
        const a = @as(f32, @floatFromInt(i)) / 6.0 * std.math.tau;
        rl.DrawCircleV(.{ .x = base.x + @cos(a) * 19, .y = base.y + @sin(a) * 8 }, 4.0, core.rgba(91, 86, 78, 255));
    }
    rl.DrawLineEx(.{ .x = base.x - 12, .y = base.y - 1 }, .{ .x = base.x + 11, .y = base.y - 5 }, 4, core.rgba(76, 49, 31, 255));
    rl.DrawLineEx(.{ .x = base.x - 10, .y = base.y - 6 }, .{ .x = base.x + 12, .y = base.y + 1 }, 4, core.rgba(95, 61, 37, 255));
    flame(art, .{ .x = base.x, .y = base.y - 3 }, 1.0, time, true);
}

fn tent(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    const w = @max(p.half.x, 0.7) * 36;
    const h = p.height * 22;
    rl.DrawTriangle(.{ .x = base.x - w, .y = base.y }, .{ .x = base.x + w, .y = base.y }, .{ .x = base.x, .y = base.y - h }, core.rgba(124, 102, 75, 255));
    rl.DrawTriangle(.{ .x = base.x - w, .y = base.y }, .{ .x = base.x, .y = base.y - h }, .{ .x = base.x - 1, .y = base.y - h * 0.3 }, core.rgba(89, 72, 54, 255));
    rl.DrawLineEx(.{ .x = base.x, .y = base.y - h }, .{ .x = base.x, .y = base.y }, 1.5, core.rgba(61, 48, 37, 255));
}

fn brazier(art: *const draw.Art, p: core.Prop, time: f32) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    rl.DrawRectangleRec(.{ .x = base.x - 3, .y = base.y - 24, .width = 6, .height = 24 }, core.rgba(66, 62, 58, 255));
    rl.DrawEllipse(@intFromFloat(base.x), @intFromFloat(base.y - 25), 13, 5, core.rgba(90, 84, 74, 255));
    rl.DrawEllipse(@intFromFloat(base.x), @intFromFloat(base.y - 27), 10, 4, core.rgba(29, 25, 22, 255));
    flame(art, .{ .x = base.x, .y = base.y - 29 }, 0.72, time, true);
}

fn statue(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    rl.DrawRectangleRec(.{ .x = base.x - 17, .y = base.y - 12, .width = 34, .height = 12 }, core.rgba(91, 89, 82, 255));
    rl.DrawRectangleRec(.{ .x = base.x - 13, .y = base.y - 62, .width = 26, .height = 50 }, core.rgba(107, 104, 96, 255));
    rl.DrawCircleV(.{ .x = base.x, .y = base.y - 67 }, 9, core.rgba(120, 116, 106, 255));
    rl.DrawLineEx(.{ .x = base.x - 13, .y = base.y - 48 }, .{ .x = base.x - 24, .y = base.y - 34 }, 4, core.rgba(107, 104, 96, 255));
    rl.DrawLineEx(.{ .x = base.x + 13, .y = base.y - 48 }, .{ .x = base.x + 22, .y = base.y - 62 }, 4, core.rgba(107, 104, 96, 255));
}

fn altar(p: core.Prop) void {
    drawBox(p, core.rgba(93, 88, 78, 255), core.rgba(126, 119, 102, 255), core.rgba(45, 42, 38, 255));
    const base = iso.worldToIso(p.pos, p.height + 0.03);
    iso.drawQuad(base.add(.{ .x = -p.half.x * 30, .y = -6 }), base.add(.{ .x = p.half.x * 30, .y = -6 }), base.add(.{ .x = p.half.x * 20, .y = 10 }), base.add(.{ .x = -p.half.x * 20, .y = 10 }), core.rgba(132, 37, 44, 220));
    rl.DrawCircleV(.{ .x = base.x, .y = base.y - 4 }, 4, core.rgba(222, 184, 92, 255));
}

fn pillar(p: core.Prop) void {
    drawBox(p, core.rgba(117, 112, 100, 255), core.rgba(150, 144, 126, 255), core.rgba(55, 52, 46, 255));
    const b = boxPoints(p, p.height - 0.08, p.height + 0.12);
    iso.drawQuad(b.at, b.bt, b.ct, b.dt, core.rgba(163, 156, 136, 255));
}

fn hedge(p: core.Prop) void {
    drawBox(p, core.rgba(38, 67, 43, 255), core.rgba(58, 91, 54, 255), core.rgba(23, 38, 27, 255));
    const base = iso.worldToIso(p.pos, p.height);
    var i: usize = 0;
    const n: usize = @intFromFloat(@max(p.half.x * 4, 2));
    while (i < n) : (i += 1) {
        const x = base.x - p.half.x * 28 + @as(f32, @floatFromInt(i)) * (p.half.x * 56 / @as(f32, @floatFromInt(n)));
        rl.DrawCircleV(.{ .x = x, .y = base.y }, 8, core.rgba(60, 96, 55, 255));
    }
}

fn fountain(art: *const draw.Art, p: core.Prop, time: f32) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    rl.DrawEllipse(@intFromFloat(base.x), @intFromFloat(base.y), 35, 15, core.rgba(102, 100, 92, 255));
    rl.DrawEllipse(@intFromFloat(base.x), @intFromFloat(base.y - 2), 30, 12, core.rgba(53, 93, 111, 255));
    rl.DrawEllipseLines(@intFromFloat(base.x), @intFromFloat(base.y), 35, 15, core.rgba(55, 54, 50, 255));
    rl.DrawRectangleRec(.{ .x = base.x - 5, .y = base.y - 36, .width = 10, .height = 36 }, core.rgba(116, 112, 102, 255));
    rl.DrawEllipse(@intFromFloat(base.x), @intFromFloat(base.y - 38), 10, 4, core.rgba(137, 132, 118, 255));
    const wob = @sin(time * 3.0) * 2;
    rl.DrawLineEx(.{ .x = base.x, .y = base.y - 38 }, .{ .x = base.x - 8 + wob, .y = base.y - 12 }, 1.5, core.rgba(157, 207, 222, 180));
    rl.DrawLineEx(.{ .x = base.x, .y = base.y - 38 }, .{ .x = base.x + 9 - wob, .y = base.y - 10 }, 1.5, core.rgba(157, 207, 222, 180));
    draw.glowAdditive(art, .{ .x = base.x, .y = base.y - 10 }, 30, core.rgba(80, 160, 190, 24));
}

fn stall(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    const w = p.half.x * 32;
    const h = 44.0;
    rl.DrawLineEx(.{ .x = base.x - w, .y = base.y }, .{ .x = base.x - w, .y = base.y - h }, 3, core.rgba(83, 59, 39, 255));
    rl.DrawLineEx(.{ .x = base.x + w, .y = base.y }, .{ .x = base.x + w, .y = base.y - h }, 3, core.rgba(83, 59, 39, 255));
    rl.DrawLineEx(.{ .x = base.x - w, .y = base.y - h }, .{ .x = base.x + w, .y = base.y - h }, 2, core.rgba(93, 68, 44, 255));
    var i: usize = 0;
    while (i < 4) : (i += 1) {
        const x0 = base.x - w + @as(f32, @floatFromInt(i)) * (w * 2 / 4);
        const x1 = x0 + w * 2 / 4;
        rl.DrawRectangleRec(.{ .x = x0, .y = base.y - h - 8, .width = x1 - x0, .height = 8 }, if (i % 2 == 0) core.rgba(156, 67, 59, 255) else core.rgba(214, 196, 158, 255));
    }
    rl.DrawRectangleRec(.{ .x = base.x - w, .y = base.y - 16, .width = w * 2, .height = 8 }, core.rgba(103, 75, 47, 255));
}

fn table(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    const w = p.half.x * 26;
    rl.DrawRectangleRec(.{ .x = base.x - w, .y = base.y - 30, .width = w * 2, .height = 8 }, core.rgba(102, 73, 45, 255));
    rl.DrawLineEx(.{ .x = base.x - w + 5, .y = base.y - 22 }, .{ .x = base.x - w + 5, .y = base.y }, 3, core.rgba(72, 52, 34, 255));
    rl.DrawLineEx(.{ .x = base.x + w - 5, .y = base.y - 22 }, .{ .x = base.x + w - 5, .y = base.y }, 3, core.rgba(72, 52, 34, 255));
    rl.DrawCircleV(.{ .x = base.x - 8, .y = base.y - 34 }, 4, core.rgba(198, 164, 99, 255));
    rl.DrawCircleV(.{ .x = base.x + 7, .y = base.y - 33 }, 3, core.rgba(145, 63, 53, 255));
}

fn bed(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    rl.DrawRectangleRec(.{ .x = base.x - 28, .y = base.y - 18, .width = 56, .height = 16 }, core.rgba(82, 59, 40, 255));
    rl.DrawRectangleRec(.{ .x = base.x - 25, .y = base.y - 24, .width = 50, .height = 12 }, core.rgba(165, 149, 120, 255));
    rl.DrawRectangleRec(.{ .x = base.x - 22, .y = base.y - 22, .width = 20, .height = 9 }, core.rgba(198, 192, 174, 255));
    rl.DrawRectangleRec(.{ .x = base.x - 28, .y = base.y - 34, .width = 6, .height = 28 }, core.rgba(72, 51, 35, 255));
}

fn woodpile(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    var i: usize = 0;
    while (i < 3) : (i += 1) {
        rl.DrawRectangleRec(.{ .x = base.x - 18, .y = base.y - 6 - @as(f32, @floatFromInt(i)) * 7, .width = 36, .height = 7 }, core.rgba(94, 65, 41, 255));
        rl.DrawCircleV(.{ .x = base.x + 18, .y = base.y - 2.5 - @as(f32, @floatFromInt(i)) * 7 }, 3.5, core.rgba(136, 102, 65, 255));
    }
}

fn cart(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    rl.DrawRectangleRec(.{ .x = base.x - 30, .y = base.y - 24, .width = 60, .height = 12 }, core.rgba(95, 67, 43, 255));
    rl.DrawCircleV(.{ .x = base.x - 18, .y = base.y - 2 }, 9, core.rgba(61, 45, 32, 255));
    rl.DrawCircleV(.{ .x = base.x + 18, .y = base.y - 2 }, 9, core.rgba(61, 45, 32, 255));
    rl.DrawLineEx(.{ .x = base.x + 28, .y = base.y - 20 }, .{ .x = base.x + 46, .y = base.y - 2 }, 2, core.rgba(76, 55, 37, 255));
}

fn gate(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    const w = p.half.x * 30;
    const h = p.height * 28;
    rl.DrawRectangleRec(.{ .x = base.x - w, .y = base.y - h, .width = 7, .height = h }, core.rgba(75, 70, 62, 255));
    rl.DrawRectangleRec(.{ .x = base.x + w - 7, .y = base.y - h, .width = 7, .height = h }, core.rgba(75, 70, 62, 255));
    rl.DrawRectangleRec(.{ .x = base.x - w, .y = base.y - h, .width = w * 2, .height = 7 }, core.rgba(88, 82, 72, 255));
}

fn stairs(p: core.Prop) void {
    var i: usize = 0;
    while (i < 3) : (i += 1) {
        const pp = core.Prop{ .kind = .wall, .pos = .{ .x = p.pos.x, .y = p.pos.y - @as(f32, @floatFromInt(i)) * 0.28 }, .half = .{ .x = p.half.x, .y = p.half.y }, .height = 0.18 + @as(f32, @floatFromInt(i)) * 0.18, .solid = false };
        drawBox(pp, core.rgba(102, 97, 87, 255), core.rgba(130, 123, 108, 255), core.rgba(52, 49, 44, 255));
    }
}

fn ruinWall(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    const w = p.half.x * 28;
    const h = p.height * 22;
    rl.DrawRectangleRec(.{ .x = base.x - w, .y = base.y - h, .width = w * 2, .height = h }, core.rgba(93, 89, 79, 255));
    rl.DrawTriangle(.{ .x = base.x - w, .y = base.y - h }, .{ .x = base.x - w * 0.3, .y = base.y - h - 10 }, .{ .x = base.x - w * 0.1, .y = base.y - h }, core.rgba(93, 89, 79, 255));
    rl.DrawLineEx(.{ .x = base.x - w * 0.1, .y = base.y - h }, .{ .x = base.x + w * 0.4, .y = base.y - h + 7 }, 1.5, core.rgba(52, 49, 44, 255));
    rl.DrawLineEx(.{ .x = base.x + w * 0.4, .y = base.y - h + 7 }, .{ .x = base.x + w, .y = base.y - h + 2 }, 1.5, core.rgba(52, 49, 44, 255));
}

fn gravestone(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    rl.DrawRectangleRec(.{ .x = base.x - 10, .y = base.y - 25, .width = 20, .height = 25 }, core.rgba(104, 101, 92, 255));
    rl.DrawCircleV(.{ .x = base.x, .y = base.y - 25 }, 10, core.rgba(104, 101, 92, 255));
    rl.DrawLineEx(.{ .x = base.x, .y = base.y - 18 }, .{ .x = base.x, .y = base.y - 8 }, 1.5, core.rgba(62, 60, 55, 255));
}

fn shrub(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    const s = @max(p.half.x, 0.3) * 24;
    rl.DrawCircleV(.{ .x = base.x - s * 0.4, .y = base.y - s * 0.4 }, s * 0.55, core.rgba(49, 76, 45, 255));
    rl.DrawCircleV(.{ .x = base.x + s * 0.4, .y = base.y - s * 0.3 }, s * 0.48, core.rgba(57, 86, 50, 255));
    rl.DrawCircleV(.{ .x = base.x, .y = base.y - s * 0.7 }, s * 0.5, core.rgba(69, 102, 58, 255));
}

fn banner(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    rl.DrawLineEx(.{ .x = base.x, .y = base.y }, .{ .x = base.x, .y = base.y - 60 }, 2, core.rgba(76, 58, 38, 255));
    const c = if (p.tint.r != 255) p.tint else core.rgba(112, 33, 42, 255);
    rl.DrawTriangle(.{ .x = base.x + 1, .y = base.y - 58 }, .{ .x = base.x + 22, .y = base.y - 55 }, .{ .x = base.x + 1, .y = base.y - 30 }, c);
    rl.DrawTriangle(.{ .x = base.x + 1, .y = base.y - 58 }, .{ .x = base.x + 22, .y = base.y - 55 }, .{ .x = base.x + 1, .y = base.y - 30 }, core.alpha(c, 200));
}

fn throne(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    rl.DrawRectangleRec(.{ .x = base.x - 24, .y = base.y - 16, .width = 48, .height = 16 }, core.rgba(83, 47, 55, 255));
    rl.DrawRectangleRec(.{ .x = base.x - 20, .y = base.y - 56, .width = 40, .height = 44 }, core.rgba(101, 56, 66, 255));
    rl.DrawRectangleRec(.{ .x = base.x - 15, .y = base.y - 50, .width = 30, .height = 34 }, core.rgba(137, 48, 60, 255));
    rl.DrawLineEx(.{ .x = base.x - 20, .y = base.y - 56 }, .{ .x = base.x + 20, .y = base.y - 56 }, 3, core.rgba(200, 164, 82, 255));
    rl.DrawCircleV(.{ .x = base.x, .y = base.y - 57 }, 4, core.rgba(200, 164, 82, 255));
}

fn bloodRune(art: *const draw.Art, p: core.Prop, time: f32) void {
    const base = iso.worldToIso(p.pos, 0);
    const pulse = 0.7 + @sin(time * 2.2 + @as(f32, @floatFromInt(p.seed % 100))) * 0.25;
    draw.glowAdditive(art, base, 70 * pulse, core.rgba(170, 25, 35, 52));
    rl.DrawEllipse(@intFromFloat(base.x), @intFromFloat(base.y), 48, 21, core.rgba(70, 13, 21, 150));
    rl.DrawEllipseLines(@intFromFloat(base.x), @intFromFloat(base.y), 48, 21, core.rgba(168, 35, 45, 180));
    var i: usize = 0;
    while (i < 8) : (i += 1) {
        const a = @as(f32, @floatFromInt(i)) / 8.0 * std.math.tau;
        const x = base.x + @cos(a) * 37;
        const y = base.y + @sin(a) * 16;
        rl.DrawLineEx(.{ .x = base.x, .y = base.y }, .{ .x = x, .y = y }, 1.0, core.rgba(150, 30, 40, 90));
    }
}

fn door(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    rl.DrawRectangleRec(.{ .x = base.x - 12, .y = base.y - 34, .width = 24, .height = 34 }, core.rgba(71, 46, 32, 255));
    rl.DrawRectangleRec(.{ .x = base.x - 9, .y = base.y - 31, .width = 18, .height = 31 }, core.rgba(98, 64, 41, 255));
    rl.DrawCircleV(.{ .x = base.x + 5, .y = base.y - 17 }, 1.8, core.rgba(204, 173, 93, 255));
}

fn chest(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    rl.DrawRectangleRec(.{ .x = base.x - 15, .y = base.y - 18, .width = 30, .height = 16 }, core.rgba(91, 60, 37, 255));
    rl.DrawRectangleRec(.{ .x = base.x - 15, .y = base.y - 23, .width = 30, .height = 7 }, core.rgba(119, 81, 48, 255));
    rl.DrawRectangleRec(.{ .x = base.x - 3, .y = base.y - 20, .width = 6, .height = 7 }, core.rgba(205, 170, 82, 255));
    rl.DrawLineEx(.{ .x = base.x - 15, .y = base.y - 17 }, .{ .x = base.x + 15, .y = base.y - 17 }, 1.5, core.rgba(62, 44, 29, 255));
}

fn torch(art: *const draw.Art, p: core.Prop, time: f32) void {
    const base = iso.worldToIso(p.pos, 0);
    rl.DrawLineEx(.{ .x = base.x, .y = base.y }, .{ .x = base.x, .y = base.y - 32 }, 3, core.rgba(71, 51, 35, 255));
    flame(art, .{ .x = base.x, .y = base.y - 33 }, 0.55, time, true);
}

fn flowerbed(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    rl.DrawEllipse(@intFromFloat(base.x), @intFromFloat(base.y), 26, 11, core.rgba(53, 39, 28, 255));
    var i: usize = 0;
    while (i < 7) : (i += 1) {
        const x = base.x - 18 + @as(f32, @floatFromInt(i)) * 6;
        const y = base.y - 4 + @sin(@as(f32, @floatFromInt(i)) * 2.0) * 3;
        rl.DrawCircleV(.{ .x = x, .y = y }, 2.2, if (i % 2 == 0) core.rgba(191, 115, 113, 255) else core.rgba(213, 186, 103, 255));
    }
}

fn bridge(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    const w = p.half.x * 30;
    const h = p.half.y * 14;
    var i: usize = 0;
    while (i < 8) : (i += 1) {
        const t = @as(f32, @floatFromInt(i)) / 8.0;
        const x = base.x - w + t * w * 2;
        rl.DrawLineEx(.{ .x = x, .y = base.y - h }, .{ .x = x, .y = base.y + h }, 4, core.rgba(98, 69, 45, 255));
    }
    rl.DrawLineEx(.{ .x = base.x - w, .y = base.y - h }, .{ .x = base.x + w, .y = base.y - h }, 2, core.rgba(63, 44, 30, 255));
    rl.DrawLineEx(.{ .x = base.x - w, .y = base.y + h }, .{ .x = base.x + w, .y = base.y + h }, 2, core.rgba(63, 44, 30, 255));
}

fn cathedral(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    drawBox(p, core.rgba(96, 92, 84, 255), core.rgba(126, 119, 104, 255), core.rgba(47, 44, 39, 255));
    roofPyramid(p, p.height, 1.7, core.rgba(66, 62, 74, 255), core.rgba(35, 32, 39, 255));
    // Rose window.
    rl.DrawCircleV(.{ .x = base.x, .y = base.y - 48 }, 11, core.rgba(44, 40, 50, 255));
    rl.DrawCircleV(.{ .x = base.x, .y = base.y - 48 }, 8, core.rgba(151, 98, 86, 180));
    rl.DrawCircleLines(@intFromFloat(base.x), @intFromFloat(base.y - 48), 11, core.rgba(190, 158, 90, 255));
}

fn house(p: core.Prop) void {
    const wall = core.mixColor(core.rgba(151, 132, 107, 255), p.tint, 0.25);
    drawBoxWithWindows(null, p, wall, core.rgba(121, 102, 80, 255), core.rgba(54, 46, 38, 255), 0);
    roofPyramid(p, p.height, 0.9, core.rgba(113, 63, 49, 255), core.rgba(55, 35, 29, 255));
}

fn manor(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    const wall = core.rgba(112, 108, 99, 255);
    drawBox(p, wall, core.rgba(139, 132, 115, 255), core.rgba(48, 45, 40, 255));
    // Battlement top.
    const b = boxPoints(p, p.height, p.height + 0.28);
    iso.drawQuad(b.at, b.bt, b.ct, b.dt, core.rgba(149, 141, 122, 255));
    var i: usize = 0;
    while (i < 5) : (i += 1) {
        const x = p.pos.x - p.half.x + @as(f32, @floatFromInt(i)) * (p.half.x * 2 / 4.0);
        const cp = core.Prop{ .kind = .wall, .pos = .{ .x = x, .y = p.pos.y + p.half.y - 0.15 }, .half = .{ .x = 0.16, .y = 0.16 }, .height = p.height + 0.5 };
        drawBox(cp, core.rgba(118, 112, 100, 255), core.rgba(150, 143, 124, 255), core.rgba(48, 45, 40, 255));
    }
    // Glowing windows.
    const wb = boxPoints(p, p.height * 0.36, p.height * 0.72);
    var j: usize = 0;
    while (j < 3) : (j += 1) {
        const t0 = 0.15 + 0.23 * @as(f32, @floatFromInt(j));
        const t1 = t0 + 0.10;
        const a = wb.c.add(wb.d.sub(wb.c).mul(t0));
        const bb = wb.c.add(wb.d.sub(wb.c).mul(t1));
        const at = wb.ct.add(wb.dt.sub(wb.ct).mul(t0));
        const bt = wb.ct.add(wb.dt.sub(wb.ct).mul(t1));
        iso.drawQuad(a, bb, bt, at, core.rgba(255, 194, 94, 220));
        iso.drawQuadLines(a, bb, bt, at, core.rgba(53, 44, 34, 255));
    }
    // Door.
    rl.DrawRectangleRec(.{ .x = base.x - 10, .y = base.y - 30, .width = 20, .height = 30 }, core.rgba(63, 45, 32, 255));
}

fn stable(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    const w = p.half.x * 26;
    const d = p.half.y * 14;
    const h = 42.0;
    rl.DrawLineEx(.{ .x = base.x - w, .y = base.y + d }, .{ .x = base.x - w, .y = base.y - h + d }, 3, core.rgba(80, 57, 38, 255));
    rl.DrawLineEx(.{ .x = base.x + w, .y = base.y + d }, .{ .x = base.x + w, .y = base.y - h + d }, 3, core.rgba(80, 57, 38, 255));
    rl.DrawLineEx(.{ .x = base.x - w, .y = base.y - d }, .{ .x = base.x - w, .y = base.y - h - d }, 3, core.rgba(80, 57, 38, 255));
    rl.DrawLineEx(.{ .x = base.x + w, .y = base.y - d }, .{ .x = base.x + w, .y = base.y - h - d }, 3, core.rgba(80, 57, 38, 255));
    rl.DrawTriangle(.{ .x = base.x - w - 6, .y = base.y - h + d }, .{ .x = base.x + w + 6, .y = base.y - h + d }, .{ .x = base.x, .y = base.y - h - 28 }, core.rgba(89, 65, 43, 255));
    rl.DrawRectangleRec(.{ .x = base.x - w, .y = base.y - 14, .width = w * 2, .height = 4 }, core.rgba(98, 70, 45, 255));
}

fn hut(p: core.Prop) void {
    const wall = core.rgba(125, 103, 77, 255);
    drawBox(p, wall, core.rgba(146, 122, 89, 255), core.rgba(59, 46, 34, 255));
    roofPyramid(p, p.height, 0.75, core.rgba(117, 94, 56, 255), core.rgba(64, 49, 31, 255));
    rl.DrawRectangleRec(.{ .x = iso.worldToIso(p.pos, 0).x - 8, .y = iso.worldToIso(p.pos, 0).y - 24, .width = 16, .height = 24 }, core.rgba(62, 45, 32, 255));
}

fn tower(p: core.Prop) void {
    drawBox(p, core.rgba(101, 97, 88, 255), core.rgba(133, 126, 110, 255), core.rgba(47, 44, 39, 255));
    const base = iso.worldToIso(p.pos, p.height);
    rl.DrawTriangle(.{ .x = base.x - p.half.x * 30, .y = base.y }, .{ .x = base.x + p.half.x * 30, .y = base.y }, .{ .x = base.x, .y = base.y - 36 }, core.rgba(67, 62, 73, 255));
}

fn cryptDoor(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    rl.DrawRectangleRec(.{ .x = base.x - 22, .y = base.y - 44, .width = 44, .height = 44 }, core.rgba(76, 72, 65, 255));
    rl.DrawCircleV(.{ .x = base.x, .y = base.y - 44 }, 22, core.rgba(76, 72, 65, 255));
    rl.DrawCircleV(.{ .x = base.x, .y = base.y - 38 }, 16, core.rgba(18, 14, 18, 255));
    rl.DrawRectangleRec(.{ .x = base.x - 16, .y = base.y - 38, .width = 32, .height = 38 }, core.rgba(18, 14, 18, 255));
    rl.DrawCircleLines(@intFromFloat(base.x), @intFromFloat(base.y - 38), 16, core.rgba(131, 36, 43, 180));
}

fn candle(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    rl.DrawRectangleRec(.{ .x = base.x - 2, .y = base.y - 12, .width = 4, .height = 12 }, core.rgba(199, 190, 164, 255));
    rl.DrawCircleV(.{ .x = base.x, .y = base.y - 14 }, 2.0, core.rgba(255, 192, 94, 220));
}

fn pew(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    const w = p.half.x * 26;
    rl.DrawRectangleRec(.{ .x = base.x - w, .y = base.y - 18, .width = w * 2, .height = 5 }, core.rgba(94, 66, 43, 255));
    rl.DrawRectangleRec(.{ .x = base.x - w, .y = base.y - 34, .width = w * 2, .height = 6 }, core.rgba(108, 77, 50, 255));
    rl.DrawLineEx(.{ .x = base.x - w + 3, .y = base.y - 13 }, .{ .x = base.x - w + 3, .y = base.y }, 3, core.rgba(74, 51, 34, 255));
    rl.DrawLineEx(.{ .x = base.x + w - 3, .y = base.y - 13 }, .{ .x = base.x + w - 3, .y = base.y }, 3, core.rgba(74, 51, 34, 255));
}

fn coffin(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    rl.DrawRectangleRec(.{ .x = base.x - 14, .y = base.y - 26, .width = 28, .height = 26 }, core.rgba(71, 49, 37, 255));
    rl.DrawRectangleRec(.{ .x = base.x - 10, .y = base.y - 23, .width = 20, .height = 20 }, core.rgba(95, 67, 48, 255));
    rl.DrawLineEx(.{ .x = base.x, .y = base.y - 21 }, .{ .x = base.x, .y = base.y - 6 }, 1.5, core.rgba(173, 146, 86, 255));
    rl.DrawLineEx(.{ .x = base.x - 5, .y = base.y - 14 }, .{ .x = base.x + 5, .y = base.y - 14 }, 1.5, core.rgba(173, 146, 86, 255));
}

fn stump(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    rl.DrawEllipse(@intFromFloat(base.x), @intFromFloat(base.y - 8), 12, 5, core.rgba(130, 95, 58, 255));
    rl.DrawRectangleRec(.{ .x = base.x - 12, .y = base.y - 8, .width = 24, .height = 8 }, core.rgba(86, 62, 41, 255));
    rl.DrawEllipseLines(@intFromFloat(base.x), @intFromFloat(base.y - 8), 12, 5, core.rgba(60, 43, 30, 255));
}

fn mushrooms(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    var i: usize = 0;
    while (i < 4) : (i += 1) {
        const x = base.x - 10 + @as(f32, @floatFromInt(i)) * 6;
        const y = base.y - @as(f32, @floatFromInt(i % 2)) * 3;
        rl.DrawRectangleRec(.{ .x = x - 1, .y = y - 5, .width = 2, .height = 5 }, core.rgba(191, 183, 161, 255));
        rl.DrawCircleV(.{ .x = x, .y = y - 6 }, 3.2, core.rgba(154, 55, 58, 255));
        rl.DrawCircleV(.{ .x = x - 1, .y = y - 7 }, 0.8, core.rgba(226, 210, 180, 255));
    }
}

fn hay(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    rl.DrawRectangleRec(.{ .x = base.x - 18, .y = base.y - 16, .width = 36, .height = 16 }, core.rgba(161, 135, 72, 255));
    rl.DrawCircleV(.{ .x = base.x, .y = base.y - 18 }, 16, core.rgba(185, 158, 87, 255));
    rl.DrawLineEx(.{ .x = base.x - 12, .y = base.y - 10 }, .{ .x = base.x + 12, .y = base.y - 12 }, 1, core.rgba(120, 96, 51, 255));
}

fn fence(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    shadow(p);
    const horizontal = p.half.x >= p.half.y;
    const w = if (horizontal) p.half.x * 30 else p.half.y * 15;
    const h = p.height * 24;
    if (horizontal) {
        rl.DrawLineEx(.{ .x = base.x - w, .y = base.y }, .{ .x = base.x - w, .y = base.y - h }, 3, core.rgba(91, 67, 44, 255));
        rl.DrawLineEx(.{ .x = base.x + w, .y = base.y }, .{ .x = base.x + w, .y = base.y - h }, 3, core.rgba(91, 67, 44, 255));
        rl.DrawLineEx(.{ .x = base.x - w, .y = base.y - h * 0.75 }, .{ .x = base.x + w, .y = base.y - h * 0.75 }, 2, core.rgba(117, 88, 57, 255));
        rl.DrawLineEx(.{ .x = base.x - w, .y = base.y - h * 0.35 }, .{ .x = base.x + w, .y = base.y - h * 0.35 }, 2, core.rgba(117, 88, 57, 255));
    } else {
        rl.DrawLineEx(.{ .x = base.x - w * 0.5, .y = base.y + w * 0.5 }, .{ .x = base.x - w * 0.5, .y = base.y - h + w * 0.5 }, 3, core.rgba(91, 67, 44, 255));
        rl.DrawLineEx(.{ .x = base.x + w * 0.5, .y = base.y - w * 0.5 }, .{ .x = base.x + w * 0.5, .y = base.y - h - w * 0.5 }, 3, core.rgba(91, 67, 44, 255));
        rl.DrawLineEx(.{ .x = base.x - w * 0.5, .y = base.y - h * 0.75 + w * 0.5 }, .{ .x = base.x + w * 0.5, .y = base.y - h * 0.75 - w * 0.5 }, 2, core.rgba(117, 88, 57, 255));
    }
}

fn carpet(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0.02);
    const w = p.half.x * 30;
    const h = p.half.y * 15;
    iso.drawQuad(.{ .x = base.x, .y = base.y - h }, .{ .x = base.x + w, .y = base.y }, .{ .x = base.x, .y = base.y + h }, .{ .x = base.x - w, .y = base.y }, core.rgba(111, 34, 47, 235));
    iso.drawQuadLines(.{ .x = base.x, .y = base.y - h + 3 }, .{ .x = base.x + w - 6, .y = base.y }, .{ .x = base.x, .y = base.y + h - 3 }, .{ .x = base.x - w + 6, .y = base.y }, core.rgba(198, 160, 82, 180));
}

fn bones(p: core.Prop) void {
    const base = iso.worldToIso(p.pos, 0);
    rl.DrawLineEx(.{ .x = base.x - 8, .y = base.y }, .{ .x = base.x + 7, .y = base.y - 3 }, 2, core.rgba(206, 198, 176, 255));
    rl.DrawCircleV(.{ .x = base.x - 9, .y = base.y }, 2, core.rgba(206, 198, 176, 255));
    rl.DrawCircleV(.{ .x = base.x + 8, .y = base.y - 3 }, 2, core.rgba(206, 198, 176, 255));
}

pub fn drawFlatProp(art: *const draw.Art, p: core.Prop, time: f32) void {
    if (!p.active) return;
    switch (p.kind) {
        .carpet_rug => carpet(p),
        .flowerbed => flowerbed(p),
        .bridge => bridge(p),
        .blood_rune => bloodRune(art, p, time),
        else => {},
    }
}

pub fn drawProp(art: *const draw.Art, p: core.Prop, time: f32) void {
    if (!p.active) return;
    switch (p.kind) {
        .manor => manor(p),
        .hut => hut(p),
        .stable => stable(p),
        .wall => drawBox(p, tinted(core.rgba(99, 95, 86, 255), p.tint), tinted(core.rgba(128, 121, 106, 255), p.tint), core.rgba(47, 44, 39, 255)),
        .fence => fence(p),
        .tree => tree(art, p, time),
        .pine => pine(p, time),
        .rock => rock(p),
        .barrel => barrel(p),
        .crate => crate(p),
        .well => well(art, p, time),
        .campfire => campfire(art, p, time),
        .tent => tent(p),
        .brazier => brazier(art, p, time),
        .statue => statue(p),
        .altar => altar(p),
        .pillar => pillar(p),
        .hedge => hedge(p),
        .fountain => fountain(art, p, time),
        .stall => stall(p),
        .table => table(p),
        .bed => bed(p),
        .woodpile => woodpile(p),
        .cart => cart(p),
        .gate => gate(p),
        .stairs => stairs(p),
        .ruin_wall => ruinWall(p),
        .gravestone => gravestone(p),
        .shrub => shrub(p),
        .banner => banner(p),
        .throne => throne(p),
        .blood_rune => {},
        .door => door(p),
        .chest => chest(p),
        .torch => torch(art, p, time),
        .flowerbed => {},
        .bridge => {},
        .cathedral => cathedral(p),
        .house => house(p),
        .tower => tower(p),
        .crypt_door => cryptDoor(p),
        .candle => candle(p),
        .pew => pew(p),
        .coffin => coffin(p),
        .tree_stump => stump(p),
        .mushrooms => mushrooms(p),
        .hay => hay(p),
        .fence_gate => fence(p),
        .carpet_rug => {},
        .window => {},
        .bones => bones(p),
        .brazier_bowl => brazier(art, p, time),
    }
}
