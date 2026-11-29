const std = @import("std");
const core = @import("core.zig");
const wu = @import("world_util.zig");

const Vec2 = core.Vec2;

fn wall(z: *core.Zone, cx: f32, cy: f32, hx: f32, hy: f32, h: f32) void {
    wu.addProp(z, .{ .kind = .wall, .pos = .{ .x = cx, .y = cy }, .half = .{ .x = hx, .y = hy }, .height = h, .solid = true });
}

pub fn buildKeep(zone: *core.Zone, progress: *const core.Progress) void {
    wu.reset(zone, .keep, "Vane's Keep", "Act I — The Master", 32, 30, .{ .x = 16, .y = 26.5 });
    zone.music = .keep;
    zone.ambient = core.rgba(98, 116, 156, 255);
    zone.ambient_alpha = 48;
    zone.fog = 0.30;
    zone.weather = 0.12;
    zone.glow_color = core.rgba(255, 158, 74, 255);

    wu.fillRect(zone, 2, 2, 29, 28, .cobble);
    wu.fillRect(zone, 5, 4, 27, 20, .stone);
    wu.fillRect(zone, 13, 10, 19, 20, .path);
    wu.fillCircle(zone, 16, 16, 4, .stone);

    // Outer walls.
    wall(zone, 16, 1.8, 14, 0.4, 2.6);
    wall(zone, 1.8, 15, 0.4, 13.2, 2.6);
    wall(zone, 30.2, 15, 0.4, 13.2, 2.6);
    wall(zone, 6, 28.2, 4.2, 0.4, 2.2);
    wall(zone, 26, 28.2, 4.2, 0.4, 2.2);
    wu.addProp(zone, .{ .kind = .gate, .pos = .{ .x = 16, .y = 28.0 }, .half = .{ .x = 2.2, .y = 0.35 }, .height = 2.2 });

    // Keep facade.
    wu.addProp(zone, .{ .kind = .manor, .pos = .{ .x = 16, .y = 6.5 }, .half = .{ .x = 7.0, .y = 2.8 }, .height = 4.2, .solid = true, .glow = 1 });
    wu.addProp(zone, .{ .kind = .tower, .pos = .{ .x = 8.0, .y = 6.2 }, .half = .{ .x = 1.5, .y = 1.5 }, .height = 5.2, .solid = true });
    wu.addProp(zone, .{ .kind = .tower, .pos = .{ .x = 24.0, .y = 6.2 }, .half = .{ .x = 1.5, .y = 1.5 }, .height = 5.2, .solid = true });
    wu.addProp(zone, .{ .kind = .stairs, .pos = .{ .x = 16, .y = 9.6 }, .half = .{ .x = 2.2, .y = 0.7 }, .height = 0.7, .solid = false });
    wu.addProp(zone, .{ .kind = .door, .pos = .{ .x = 16, .y = 8.5 }, .half = .{ .x = 0.8, .y = 0.2 }, .height = 1.6 });

    // Courtyard dressing.
    wu.addProp(zone, .{ .kind = .brazier, .pos = .{ .x = 7, .y = 16 }, .half = .{ .x = 0.4, .y = 0.4 }, .height = 1.0 });
    wu.addProp(zone, .{ .kind = .brazier, .pos = .{ .x = 25, .y = 16 }, .half = .{ .x = 0.4, .y = 0.4 }, .height = 1.0 });
    wu.addProp(zone, .{ .kind = .brazier, .pos = .{ .x = 7, .y = 23 }, .half = .{ .x = 0.4, .y = 0.4 }, .height = 1.0 });
    wu.addProp(zone, .{ .kind = .brazier, .pos = .{ .x = 25, .y = 23 }, .half = .{ .x = 0.4, .y = 0.4 }, .height = 1.0 });
    wu.addProp(zone, .{ .kind = .statue, .pos = .{ .x = 11, .y = 13 }, .half = .{ .x = 0.6, .y = 0.4 }, .height = 1.8, .solid = true });
    wu.addProp(zone, .{ .kind = .statue, .pos = .{ .x = 21, .y = 13 }, .half = .{ .x = 0.6, .y = 0.4 }, .height = 1.8, .solid = true });
    wu.addProp(zone, .{ .kind = .banner, .pos = .{ .x = 12.5, .y = 8.8 }, .half = .{ .x = 0.3, .y = 0.2 }, .height = 1.4, .tint = core.rgba(101, 40, 48, 255) });
    wu.addProp(zone, .{ .kind = .banner, .pos = .{ .x = 19.5, .y = 8.8 }, .half = .{ .x = 0.3, .y = 0.2 }, .height = 1.4, .tint = core.rgba(101, 40, 48, 255) });
    wu.addProp(zone, .{ .kind = .crate, .pos = .{ .x = 5, .y = 25 }, .half = .{ .x = 0.45, .y = 0.45 }, .height = 0.7, .solid = true });
    wu.addProp(zone, .{ .kind = .barrel, .pos = .{ .x = 27, .y = 25 }, .half = .{ .x = 0.38, .y = 0.38 }, .height = 0.9, .solid = true });
    wu.addProp(zone, .{ .kind = .campfire, .pos = .{ .x = 16, .y = 24.2 }, .half = .{ .x = 0.7, .y = 0.7 }, .height = 0.6 });
    wu.addProp(zone, .{ .kind = .bones, .pos = .{ .x = 9.5, .y = 20.5 }, .half = .{ .x = 0.3, .y = 0.3 }, .height = 0.2 });

    wu.addInteract(zone, .{ .kind = .campfire, .pos = .{ .x = 16, .y = 25.2 }, .label = "Rest at the courtyard fire" });

    // Guards.
    wu.addEnemy(zone, .{ .kind = .guard, .pos = .{ .x = 9, .y = 22 }, .level = 4 });
    wu.addEnemy(zone, .{ .kind = .guard, .pos = .{ .x = 23, .y = 22 }, .level = 4 });
    wu.addEnemy(zone, .{ .kind = .guard, .pos = .{ .x = 12, .y = 18 }, .level = 4 });
    wu.addEnemy(zone, .{ .kind = .archer, .pos = .{ .x = 24, .y = 18.5 }, .level = 4 });
    wu.addEnemy(zone, .{ .kind = .guard, .pos = .{ .x = 20, .y = 17 }, .level = 5 });

    // The master waits.
    wu.addEnemy(zone, .{ .kind = .vane, .pos = .{ .x = 16, .y = 12.0 }, .level = 6, .dormant = true, .boss = true });
    wu.addTrigger(zone, .{ .rect = .{ .x = 10, .y = 13, .w = 12, .h = 4.0 }, .scene = .vane_intro, .once = true });

    if (progress.vane_defeated) {
        var i: usize = 0;
        while (i < zone.enemy_count) : (i += 1) zone.enemies[i].active = false;
        zone.trigger_count = 0;
    }
}

