const std = @import("std");
const core = @import("core.zig");
const wu = @import("world_util.zig");

const Vec2 = core.Vec2;

pub fn buildEstate(zone: *core.Zone, progress: *const core.Progress) void {
    wu.reset(zone, .estate, "Vane's Hold", "Prologue — The House of Vane", 36, 30, .{ .x = 7, .y = 11 });
    zone.music = .estate;
    zone.ambient = core.rgba(255, 188, 130, 255);
    zone.ambient_alpha = 18;
    zone.fog = 0.08;

    // Courtyard and paths.
    wu.fillRect(zone, 12, 10, 32, 27, .dirt);
    wu.fillRect(zone, 16, 10, 18, 27, .path);
    wu.fillRect(zone, 18, 10, 28, 11, .path);
    wu.fillCircle(zone, 17, 15, 2, .stone);
    wu.fillCircle(zone, 7, 21, 3, .dirt);
    wu.fillCircle(zone, 7, 10, 2, .dirt);

    // Manor.
    wu.addProp(zone, .{ .kind = .manor, .pos = .{ .x = 28, .y = 6.5 }, .half = .{ .x = 5.0, .y = 3.2 }, .height = 3.8, .solid = true, .glow = if (progress.night) 1 else 0 });
    wu.addProp(zone, .{ .kind = .tower, .pos = .{ .x = 22.5, .y = 7.2 }, .half = .{ .x = 1.4, .y = 1.4 }, .height = 4.8, .solid = true });
    wu.addProp(zone, .{ .kind = .tower, .pos = .{ .x = 33.5, .y = 7.2 }, .half = .{ .x = 1.4, .y = 1.4 }, .height = 4.8, .solid = true });
    wu.addProp(zone, .{ .kind = .door, .pos = .{ .x = 28, .y = 9.8 }, .half = .{ .x = 0.6, .y = 0.2 }, .height = 1.4 });
    // Slave quarters.
    wu.addProp(zone, .{ .kind = .hut, .pos = .{ .x = 6.5, .y = 5.5 }, .half = .{ .x = 2.4, .y = 1.9 }, .height = 2.2, .solid = true, .glow = if (progress.night) 1 else 0 });
    wu.addProp(zone, .{ .kind = .bed, .pos = .{ .x = 7, .y = 9.0 }, .half = .{ .x = 1.0, .y = 0.55 }, .height = 0.8, .solid = true });
    wu.addProp(zone, .{ .kind = .crate, .pos = .{ .x = 4.0, .y = 8.4 }, .half = .{ .x = 0.45, .y = 0.45 }, .height = 0.7, .solid = true });
    wu.addProp(zone, .{ .kind = .barrel, .pos = .{ .x = 10.2, .y = 6.4 }, .half = .{ .x = 0.38, .y = 0.38 }, .height = 0.9, .solid = true });
    // Stable and yard.
    wu.addProp(zone, .{ .kind = .stable, .pos = .{ .x = 7, .y = 21 }, .half = .{ .x = 3.4, .y = 2.1 }, .height = 2.2, .solid = false });
    wu.addProp(zone, .{ .kind = .hay, .pos = .{ .x = 4.2, .y = 23.5 }, .half = .{ .x = 0.8, .y = 0.6 }, .height = 0.7, .solid = true });
    wu.addProp(zone, .{ .kind = .cart, .pos = .{ .x = 11.5, .y = 23 }, .half = .{ .x = 1.1, .y = 0.7 }, .height = 0.9, .solid = true });
    wu.addProp(zone, .{ .kind = .barrel, .pos = .{ .x = 9.4, .y = 24.2 }, .half = .{ .x = 0.38, .y = 0.38 }, .height = 0.9, .solid = true });
    wu.addProp(zone, .{ .kind = .well, .pos = .{ .x = 17, .y = 15 }, .half = .{ .x = 0.8, .y = 0.8 }, .height = 1.8, .solid = true, .circle = true });
    wu.addProp(zone, .{ .kind = .woodpile, .pos = .{ .x = 12.5, .y = 8.5 }, .half = .{ .x = 0.7, .y = 0.45 }, .height = 0.7, .solid = true });
    wu.addProp(zone, .{ .kind = .table, .pos = .{ .x = 15, .y = 24 }, .half = .{ .x = 0.7, .y = 0.45 }, .height = 0.8, .solid = true });
    wu.addProp(zone, .{ .kind = .crate, .pos = .{ .x = 24, .y = 14 }, .half = .{ .x = 0.45, .y = 0.45 }, .height = 0.7, .solid = true });
    wu.addProp(zone, .{ .kind = .barrel, .pos = .{ .x = 25.5, .y = 13.2 }, .half = .{ .x = 0.38, .y = 0.38 }, .height = 0.9, .solid = true });
    wu.addProp(zone, .{ .kind = .shrub, .pos = .{ .x = 20.5, .y = 12.4 }, .half = .{ .x = 0.55, .y = 0.45 }, .height = 0.5, .solid = false });
    wu.addProp(zone, .{ .kind = .shrub, .pos = .{ .x = 13.5, .y = 16.5 }, .half = .{ .x = 0.55, .y = 0.45 }, .height = 0.5, .solid = false });

    // Gate and fence.
    wu.addProp(zone, .{ .kind = .gate, .pos = .{ .x = 18, .y = 28.3 }, .half = .{ .x = 2.1, .y = 0.35 }, .height = 2.2 });
    var fx: f32 = 2.5;
    while (fx < 16) : (fx += 4.2) {
        wu.addProp(zone, .{ .kind = .fence, .pos = .{ .x = fx, .y = 28.7 }, .half = .{ .x = 2.0, .y = 0.15 }, .height = 1.1, .solid = true });
        wu.addProp(zone, .{ .kind = .fence, .pos = .{ .x = fx + 19.5, .y = 28.7 }, .half = .{ .x = 2.0, .y = 0.15 }, .height = 1.1, .solid = true });
    }
    fx = 3;
    while (fx < 29) : (fx += 4.0) {
        wu.addProp(zone, .{ .kind = .fence, .pos = .{ .x = 34.2, .y = fx }, .half = .{ .x = 0.15, .y = 1.9 }, .height = 1.1, .solid = true });
    }

    // Trees and rocks at the edges.
    var rng = core.Rng.init(0xE57A7E);
    wu.addTreeCluster(zone, &rng, 3, 15, 3, 5);
    wu.addTreeCluster(zone, &rng, 33, 25, 3, 5);
    wu.addTreeCluster(zone, &rng, 20, 2, 4, 4);
    wu.addTreeCluster(zone, &rng, 33, 15, 2, 3);
    wu.addProp(zone, .{ .kind = .rock, .pos = .{ .x = 30.5, .y = 20.5 }, .half = .{ .x = 0.6, .y = 0.5 }, .height = 0.6, .solid = true });
    wu.addProp(zone, .{ .kind = .tree_stump, .pos = .{ .x = 31, .y = 24 }, .half = .{ .x = 0.5, .y = 0.5 }, .height = 0.5, .solid = false });

    // People.
    wu.addNpc(zone, .{ .char = .mara, .speaker = .mara, .name = "Old Mara", .pos = .{ .x = 10.5, .y = 9.5 }, .facing = .{ .x = -1, .y = 0 } });
    wu.addNpc(zone, .{ .char = .grim, .speaker = .grim, .name = "Overseer Grim", .pos = .{ .x = 24, .y = 13 }, .facing = .{ .x = 0, .y = 1 } });

    // Interactions.
    wu.addInteract(zone, .{ .kind = .talk_mara, .pos = .{ .x = 10.5, .y = 9.5 }, .label = "Speak with Old Mara" });
    wu.addInteract(zone, .{ .kind = .talk_grim, .pos = .{ .x = 24, .y = 13 }, .label = "Speak with Overseer Grim" });
    wu.addInteract(zone, .{ .kind = .chore_well, .pos = .{ .x = 17, .y = 16.2 }, .label = "Draw water" });
    wu.addInteract(zone, .{ .kind = .chore_wood, .pos = .{ .x = 12.5, .y = 9.4 }, .label = "Chop wood" });
    wu.addInteract(zone, .{ .kind = .chore_stable, .pos = .{ .x = 7, .y = 23.4 }, .label = "Muck the stable" });
    wu.addInteract(zone, .{ .kind = .bed, .pos = .{ .x = 7, .y = 10.0 }, .label = "Sleep in the slave quarters" });
    wu.addInteract(zone, .{ .kind = .gate_estate, .pos = .{ .x = 18, .y = 27.7 }, .label = "South gate" });

    // Guards, asleep until night.
    wu.addEnemy(zone, .{ .kind = .guard, .pos = .{ .x = 14, .y = 20 }, .level = 1, .dormant = true });
    wu.addEnemy(zone, .{ .kind = .guard, .pos = .{ .x = 21, .y = 19 }, .level = 1, .dormant = true });
    wu.addEnemy(zone, .{ .kind = .guard, .pos = .{ .x = 25, .y = 21 }, .level = 1, .dormant = true });

    if (progress.night or @intFromEnum(progress.stage) >= @intFromEnum(core.Stage.prologue_night)) {
        wu.setEstateNight(zone);
        if (!progress.guards_dead) {
            wu.activateDormantEnemies(zone, &.{.guard});
        }
    }
}

