const std = @import("std");
const core = @import("core.zig");

const Vec2 = core.Vec2;
const Rect = core.Rect;
const Zone = core.Zone;
const Tile = core.Tile;

pub const PropDef = struct {
    kind: core.PropKind,
    pos: Vec2,
    half: Vec2 = .{ .x = 0.5, .y = 0.5 },
    height: f32 = 1.0,
    solid: bool = false,
    circle: bool = false,
    flat: bool = false,
    tint: core.Color = core.WHITE,
    glow: f32 = 0,
    variant: u8 = 0,
};

pub const InteractDef = struct {
    kind: core.InteractKind,
    pos: Vec2,
    radius: f32 = 1.3,
    label: []const u8 = "",
    data: u8 = 0,
    used: bool = false,
};

pub const TriggerDef = struct {
    rect: Rect,
    scene: core.SceneId,
    once: bool = true,
    delay: f32 = 0,
};

pub const EnemyDef = struct {
    kind: core.EnemyKind,
    pos: Vec2,
    level: u8 = 1,
    dormant: bool = false,
    boss: bool = false,
};

pub const PickupDef = struct {
    pos: Vec2,
    kind: core.PickupKind = .coin,
    value: i32 = 1,
};

pub fn reset(zone: *Zone, id: core.ZoneId, name: []const u8, chapter: []const u8, w: u16, h: u16, spawn: Vec2) void {
    zone.* = core.Zone{
        .id = id,
        .name = name,
        .chapter = chapter,
        .w = w,
        .h = h,
        .spawn = spawn,
    };
    var y: usize = 0;
    while (y < core.MAX_H) : (y += 1) {
        var x: usize = 0;
        while (x < core.MAX_W) : (x += 1) {
            zone.tiles[y * core.MAX_W + x] = if (x < @as(usize, w) and y < @as(usize, h)) .grass else .void;
        }
    }
}

pub fn fillRect(zone: *Zone, x0: i32, y0: i32, x1: i32, y1: i32, t: Tile) void {
    var y = y0;
    while (y <= y1) : (y += 1) {
        var x = x0;
        while (x <= x1) : (x += 1) {
            zone.setTile(x, y, t);
        }
    }
}

pub fn fillCircle(zone: *Zone, cx: i32, cy: i32, r: i32, t: Tile) void {
    var y = cy - r;
    while (y <= cy + r) : (y += 1) {
        var x = cx - r;
        while (x <= cx + r) : (x += 1) {
            const dx = x - cx;
            const dy = y - cy;
            if (dx * dx + dy * dy <= r * r) zone.setTile(x, y, t);
        }
    }
}

pub fn pathLine(zone: *Zone, a: Vec2, b: Vec2, t: Tile, width: i32) void {
    const d = b.sub(a);
    const len = d.length();
    const steps = @max(@as(i32, @intFromFloat(len * 4)), 1);
    var i: i32 = 0;
    while (i <= steps) : (i += 1) {
        const f = @as(f32, @floatFromInt(i)) / @as(f32, @floatFromInt(steps));
        const p = a.add(d.mul(f));
        fillCircle(zone, @intFromFloat(p.x), @intFromFloat(p.y), width, t);
    }
}

pub fn addProp(zone: *Zone, def: PropDef) void {
    if (zone.prop_count >= core.MAX_PROPS) return;
    const i = zone.prop_count;
    const seed = core.hash2(@intFromFloat(def.pos.x * 100), @intFromFloat(def.pos.y * 100), @as(u32, @intFromEnum(zone.id)) + 7);
    zone.props[i] = .{
        .active = true,
        .kind = def.kind,
        .pos = def.pos,
        .half = def.half,
        .height = def.height,
        .solid = def.solid,
        .circle = def.circle,
        .flat = def.flat,
        .tint = def.tint,
        .seed = seed,
        .glow = def.glow,
        .variant = def.variant,
    };
    zone.prop_count += 1;
}

pub fn addNpc(zone: *Zone, def: core.NpcDef) void {
    if (zone.npc_count >= core.MAX_NPCS) return;
    zone.npcs[zone.npc_count] = .{
        .active = true,
        .char = def.char,
        .speaker = def.speaker,
        .name = def.name,
        .pos = def.pos,
        .facing = def.facing,
        .anim_t = @as(f32, @floatFromInt(zone.npc_count)) * 1.7,
        .palette_seed = core.hash2(@intFromFloat(def.pos.x * 10), @intFromFloat(def.pos.y * 10), 3),
    };
    zone.npc_count += 1;
}