pub fn buildCapital(zone: *core.Zone, progress: *const core.Progress) void {
    _ = progress;
    wu.reset(zone, .capital, "Lorn, the Gilded City", "Act II — The Gilded City", 52, 40, .{ .x = 26, .y = 36 });
    zone.music = .capital;
    zone.ambient = core.rgba(255, 204, 140, 255);
    zone.ambient_alpha = 20;
    zone.fog = 0.08;
    zone.weather = 0.10;
    zone.glow_color = core.rgba(255, 190, 90, 255);

    wu.fillRect(zone, 1, 1, 50, 38, .cobble);
    wu.fillCircle(zone, 26, 20, 9, .stone);
    wu.fillCircle(zone, 26, 20, 4, .marble);
    wu.fillRect(zone, 24, 4, 28, 34, .path);
    wu.fillRect(zone, 8, 18, 44, 20, .path);
    wu.fillRect(zone, 12, 26, 36, 32, .cobble);
    wu.fillCircle(zone, 16, 30, 3, .wood);

    // Fountain.
    wu.addProp(zone, .{ .kind = .fountain, .pos = .{ .x = 26, .y = 20 }, .half = .{ .x = 1.5, .y = 1.5 }, .height = 1.3, .solid = true, .circle = true });
    wu.addProp(zone, .{ .kind = .statue, .pos = .{ .x = 26, .y = 15.5 }, .half = .{ .x = 0.6, .y = 0.4 }, .height = 1.8, .solid = true });

    // Market.
    wu.addProp(zone, .{ .kind = .stall, .pos = .{ .x = 18, .y = 16.5 }, .half = .{ .x = 1.2, .y = 0.8 }, .height = 1.2, .solid = true });
    wu.addProp(zone, .{ .kind = .stall, .pos = .{ .x = 21, .y = 15.4 }, .half = .{ .x = 1.1, .y = 0.8 }, .height = 1.2, .solid = true });
    wu.addProp(zone, .{ .kind = .stall, .pos = .{ .x = 16.5, .y = 22.5 }, .half = .{ .x = 1.0, .y = 0.8 }, .height = 1.2, .solid = true });
    wu.addProp(zone, .{ .kind = .table, .pos = .{ .x = 22, .y = 22.0 }, .half = .{ .x = 0.7, .y = 0.45 }, .height = 0.8, .solid = true });
    wu.addProp(zone, .{ .kind = .barrel, .pos = .{ .x = 19.2, .y = 23.2 }, .half = .{ .x = 0.38, .y = 0.38 }, .height = 0.9, .solid = true });
    wu.addProp(zone, .{ .kind = .crate, .pos = .{ .x = 14.2, .y = 20.2 }, .half = .{ .x = 0.45, .y = 0.45 }, .height = 0.7, .solid = true });
    wu.addProp(zone, .{ .kind = .crate, .pos = .{ .x = 23.4, .y = 17.4 }, .half = .{ .x = 0.45, .y = 0.45 }, .height = 0.7, .solid = true });

    // Houses around the plaza.
    const houses = [_]Vec2{ .{ .x = 6, .y = 7 }, .{ .x = 11, .y = 6 }, .{ .x = 44, .y = 7 }, .{ .x = 48, .y = 7 }, .{ .x = 5, .y = 33 }, .{ .x = 9, .y = 36 }, .{ .x = 44, .y = 33 }, .{ .x = 48, .y = 35 }, .{ .x = 6, .y = 25 }, .{ .x = 46, .y = 25 } };
    for (houses) |h| {
        wu.addProp(zone, .{ .kind = .house, .pos = h, .half = .{ .x = 2.1, .y = 1.7 }, .height = 2.3, .solid = true, .glow = 1, .tint = core.rgba(180, 150, 118, 255) });
    }
    wu.addProp(zone, .{ .kind = .cathedral, .pos = .{ .x = 10, .y = 10 }, .half = .{ .x = 4.2, .y = 2.8 }, .height = 5.2, .solid = true });
    wu.addProp(zone, .{ .kind = .tower, .pos = .{ .x = 5.8, .y = 10 }, .half = .{ .x = 1.2, .y = 1.2 }, .height = 6.2, .solid = true });
    wu.addProp(zone, .{ .kind = .tower, .pos = .{ .x = 14.2, .y = 10 }, .half = .{ .x = 1.2, .y = 1.2 }, .height = 6.2, .solid = true });

    // Morvane manor gate.
    wu.addProp(zone, .{ .kind = .manor, .pos = .{ .x = 43, .y = 8 }, .half = .{ .x = 5.0, .y = 3.0 }, .height = 4.4, .solid = true, .glow = 1 });
    wu.addProp(zone, .{ .kind = .tower, .pos = .{ .x = 37.5, .y = 8 }, .half = .{ .x = 1.4, .y = 1.4 }, .height = 5.5, .solid = true });
    wu.addProp(zone, .{ .kind = .tower, .pos = .{ .x = 48.5, .y = 8 }, .half = .{ .x = 1.4, .y = 1.4 }, .height = 5.5, .solid = true });
    wu.addProp(zone, .{ .kind = .gate, .pos = .{ .x = 43, .y = 11.4 }, .half = .{ .x = 2.2, .y = 0.4 }, .height = 2.5, .solid = true });
    wu.addProp(zone, .{ .kind = .banner, .pos = .{ .x = 40.2, .y = 11.1 }, .half = .{ .x = 0.3, .y = 0.2 }, .height = 1.3, .tint = core.rgba(79, 29, 47, 255) });
    wu.addProp(zone, .{ .kind = .banner, .pos = .{ .x = 45.8, .y = 11.1 }, .half = .{ .x = 0.3, .y = 0.2 }, .height = 1.3, .tint = core.rgba(79, 29, 47, 255) });

    // Inn.
    wu.addProp(zone, .{ .kind = .house, .pos = .{ .x = 15, .y = 29 }, .half = .{ .x = 2.2, .y = 1.8 }, .height = 2.4, .solid = true, .glow = 1 });
    wu.addProp(zone, .{ .kind = .campfire, .pos = .{ .x = 19.5, .y = 30.5 }, .half = .{ .x = 0.7, .y = 0.7 }, .height = 0.6 });
    wu.addProp(zone, .{ .kind = .table, .pos = .{ .x = 21.5, .y = 29.2 }, .half = .{ .x = 0.7, .y = 0.45 }, .height = 0.8, .solid = true });
    wu.addProp(zone, .{ .kind = .barrel, .pos = .{ .x = 17.2, .y = 32.2 }, .half = .{ .x = 0.38, .y = 0.38 }, .height = 0.9, .solid = true });
    wu.addProp(zone, .{ .kind = .banner, .pos = .{ .x = 15, .y = 31.0 }, .half = .{ .x = 0.3, .y = 0.2 }, .height = 1.3, .tint = core.rgba(65, 92, 76, 255) });

    // Gardens.
    var gx: f32 = 6;
    while (gx < 48) : (gx += 5) {
        if (gx < 22 or gx > 30) wu.addProp(zone, .{ .kind = .flowerbed, .pos = .{ .x = gx, .y = 27.5 }, .half = .{ .x = 0.8, .y = 0.45 }, .height = 0.2 });
    }
    wu.addProp(zone, .{ .kind = .tree, .pos = .{ .x = 34, .y = 31 }, .half = .{ .x = 0.55, .y = 0.55 }, .height = 2.7, .solid = true, .circle = true });
    wu.addProp(zone, .{ .kind = .tree, .pos = .{ .x = 38, .y = 29 }, .half = .{ .x = 0.55, .y = 0.55 }, .height = 2.4, .solid = true, .circle = true });
    wu.addProp(zone, .{ .kind = .tree, .pos = .{ .x = 7, .y = 21 }, .half = .{ .x = 0.55, .y = 0.55 }, .height = 2.6, .solid = true, .circle = true });
    wu.addProp(zone, .{ .kind = .shrub, .pos = .{ .x = 32, .y = 26 }, .half = .{ .x = 0.5, .y = 0.4 }, .height = 0.4 });

    // People.
    wu.addNpc(zone, .{ .char = .lys, .speaker = .lys, .name = "Lys", .pos = .{ .x = 28.5, .y = 18.5 }, .facing = .{ .x = -1, .y = 0 } });
    wu.addNpc(zone, .{ .char = .citizen, .speaker = .beggar, .name = "Merchant", .pos = .{ .x = 20.0, .y = 18.4 }, .facing = .{ .x = 0, .y = 1 } });
    wu.addNpc(zone, .{ .char = .crier, .speaker = .crier, .name = "Town Crier", .pos = .{ .x = 31.0, .y = 15.0 }, .facing = .{ .x = 0, .y = 1 } });
    wu.addNpc(zone, .{ .char = .beggar, .speaker = .beggar, .name = "Beggar", .pos = .{ .x = 34.0, .y = 24.0 }, .facing = .{ .x = -1, .y = 0 } });
    wu.addNpc(zone, .{ .char = .priest, .speaker = .narrator, .name = "Priest", .pos = .{ .x = 12.5, .y = 13.0 }, .facing = .{ .x = 0, .y = 1 } });
    wu.addNpc(zone, .{ .char = .citizen, .speaker = .narrator, .name = "Citizen", .pos = .{ .x = 23.0, .y = 12.0 }, .facing = .{ .x = 1, .y = 0 } });
    wu.addNpc(zone, .{ .char = .citizen, .speaker = .narrator, .name = "Citizen", .pos = .{ .x = 36.0, .y = 28.5 }, .facing = .{ .x = -1, .y = 0 } });
    wu.addNpc(zone, .{ .char = .guard, .speaker = .guard, .name = "Manor Guard", .pos = .{ .x = 40.2, .y = 12.6 }, .facing = .{ .x = 0, .y = 1 } });
    wu.addNpc(zone, .{ .char = .guard, .speaker = .guard, .name = "Manor Guard", .pos = .{ .x = 45.8, .y = 12.6 }, .facing = .{ .x = 0, .y = 1 } });

    // Interactions.
    wu.addInteract(zone, .{ .kind = .talk_lys, .pos = .{ .x = 28.5, .y = 18.5 }, .label = "Speak with Lys" });
    wu.addInteract(zone, .{ .kind = .merchant, .pos = .{ .x = 20.0, .y = 18.4 }, .label = "Browse the merchant's wares" });
    wu.addInteract(zone, .{ .kind = .talk_crier, .pos = .{ .x = 31.0, .y = 15.0 }, .label = "Listen to the town crier" });
    wu.addInteract(zone, .{ .kind = .beggar, .pos = .{ .x = 34.0, .y = 24.0 }, .label = "Speak with the beggar" });
    wu.addInteract(zone, .{ .kind = .cathedral, .pos = .{ .x = 12.5, .y = 13.6 }, .label = "Pray at the cathedral shrine", .data = @intFromEnum(core.VerseId.psalm119_105) });
    wu.addInteract(zone, .{ .kind = .campfire, .pos = .{ .x = 19.5, .y = 31.4 }, .label = "Rest at the Gilded Hart" });
    wu.addInteract(zone, .{ .kind = .manor_gate, .pos = .{ .x = 43, .y = 12.2 }, .label = "Enter Morvane Manor" });
}