pub fn buildAshwood(zone: *core.Zone, progress: *const core.Progress) void {
    wu.reset(zone, .ashwood, "The Ashwood", "Act I — The Wilds", 50, 42, .{ .x = 25, .y = 39 });
    zone.music = .ashwood;
    zone.ambient = core.rgba(132, 164, 148, 255);
    zone.ambient_alpha = 26;
    zone.fog = 0.14;
    zone.weather = 0.35;

    var rng = core.Rng.init(0xA5A5F00D);
    // Dark grass patches.
    var i: usize = 0;
    while (i < 18) : (i += 1) {
        const cx = 4 + rng.int(42);
        const cy = 4 + rng.int(34);
        wu.fillCircle(zone, @intCast(cx), @intCast(cy), 1 + @as(i32, @intCast(rng.int(3))), .grass_dark);
    }
    // Paths.
    wu.pathLine(zone, .{ .x = 25, .y = 41 }, .{ .x = 25, .y = 29 }, .path, 1);
    wu.pathLine(zone, .{ .x = 25, .y = 29 }, .{ .x = 18, .y = 27 }, .path, 1);
    wu.pathLine(zone, .{ .x = 18, .y = 27 }, .{ .x = 11, .y = 17 }, .path, 1);
    wu.pathLine(zone, .{ .x = 18, .y = 27 }, .{ .x = 29, .y = 22 }, .path, 1);
    wu.pathLine(zone, .{ .x = 29, .y = 22 }, .{ .x = 39, .y = 18 }, .path, 1);
    wu.pathLine(zone, .{ .x = 25, .y = 29 }, .{ .x = 25, .y = 3 }, .path, 1);
    wu.fillCircle(zone, 18, 28, 3, .dirt);
    wu.fillCircle(zone, 38, 18, 4, .dirt);
    wu.fillCircle(zone, 9, 14, 4, .stone);
    wu.fillRect(zone, 6, 10, 13, 18, .stone);

    // Ruined chapel.
    wu.addProp(zone, .{ .kind = .ruin_wall, .pos = .{ .x = 7, .y = 10.5 }, .half = .{ .x = 2.2, .y = 0.25 }, .height = 1.8, .solid = true });
    wu.addProp(zone, .{ .kind = .ruin_wall, .pos = .{ .x = 12, .y = 11 }, .half = .{ .x = 1.4, .y = 0.25 }, .height = 1.2, .solid = true });
    wu.addProp(zone, .{ .kind = .ruin_wall, .pos = .{ .x = 6.2, .y = 14 }, .half = .{ .x = 0.25, .y = 2.8 }, .height = 1.5, .solid = true });
    wu.addProp(zone, .{ .kind = .ruin_wall, .pos = .{ .x = 13.5, .y = 14 }, .half = .{ .x = 0.25, .y = 3.2 }, .height = 1.0, .solid = true });
    wu.addProp(zone, .{ .kind = .pillar, .pos = .{ .x = 8, .y = 12 }, .half = .{ .x = 0.35, .y = 0.35 }, .height = 2.6, .solid = true });
    wu.addProp(zone, .{ .kind = .pillar, .pos = .{ .x = 11.5, .y = 12 }, .half = .{ .x = 0.35, .y = 0.35 }, .height = 2.6, .solid = true });
    wu.addProp(zone, .{ .kind = .altar, .pos = .{ .x = 9.7, .y = 10.2 }, .half = .{ .x = 0.9, .y = 0.45 }, .height = 0.8, .solid = true });
    wu.addProp(zone, .{ .kind = .candle, .pos = .{ .x = 8.6, .y = 10.4 }, .half = .{ .x = 0.1, .y = 0.1 }, .height = 0.3 });
    wu.addProp(zone, .{ .kind = .candle, .pos = .{ .x = 10.8, .y = 10.4 }, .half = .{ .x = 0.1, .y = 0.1 }, .height = 0.3 });
    wu.addProp(zone, .{ .kind = .pew, .pos = .{ .x = 9.5, .y = 15.5 }, .half = .{ .x = 1.0, .y = 0.35 }, .height = 0.7, .solid = true });
    wu.addProp(zone, .{ .kind = .gravestone, .pos = .{ .x = 5.2, .y = 17.8 }, .half = .{ .x = 0.4, .y = 0.3 }, .height = 0.8, .solid = true });
    wu.addProp(zone, .{ .kind = .gravestone, .pos = .{ .x = 12.8, .y = 18.6 }, .half = .{ .x = 0.4, .y = 0.3 }, .height = 0.8, .solid = true });
    wu.addProp(zone, .{ .kind = .gravestone, .pos = .{ .x = 7.2, .y = 19.3 }, .half = .{ .x = 0.4, .y = 0.3 }, .height = 0.8, .solid = true });
    wu.addProp(zone, .{ .kind = .bones, .pos = .{ .x = 11.2, .y = 17.2 }, .half = .{ .x = 0.3, .y = 0.3 }, .height = 0.2 });

    // Camp.
    wu.addProp(zone, .{ .kind = .campfire, .pos = .{ .x = 18, .y = 28 }, .half = .{ .x = 0.7, .y = 0.7 }, .height = 0.6, .solid = false });
    wu.addProp(zone, .{ .kind = .tent, .pos = .{ .x = 15.4, .y = 29.2 }, .half = .{ .x = 1.2, .y = 0.8 }, .height = 1.4, .solid = true });
    wu.addProp(zone, .{ .kind = .crate, .pos = .{ .x = 20.5, .y = 29.5 }, .half = .{ .x = 0.45, .y = 0.45 }, .height = 0.7, .solid = true });
    wu.addProp(zone, .{ .kind = .barrel, .pos = .{ .x = 20.8, .y = 27.6 }, .half = .{ .x = 0.38, .y = 0.38 }, .height = 0.9, .solid = true });
    wu.addProp(zone, .{ .kind = .table, .pos = .{ .x = 16.4, .y = 26.6 }, .half = .{ .x = 0.6, .y = 0.4 }, .height = 0.7, .solid = true });

    // Bandit camp.
    wu.addProp(zone, .{ .kind = .tent, .pos = .{ .x = 35.2, .y = 16.2 }, .half = .{ .x = 1.2, .y = 0.8 }, .height = 1.4, .solid = true });
    wu.addProp(zone, .{ .kind = .tent, .pos = .{ .x = 40.5, .y = 20.2 }, .half = .{ .x = 1.0, .y = 0.8 }, .height = 1.3, .solid = true });
    wu.addProp(zone, .{ .kind = .campfire, .pos = .{ .x = 38, .y = 18.5 }, .half = .{ .x = 0.7, .y = 0.7 }, .height = 0.6, .solid = false });
    wu.addProp(zone, .{ .kind = .crate, .pos = .{ .x = 41.5, .y = 16.4 }, .half = .{ .x = 0.45, .y = 0.45 }, .height = 0.7, .solid = true });
    wu.addProp(zone, .{ .kind = .barrel, .pos = .{ .x = 34.2, .y = 19.8 }, .half = .{ .x = 0.38, .y = 0.38 }, .height = 0.9, .solid = true });
    wu.addProp(zone, .{ .kind = .chest, .pos = .{ .x = 42.2, .y = 21.2 }, .half = .{ .x = 0.55, .y = 0.35 }, .height = 0.6, .solid = true });
    wu.addProp(zone, .{ .kind = .cart, .pos = .{ .x = 32.8, .y = 22.2 }, .half = .{ .x = 1.0, .y = 0.6 }, .height = 0.8, .solid = true });

    // Gate to the keep.
    wu.addProp(zone, .{ .kind = .gate, .pos = .{ .x = 25, .y = 2.4 }, .half = .{ .x = 2.0, .y = 0.35 }, .height = 2.3 });
    wu.addProp(zone, .{ .kind = .tower, .pos = .{ .x = 22.2, .y = 2.6 }, .half = .{ .x = 1.0, .y = 1.0 }, .height = 3.5, .solid = true });
    wu.addProp(zone, .{ .kind = .tower, .pos = .{ .x = 27.8, .y = 2.6 }, .half = .{ .x = 1.0, .y = 1.0 }, .height = 3.5, .solid = true });
    wu.addProp(zone, .{ .kind = .banner, .pos = .{ .x = 23.4, .y = 2.7 }, .half = .{ .x = 0.3, .y = 0.2 }, .height = 1.2, .tint = core.rgba(86, 43, 52, 255) });

    // Forest.
    wu.addForestBorder(zone, &rng);
    wu.addTreeCluster(zone, &rng, 7, 30, 6, 14);
    wu.addTreeCluster(zone, &rng, 43, 32, 6, 12);
    wu.addTreeCluster(zone, &rng, 44, 8, 5, 10);
    wu.addTreeCluster(zone, &rng, 6, 6, 5, 8);
    wu.addTreeCluster(zone, &rng, 29, 8, 5, 8);
    wu.addTreeCluster(zone, &rng, 33, 33, 4, 7);
    wu.addTreeCluster(zone, &rng, 14, 35, 4, 6);
    var k: usize = 0;
    while (k < 18) : (k += 1) {
        const x = 4 + rng.float() * 42;
        const y = 4 + rng.float() * 34;
        const t = zone.tileAt(@intFromFloat(x), @intFromFloat(y));
        if (t != .grass and t != .grass_dark) continue;
        switch (rng.int(4)) {
            0 => wu.addProp(zone, .{ .kind = .shrub, .pos = .{ .x = x, .y = y }, .half = .{ .x = 0.45, .y = 0.4 }, .height = 0.4 }),
            1 => wu.addProp(zone, .{ .kind = .rock, .pos = .{ .x = x, .y = y }, .half = .{ .x = 0.45, .y = 0.4 }, .height = 0.5, .solid = true }),
            2 => wu.addProp(zone, .{ .kind = .mushrooms, .pos = .{ .x = x, .y = y }, .half = .{ .x = 0.3, .y = 0.3 }, .height = 0.3 }),
            else => wu.addProp(zone, .{ .kind = .tree_stump, .pos = .{ .x = x, .y = y }, .half = .{ .x = 0.4, .y = 0.4 }, .height = 0.4 }),
        }
    }

    // People.
    wu.addNpc(zone, .{ .char = .anselm, .speaker = .anselm, .name = "Brother Anselm", .pos = .{ .x = 10.2, .y = 14.2 }, .facing = .{ .x = 0, .y = 1 } });

    // Interactions.
    wu.addInteract(zone, .{ .kind = .talk_anselm, .pos = .{ .x = 10.2, .y = 14.2 }, .label = "Speak with Brother Anselm" });
    wu.addInteract(zone, .{ .kind = .campfire, .pos = .{ .x = 18, .y = 29.2 }, .label = "Rest at the campfire" });
    wu.addInteract(zone, .{ .kind = .gate_keep, .pos = .{ .x = 25, .y = 3.5 }, .label = "North road to Vane's Keep" });
    wu.addInteract(zone, .{ .kind = .shrine, .pos = .{ .x = 6.4, .y = 13.5 }, .label = "Weathered shrine", .data = @intFromEnum(core.VerseId.isaiah41_10) });
    if (!progress.chest_ashwood) {
        wu.addInteract(zone, .{ .kind = .chest, .pos = .{ .x = 42.2, .y = 22.0 }, .label = "Open the bandit chest", .data = 1 });
    }

    // Enemies.
    wu.addEnemy(zone, .{ .kind = .hound, .pos = .{ .x = 29, .y = 34 }, .level = 2 });
    wu.addEnemy(zone, .{ .kind = .hound, .pos = .{ .x = 22, .y = 23 }, .level = 2 });
    wu.addEnemy(zone, .{ .kind = .hound, .pos = .{ .x = 14, .y = 31 }, .level = 2 });
    wu.addEnemy(zone, .{ .kind = .wraith, .pos = .{ .x = 7.5, .y = 8.5 }, .level = 3 });
    if (!progress.captain_dead and @intFromEnum(progress.stage) < @intFromEnum(core.Stage.act1_keep)) {
        wu.addEnemy(zone, .{ .kind = .bandit, .pos = .{ .x = 34.5, .y = 20.5 }, .level = 2 });
        wu.addEnemy(zone, .{ .kind = .bandit, .pos = .{ .x = 37.5, .y = 15.2 }, .level = 3 });
        wu.addEnemy(zone, .{ .kind = .bandit, .pos = .{ .x = 40.5, .y = 18.5 }, .level = 3 });
        wu.addEnemy(zone, .{ .kind = .archer, .pos = .{ .x = 43.0, .y = 16.5 }, .level = 3 });
        wu.addEnemy(zone, .{ .kind = .captain, .pos = .{ .x = 38.8, .y = 18.0 }, .level = 4, .boss = true });
    }
}