pub fn addInteract(zone: *Zone, def: InteractDef) void {
    if (zone.interact_count >= core.MAX_INTERACT) return;
    zone.interactables[zone.interact_count] = .{
        .active = true,
        .kind = def.kind,
        .pos = def.pos,
        .radius = def.radius,
        .data = def.data,
        .used = def.used,
        .label = def.label,
    };
    zone.interact_count += 1;
}

pub fn addTrigger(zone: *Zone, def: TriggerDef) void {
    if (zone.trigger_count >= core.MAX_TRIGGERS) return;
    zone.triggers[zone.trigger_count] = .{
        .active = true,
        .rect = def.rect,
        .scene = def.scene,
        .once = def.once,
        .delay = def.delay,
    };
    zone.trigger_count += 1;
}

pub fn addEnemy(zone: *Zone, def: EnemyDef) void {
    if (zone.enemy_count >= core.MAX_ENEMIES) return;
    const stats = core.enemyStats(def.kind);
    const i = zone.enemy_count;
    zone.enemies[i] = .{
        .active = !def.dormant,
        .kind = def.kind,
        .pos = def.pos,
        .home = def.pos,
        .hp = stats.hp,
        .max_hp = stats.hp,
        .damage = stats.damage,
        .speed = stats.speed,
        .radius = stats.radius,
        .state = if (def.dormant) .dormant else .idle,
        .level = def.level,
        .xp = stats.xp,
        .coins = stats.coins,
        .boss = def.boss or stats.boss,
        .aggro_range = stats.aggro,
        .scale = stats.scale,
        .ranged = stats.ranged,
        .spawn_id = @intCast(i),
        .anim_t = @as(f32, @floatFromInt(i)) * 0.7,
        .active_boss = false,
    };
    zone.enemy_count += 1;
}

pub fn addPickup(zone: *Zone, def: PickupDef) void {
    if (zone.pickup_count >= core.MAX_PICKUPS) return;
    zone.pickups[zone.pickup_count] = .{
        .active = true,
        .pos = def.pos,
        .kind = def.kind,
        .value = def.value,
        .bob = @as(f32, @floatFromInt(zone.pickup_count)) * 0.9,
    };
    zone.pickup_count += 1;
}

pub fn tileSolid(t: Tile) bool {
    return t == .water or t == .void;
}

fn circleRect(pos: Vec2, radius: f32, center: Vec2, half: Vec2) bool {
    const closest = Vec2{
        .x = core.clamp(pos.x, center.x - half.x, center.x + half.x),
        .y = core.clamp(pos.y, center.y - half.y, center.y + half.y),
    };
    return pos.distSq(closest) < radius * radius;
}

fn collidesProp(pos: Vec2, radius: f32, p: *const core.Prop) bool {
    if (!p.active or !p.solid) return false;
    if (p.circle) {
        const rr = radius + p.half.x;
        return pos.distSq(p.pos) < rr * rr;
    }
    return circleRect(pos, radius, p.pos, p.half);
}

pub fn isWalkable(zone: *const Zone, pos: Vec2, radius: f32) bool {
    if (pos.x - radius < 0.2 or pos.y - radius < 0.2 or pos.x + radius > @as(f32, @floatFromInt(zone.w)) - 0.2 or pos.y + radius > @as(f32, @floatFromInt(zone.h)) - 0.2) return false;
    if (tileSolid(zone.tileAt(@intFromFloat(pos.x), @intFromFloat(pos.y)))) return false;
    var i: usize = 0;
    while (i < zone.prop_count) : (i += 1) {
        if (collidesProp(pos, radius, &zone.props[i])) return false;
    }
    return true;
}

pub fn moveCircle(zone: *const Zone, pos: *Vec2, delta: Vec2, radius: f32) void {
    if (delta.x != 0) {
        const nx = pos.x + delta.x;
        const candidate = Vec2{ .x = nx, .y = pos.y };
        if (isWalkable(zone, candidate, radius)) pos.x = nx;
    }
    if (delta.y != 0) {
        const ny = pos.y + delta.y;
        const candidate = Vec2{ .x = pos.x, .y = ny };
        if (isWalkable(zone, candidate, radius)) pos.y = ny;
    }
}

pub fn projectTileSolid(zone: *const Zone, pos: Vec2) bool {
    return tileSolid(zone.tileAt(@intFromFloat(pos.x), @intFromFloat(pos.y)));
}