pub fn buildManor(zone: *core.Zone, progress: *const core.Progress) void {
    wu.reset(zone, .manor, "Morvane Manor", "Act II — The House of Morvane", 44, 36, .{ .x = 22, .y = 32 });
    zone.music = .manor;
    zone.ambient = core.rgba(128, 104, 148, 255);
    zone.ambient_alpha = 34;
    zone.fog = 0.24;
    zone.weather = 0.15;
    zone.glow_color = core.rgba(210, 120, 80, 255);

    wu.fillRect(zone, 2, 2, 41, 34, .marble);
    wu.fillRect(zone, 13, 15, 31, 28, .carpet);
    wu.fillRect(zone, 33, 7, 40, 16, .wood);
    wu.fillRect(zone, 4, 19, 11, 27, .stone);
    wu.fillRect(zone, 18, 3, 26, 14, .blood);
    wu.fillRect(zone, 20, 28, 24, 34, .marble);

    // Outer walls.
    wall(zone, 22, 1.8, 20, 0.4, 2.4);
    wall(zone, 1.8, 18, 0.4, 16.2, 2.4);
    wall(zone, 42.2, 18, 0.4, 16.2, 2.4);
    wall(zone, 11, 34.2, 9, 0.4, 2.2);
    wall(zone, 33, 34.2, 9, 0.4, 2.2);

    // Interior walls with doorways.
    wall(zone, 16, 14, 4.0, 0.35, 1.9);
    wall(zone, 28, 14, 4.0, 0.35, 1.9);
    wall(zone, 12, 16.5, 0.35, 2.5, 1.9);
    wall(zone, 12, 26, 0.35, 2.0, 1.9);
    wall(zone, 32, 9, 0.35, 3.0, 1.9);
    wall(zone, 32, 23, 0.35, 5.0, 1.9);
    wall(zone, 18, 10, 0.35, 4.0, 1.9);
    wall(zone, 26, 10, 0.35, 4.0, 1.9);
    wall(zone, 36.5, 17, 4.5, 0.35, 1.9);
    wall(zone, 20, 28, 4.0, 0.35, 1.9);
    wall(zone, 24, 28, 4.0, 0.35, 1.9);

    // Ballroom.
    wu.addProp(zone, .{ .kind = .pillar, .pos = .{ .x = 15, .y = 18 }, .half = .{ .x = 0.4, .y = 0.4 }, .height = 2.8, .solid = true });
    wu.addProp(zone, .{ .kind = .pillar, .pos = .{ .x = 29, .y = 18 }, .half = .{ .x = 0.4, .y = 0.4 }, .height = 2.8, .solid = true });
    wu.addProp(zone, .{ .kind = .pillar, .pos = .{ .x = 15, .y = 25 }, .half = .{ .x = 0.4, .y = 0.4 }, .height = 2.8, .solid = true });
    wu.addProp(zone, .{ .kind = .pillar, .pos = .{ .x = 29, .y = 25 }, .half = .{ .x = 0.4, .y = 0.4 }, .height = 2.8, .solid = true });
    wu.addProp(zone, .{ .kind = .carpet_rug, .pos = .{ .x = 22, .y = 21 }, .half = .{ .x = 4.2, .y = 2.2 }, .height = 0.05, .flat = true });
    wu.addProp(zone, .{ .kind = .throne, .pos = .{ .x = 22, .y = 15.8 }, .half = .{ .x = 0.9, .y = 0.5 }, .height = 1.4, .solid = true });
    wu.addProp(zone, .{ .kind = .table, .pos = .{ .x = 18, .y = 22.5 }, .half = .{ .x = 0.8, .y = 0.5 }, .height = 0.8, .solid = true });
    wu.addProp(zone, .{ .kind = .table, .pos = .{ .x = 26, .y = 23.0 }, .half = .{ .x = 0.8, .y = 0.5 }, .height = 0.8, .solid = true });
    wu.addProp(zone, .{ .kind = .candle, .pos = .{ .x = 20.2, .y = 15.9 }, .half = .{ .x = 0.1, .y = 0.1 }, .height = 0.3 });
    wu.addProp(zone, .{ .kind = .candle, .pos = .{ .x = 23.8, .y = 15.9 }, .half = .{ .x = 0.1, .y = 0.1 }, .height = 0.3 });
    wu.addProp(zone, .{ .kind = .banner, .pos = .{ .x = 14.2, .y = 16.5 }, .half = .{ .x = 0.3, .y = 0.2 }, .height = 1.4, .tint = core.rgba(91, 30, 47, 255) });
    wu.addProp(zone, .{ .kind = .banner, .pos = .{ .x = 29.8, .y = 16.5 }, .half = .{ .x = 0.3, .y = 0.2 }, .height = 1.4, .tint = core.rgba(91, 30, 47, 255) });

    // East wing: Amara's chamber.
    wu.addProp(zone, .{ .kind = .bed, .pos = .{ .x = 36, .y = 8.5 }, .half = .{ .x = 1.0, .y = 0.55 }, .height = 0.8, .solid = true });
    wu.addProp(zone, .{ .kind = .candle, .pos = .{ .x = 34, .y = 11.5 }, .half = .{ .x = 0.1, .y = 0.1 }, .height = 0.3 });
    wu.addProp(zone, .{ .kind = .candle, .pos = .{ .x = 39, .y = 11.5 }, .half = .{ .x = 0.1, .y = 0.1 }, .height = 0.3 });
    wu.addProp(zone, .{ .kind = .table, .pos = .{ .x = 39, .y = 8.0 }, .half = .{ .x = 0.7, .y = 0.45 }, .height = 0.8, .solid = true });
    wu.addProp(zone, .{ .kind = .flowerbed, .pos = .{ .x = 37, .y = 13.5 }, .half = .{ .x = 0.8, .y = 0.45 }, .height = 0.2 });
    wu.addProp(zone, .{ .kind = .banner, .pos = .{ .x = 34, .y = 7.5 }, .half = .{ .x = 0.3, .y = 0.2 }, .height = 1.3, .tint = core.rgba(62, 91, 79, 255) });

    // West chapel.
    wu.addProp(zone, .{ .kind = .altar, .pos = .{ .x = 7, .y = 20.5 }, .half = .{ .x = 0.8, .y = 0.45 }, .height = 0.8, .solid = true });
    wu.addProp(zone, .{ .kind = .pew, .pos = .{ .x = 7, .y = 24.0 }, .half = .{ .x = 1.0, .y = 0.35 }, .height = 0.7, .solid = true });
    wu.addProp(zone, .{ .kind = .pew, .pos = .{ .x = 7, .y = 26.0 }, .half = .{ .x = 1.0, .y = 0.35 }, .height = 0.7, .solid = true });
    wu.addProp(zone, .{ .kind = .candle, .pos = .{ .x = 5.5, .y = 20.2 }, .half = .{ .x = 0.1, .y = 0.1 }, .height = 0.3 });
    wu.addProp(zone, .{ .kind = .candle, .pos = .{ .x = 8.5, .y = 20.2 }, .half = .{ .x = 0.1, .y = 0.1 }, .height = 0.3 });
    wu.addProp(zone, .{ .kind = .campfire, .pos = .{ .x = 8.5, .y = 25.0 }, .half = .{ .x = 0.5, .y = 0.5 }, .height = 0.4 });

    // Crypt approach.
    wu.addProp(zone, .{ .kind = .stairs, .pos = .{ .x = 22, .y = 5.2 }, .half = .{ .x = 1.8, .y = 0.7 }, .height = 0.7 });
    wu.addProp(zone, .{ .kind = .crypt_door, .pos = .{ .x = 22, .y = 3.4 }, .half = .{ .x = 1.0, .y = 0.4 }, .height = 1.4, .solid = true });
    wu.addProp(zone, .{ .kind = .blood_rune, .pos = .{ .x = 22, .y = 11 }, .half = .{ .x = 1.8, .y = 1.8 }, .height = 0.1, .flat = true });
    wu.addProp(zone, .{ .kind = .coffin, .pos = .{ .x = 19.2, .y = 8.5 }, .half = .{ .x = 0.5, .y = 0.4 }, .height = 0.7, .solid = true });
    wu.addProp(zone, .{ .kind = .coffin, .pos = .{ .x = 24.8, .y = 8.5 }, .half = .{ .x = 0.5, .y = 0.4 }, .height = 0.7, .solid = true });
    wu.addProp(zone, .{ .kind = .bones, .pos = .{ .x = 20.5, .y = 12.5 }, .half = .{ .x = 0.3, .y = 0.3 }, .height = 0.2 });

    // Foyer.
    wu.addProp(zone, .{ .kind = .carpet_rug, .pos = .{ .x = 22, .y = 31.5 }, .half = .{ .x = 2.0, .y = 1.0 }, .height = 0.05, .flat = true });
    wu.addProp(zone, .{ .kind = .chest, .pos = .{ .x = 39.5, .y = 30.0 }, .half = .{ .x = 0.55, .y = 0.35 }, .height = 0.6, .solid = true });
    wu.addProp(zone, .{ .kind = .banner, .pos = .{ .x = 17, .y = 30.0 }, .half = .{ .x = 0.3, .y = 0.2 }, .height = 1.3, .tint = core.rgba(91, 30, 47, 255) });

    // People and interactions.
    wu.addNpc(zone, .{ .char = .amara, .speaker = .amara, .name = "Princess Amara", .pos = .{ .x = 37, .y = 11.5 }, .facing = .{ .x = -1, .y = 0 } });
    wu.addInteract(zone, .{ .kind = .talk_amara, .pos = .{ .x = 37, .y = 11.5 }, .label = "Speak with Princess Amara" });
    wu.addInteract(zone, .{ .kind = .campfire, .pos = .{ .x = 8.5, .y = 25.8 }, .label = "Rest at the candlelit shrine" });
    wu.addInteract(zone, .{ .kind = .shrine, .pos = .{ .x = 5.5, .y = 21.0 }, .label = "Kneel at the old shrine", .data = @intFromEnum(core.VerseId.psalm27_1) });
    wu.addInteract(zone, .{ .kind = .crypt_stairs, .pos = .{ .x = 22, .y = 4.5 }, .label = "Descend into the crypt" });
    if (!progress.chest_manor) {
        wu.addInteract(zone, .{ .kind = .chest, .pos = .{ .x = 39.5, .y = 30.7 }, .label = "Open the Morvane chest", .data = 2 });
    }

    // Enemies.
    wu.addEnemy(zone, .{ .kind = .guard, .pos = .{ .x = 18, .y = 30 }, .level = 5 });
    wu.addEnemy(zone, .{ .kind = .guard, .pos = .{ .x = 26, .y = 30 }, .level = 5 });
    wu.addEnemy(zone, .{ .kind = .cultist, .pos = .{ .x = 16, .y = 21 }, .level = 5 });
    wu.addEnemy(zone, .{ .kind = .cultist, .pos = .{ .x = 28, .y = 21 }, .level = 5 });
    wu.addEnemy(zone, .{ .kind = .hound, .pos = .{ .x = 30, .y = 17 }, .level = 5 });
    wu.addEnemy(zone, .{ .kind = .hound, .pos = .{ .x = 35, .y = 14 }, .level = 5 });
    wu.addEnemy(zone, .{ .kind = .cultist, .pos = .{ .x = 35, .y = 9.5 }, .level = 6 });
    wu.addEnemy(zone, .{ .kind = .cultist, .pos = .{ .x = 39, .y = 12.0 }, .level = 6 });
    wu.addEnemy(zone, .{ .kind = .brute, .pos = .{ .x = 22, .y = 20 }, .level = 6 });
    wu.addEnemy(zone, .{ .kind = .wraith, .pos = .{ .x = 22, .y = 10.0 }, .level = 6 });
    wu.addEnemy(zone, .{ .kind = .darius, .pos = .{ .x = 22, .y = 12.0 }, .level = 7, .dormant = true, .boss = true });
    wu.addTrigger(zone, .{ .rect = .{ .x = 14, .y = 17, .w = 16, .h = 6 }, .scene = .darius_intro, .once = true });

    if (progress.amara_rescued) {
        var i: usize = 0;
        while (i < zone.interact_count) : (i += 1) {
            if (zone.interactables[i].kind == .talk_amara) zone.interactables[i].active = false;
        }
    }
    if (progress.darius_defeated) {
        var i: usize = 0;
        while (i < zone.enemy_count) : (i += 1) {
            if (zone.enemies[i].kind == .darius) zone.enemies[i].active = false;
        }
        var t: usize = 0;
        while (t < zone.trigger_count) : (t += 1) {
            if (zone.triggers[t].scene == .darius_intro) zone.triggers[t].active = false;
        }
    }
}

