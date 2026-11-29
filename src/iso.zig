const core = @import("core.zig");
const rl = @import("rl.zig").c;

pub const Vec2 = core.Vec2;

pub fn worldToIso(p: Vec2, z: f32) Vec2 {
    return .{
        .x = (p.x - p.y) * core.ISO_X,
        .y = (p.x + p.y) * core.ISO_Y - z,
    };
}

pub fn isoToWorld(s: Vec2, z: f32) Vec2 {
    const yy = s.y + z;
    return .{
        .x = (s.x / core.TILE_W) + (yy / core.TILE_H),
        .y = (yy / core.TILE_H) - (s.x / core.TILE_W),
    };
}

pub fn toRl(p: Vec2) rl.Vector2 {
    return .{ .x = p.x, .y = p.y };
}

pub fn depth(p: Vec2) f32 {
    return p.x + p.y;
}

pub fn cameraScreenToIso(cam: rl.Camera2D, screen: Vec2) Vec2 {
    return .{
        .x = (screen.x - cam.offset.x) / cam.zoom + cam.target.x,
        .y = (screen.y - cam.offset.y) / cam.zoom + cam.target.y,
    };
}

pub fn mouseWorld(cam: rl.Camera2D, mouse: Vec2, z: f32) Vec2 {
    return isoToWorld(cameraScreenToIso(cam, mouse), z);
}

pub fn isoDiamond(cx: f32, cy: f32, half_w: f32, half_h: f32) [4]Vec2 {
    return .{
        .{ .x = cx, .y = cy - half_h },
        .{ .x = cx + half_w, .y = cy },
        .{ .x = cx, .y = cy + half_h },
        .{ .x = cx - half_w, .y = cy },
    };
}

pub fn drawQuad(a: Vec2, b: Vec2, c: Vec2, d: Vec2, color: core.Color) void {
    const av = toRl(a);
    const bv = toRl(b);
    const cv = toRl(c);
    const dv = toRl(d);
    rl.DrawTriangle(av, bv, cv, color);
    rl.DrawTriangle(av, cv, dv, color);
}

pub fn drawQuadLines(a: Vec2, b: Vec2, c: Vec2, d: Vec2, color: core.Color) void {
    rl.DrawLineEx(toRl(a), toRl(b), 1.0, color);
    rl.DrawLineEx(toRl(b), toRl(c), 1.0, color);
    rl.DrawLineEx(toRl(c), toRl(d), 1.0, color);
    rl.DrawLineEx(toRl(d), toRl(a), 1.0, color);
}

pub fn drawEllipse(cx: f32, cy: f32, rx: f32, ry: f32, color: core.Color) void {
    rl.DrawEllipse(@intFromFloat(cx), @intFromFloat(cy), rx, ry, color);
}

pub fn drawEllipseLines(cx: f32, cy: f32, rx: f32, ry: f32, color: core.Color) void {
    rl.DrawEllipseLines(@intFromFloat(cx), @intFromFloat(cy), rx, ry, color);
}

pub fn drawIsoEllipse(center: Vec2, z: f32, rx: f32, ry: f32, color: core.Color) void {
    const s = worldToIso(center, z);
    drawEllipse(s.x, s.y, rx, ry * 0.5, color);
}

pub fn drawIsoEllipseLines(center: Vec2, z: f32, rx: f32, ry: f32, color: core.Color) void {
    const s = worldToIso(center, z);
    drawEllipseLines(s.x, s.y, rx, ry * 0.5, color);
}

pub fn drawIsoCircle(center: Vec2, z: f32, radius: f32, color: core.Color) void {
    const s = worldToIso(center, z);
    rl.DrawCircleV(toRl(s), radius, color);
}