pub fn setEstateNight(zone: *Zone) void {
    zone.night = true;
    zone.ambient = core.rgba(58, 70, 115, 255);
    zone.ambient_alpha = 92;
    zone.music = .estate;
    var i: usize = 0;
    while (i < zone.prop_count) : (i += 1) {
        const p = &zone.props[i];
        if (p.kind == .manor or p.kind == .hut or p.kind == .house) p.glow = 1;
    }
    var j: usize = 0;
    while (j < zone.interact_count) : (j += 1) {
        const it = &zone.interactables[j];
        if (it.kind == .bed) it.active = false;
    }
}

pub fn activateDormantEnemies(zone: *Zone, only_kinds: ?[]const core.EnemyKind) void {
    var i: usize = 0;
    while (i < zone.enemy_count) : (i += 1) {
        const e = &zone.enemies[i];
        if (e.state != .dormant) continue;
        if (only_kinds) |kinds| {
            var found = false;
            for (kinds) |k| {
                if (e.kind == k) {
                    found = true;
                    break;
                }
            }
            if (!found) continue;
        }
        e.active = true;
        e.state = .idle;
    }
}

pub fn findProp(zone: *Zone, kind: core.PropKind, pos: Vec2) ?usize {
    var best: ?usize = null;
    var best_d: f32 = 999999;
    var i: usize = 0;
    while (i < zone.prop_count) : (i += 1) {
        const p = &zone.props[i];
        if (!p.active or p.kind != kind) continue;
        const d = p.pos.distSq(pos);
        if (d < best_d) {
            best_d = d;
            best = i;
        }
    }
    return best;
}

pub fn addTreeCluster(zone: *Zone, rng: *core.Rng, cx: i32, cy: i32, radius: i32, count: usize) void {
    var i: usize = 0;
    while (i < count) : (i += 1) {
        const a = rng.float() * std.math.tau;
        const r = rng.float() * @as(f32, @floatFromInt(radius));
        const x = @as(f32, @floatFromInt(cx)) + @cos(a) * r;
        const y = @as(f32, @floatFromInt(cy)) + @sin(a) * r;
        if (x < 2 or y < 2 or x > @as(f32, @floatFromInt(zone.w)) - 2 or y > @as(f32, @floatFromInt(zone.h)) - 2) continue;
        if (zone.tileAt(@intFromFloat(x), @intFromFloat(y)) != .grass and zone.tileAt(@intFromFloat(x), @intFromFloat(y)) != .grass_dark) continue;
        if (rng.chance(0.45)) {
            addProp(zone, .{ .kind = .pine, .pos = .{ .x = x, .y = y }, .half = .{ .x = 0.45, .y = 0.45 }, .height = 2.4 + rng.float() * 1.4, .solid = true, .circle = true, .tint = core.rgba(120, 150, 115, 255) });
        } else {
            addProp(zone, .{ .kind = .tree, .pos = .{ .x = x, .y = y }, .half = .{ .x = 0.55, .y = 0.55 }, .height = 2.4 + rng.float() * 1.8, .solid = true, .circle = true, .tint = core.rgba(140, 170, 125, 255) });
        }
    }
}

pub fn addForestBorder(zone: *Zone, rng: *core.Rng) void {
    var x: i32 = 1;
    while (x < @as(i32, zone.w) - 1) : (x += 2) {
        if (rng.chance(0.72)) addProp(zone, .{ .kind = .pine, .pos = .{ .x = @floatFromInt(x), .y = 1.2 }, .half = .{ .x = 0.5, .y = 0.5 }, .height = 2.8, .solid = true, .circle = true, .tint = core.rgba(120, 150, 115, 255) });
        if (rng.chance(0.72)) addProp(zone, .{ .kind = .pine, .pos = .{ .x = @floatFromInt(x), .y = @as(f32, @floatFromInt(zone.h)) - 1.2 }, .half = .{ .x = 0.5, .y = 0.5 }, .height = 2.8, .solid = true, .circle = true, .tint = core.rgba(120, 150, 115, 255) });
    }
    var y: i32 = 1;
    while (y < @as(i32, zone.h) - 1) : (y += 2) {
        if (rng.chance(0.72)) addProp(zone, .{ .kind = .pine, .pos = .{ .x = 1.2, .y = @floatFromInt(y) }, .half = .{ .x = 0.5, .y = 0.5 }, .height = 2.8, .solid = true, .circle = true, .tint = core.rgba(120, 150, 115, 255) });
        if (rng.chance(0.72)) addProp(zone, .{ .kind = .pine, .pos = .{ .x = @as(f32, @floatFromInt(zone.w)) - 1.2, .y = @floatFromInt(y) }, .half = .{ .x = 0.5, .y = 0.5 }, .height = 2.8, .solid = true, .circle = true, .tint = core.rgba(120, 150, 115, 255) });
    }
}