pub fn buildSanctum(zone: *core.Zone, progress: *const core.Progress) void {
    wu.reset(zone, .sanctum, "The Sanctum Below", "Act III — The Pale Crown", 34, 32, .{ .x = 17, .y = 29 });
    zone.music = .sanctum;
    zone.ambient = core.rgba(140, 74, 82, 255);
    zone.ambient_alpha = 66;
    zone.fog = 0.42;
    zone.weather = 0.22;
    zone.glow_color = core.rgba(200, 54, 54, 255);

    wu.fillRect(zone, 2, 2, 31, 30, .stone);
    wu.fillRect(zone, 8, 4, 25, 25, .blood);
    wu.fillCircle(zone, 17, 13, 8, .stone);
    wu.fillRect(zone, 3, 26, 30, 31, .stone);
    // Chasm edges.
    var x: i32 = 0;
    while (x < 34) : (x += 1) {
        zone.setTile(x, 0, .void);
        zone.setTile(x, 1, .void);
        zone.setTile(x, 31, .void);
    }
    var y: i32 = 0;
    while (y < 32) : (y += 1) {
        zone.setTile(0, y, .void);
        zone.setTile(1, y, .void);
        zone.setTile(32, y, .void);
        zone.setTile(33, y, .void);
    }

    // Rune circle and altar.
    wu.addProp(zone, .{ .kind = .blood_rune, .pos = .{ .x = 17, .y = 12 }, .half = .{ .x = 4.5, .y = 4.5 }, .height = 0.1, .flat = true });
    wu.addProp(zone, .{ .kind = .altar, .pos = .{ .x = 17, .y = 5.2 }, .half = .{ .x = 1.4, .y = 0.7 }, .height = 1.0, .solid = true });
    wu.addProp(zone, .{ .kind = .coffin, .pos = .{ .x = 17, .y = 3.8 }, .half = .{ .x = 0.8, .y = 0.4 }, .height = 0.8, .solid = true });
    wu.addProp(zone, .{ .kind = .candle, .pos = .{ .x = 14, .y = 5.0 }, .half = .{ .x = 0.1, .y = 0.1 }, .height = 0.3 });
    wu.addProp(zone, .{ .kind = .candle, .pos = .{ .x = 20, .y = 5.0 }, .half = .{ .x = 0.1, .y = 0.1 }, .height = 0.3 });

    // Pillars and braziers.
    const pillars = [_]Vec2{ .{ .x = 8, .y = 9 }, .{ .x = 26, .y = 9 }, .{ .x = 8, .y = 20 }, .{ .x = 26, .y = 20 }, .{ .x = 12, .y = 26 }, .{ .x = 22, .y = 26 } };
    for (pillars) |p| {
        wu.addProp(zone, .{ .kind = .pillar, .pos = p, .half = .{ .x = 0.55, .y = 0.55 }, .height = 3.4, .solid = true });
    }
    const braziers = [_]Vec2{ .{ .x = 6, .y = 14 }, .{ .x = 28, .y = 14 }, .{ .x = 11, .y = 23 }, .{ .x = 23, .y = 23 } };
    for (braziers) |p| {
        wu.addProp(zone, .{ .kind = .brazier, .pos = p, .half = .{ .x = 0.4, .y = 0.4 }, .height = 1.0 });
    }
    wu.addProp(zone, .{ .kind = .bones, .pos = .{ .x = 13, .y = 16 }, .half = .{ .x = 0.3, .y = 0.3 }, .height = 0.2 });
    wu.addProp(zone, .{ .kind = .bones, .pos = .{ .x = 21, .y = 18 }, .half = .{ .x = 0.3, .y = 0.3 }, .height = 0.2 });
    wu.addProp(zone, .{ .kind = .coffin, .pos = .{ .x = 5, .y = 7 }, .half = .{ .x = 0.5, .y = 0.4 }, .height = 0.7, .solid = true });
    wu.addProp(zone, .{ .kind = .coffin, .pos = .{ .x = 29, .y = 7 }, .half = .{ .x = 0.5, .y = 0.4 }, .height = 0.7, .solid = true });
    wu.addProp(zone, .{ .kind = .campfire, .pos = .{ .x = 17, .y = 28.0 }, .half = .{ .x = 0.6, .y = 0.6 }, .height = 0.5 });
    wu.addProp(zone, .{ .kind = .banner, .pos = .{ .x = 10, .y = 5.5 }, .half = .{ .x = 0.3, .y = 0.2 }, .height = 1.4, .tint = core.rgba(96, 26, 37, 255) });
    wu.addProp(zone, .{ .kind = .banner, .pos = .{ .x = 24, .y = 5.5 }, .half = .{ .x = 0.3, .y = 0.2 }, .height = 1.4, .tint = core.rgba(96, 26, 37, 255) });

    wu.addInteract(zone, .{ .kind = .campfire, .pos = .{ .x = 17, .y = 29.0 }, .label = "A moment of prayer" });
    wu.addInteract(zone, .{ .kind = .shrine, .pos = .{ .x = 5.5, .y = 28.0 }, .label = "A forgotten altar", .data = @intFromEnum(core.VerseId.psalm46_10) });

    // Amara stays near the entrance while Eliab advances.
    wu.addNpc(zone, .{ .char = .amara, .speaker = .amara, .name = "Princess Amara", .pos = .{ .x = 20.5, .y = 28.0 }, .facing = .{ .x = -1, .y = 0 } });

    // Cultists.
    wu.addEnemy(zone, .{ .kind = .cultist, .pos = .{ .x = 11, .y = 17 }, .level = 7 });
    wu.addEnemy(zone, .{ .kind = .cultist, .pos = .{ .x = 23, .y = 17 }, .level = 7 });
    wu.addEnemy(zone, .{ .kind = .cultist, .pos = .{ .x = 9, .y = 23 }, .level = 7 });
    wu.addEnemy(zone, .{ .kind = .cultist, .pos = .{ .x = 25, .y = 23 }, .level = 7 });
    wu.addEnemy(zone, .{ .kind = .wraith, .pos = .{ .x = 17, .y = 22 }, .level = 8 });
    wu.addEnemy(zone, .{ .kind = .brute, .pos = .{ .x = 12, .y = 12 }, .level = 8 });
    wu.addEnemy(zone, .{ .kind = .brute, .pos = .{ .x = 22, .y = 12 }, .level = 8 });
    wu.addEnemy(zone, .{ .kind = .morvane, .pos = .{ .x = 17, .y = 8.0 }, .level = 9, .dormant = true, .boss = true });
    wu.addTrigger(zone, .{ .rect = .{ .x = 10, .y = 17, .w = 14, .h = 5 }, .scene = .morvane_intro, .once = true });

    if (progress.morvane_defeated) {
        var i: usize = 0;
        while (i < zone.enemy_count) : (i += 1) zone.enemies[i].active = false;
        zone.trigger_count = 0;
    }
}
