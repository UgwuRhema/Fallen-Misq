const std = @import("std");
const rl = @import("rl.zig").c;
const core = @import("core.zig");
const draw = @import("draw.zig");
const audio = @import("audio.zig");
const game_mod = @import("game.zig");

const VIRTUAL_W: f32 = core.VIRTUAL_W;
const VIRTUAL_H: f32 = core.VIRTUAL_H;

fn usage() void {
    std.debug.print(
        \\Fallen-Misq: The Song of Eliab
        \\
        \\Usage: fallen-misq [options]
        \\  --autostart          Begin a new journey immediately.
        \\  --zone=<name>        Start in a zone: estate, ashwood, keep, capital, manor, sanctum.
        \\  --scene=<name>       Jump directly to a story scene (debug aid).
        \\  --boss=<kind>        Wake a dormant boss (vane, darius, morvane).
        \\  --auto-advance       Auto-advance dialogue, verses, and upgrades.
        \\  --smoke              Render a short run and exit.
        \\  --frames=<n>         Frame count for smoke runs (default 90).
        \\  --shot=<path.png>    Save a screenshot, then exit.
        \\  --no-audio           Skip audio device initialization.
        \\  --help               Show this message.
        \\
    , .{});
}

fn parseU32(s: []const u8, fallback: u32) u32 {
    return std.fmt.parseInt(u32, s, 10) catch fallback;
}

fn setupDebugZone(game: *game_mod.Game, id: core.ZoneId) void {
    game.startNewGame();
    game.progress.bible = true;
    game.progress.chores = 3;
    game.progress.night = true;
    switch (id) {
        .estate => {
            game.progress.stage = .prologue_night;
        },
        .ashwood => {
            game.progress.stage = .act1_ashwood;
            game.progress.anselm_met = true;
        },
        .keep => {
            game.progress.stage = .act1_keep;
            game.progress.anselm_met = true;
            game.progress.captain_dead = true;
            game.player.level = 4;
            game.player.max_hp = 148;
            game.player.damage = 24;
            game.player.faith = 4;
            game.player.max_faith = 4;
        },
        .capital => {
            game.progress.stage = .act2_capital;
            game.progress.vane_defeated = true;
            game.progress.twist = true;
            game.progress.capital_arrived = true;
            game.player.level = 6;
            game.player.max_hp = 196;
            game.player.damage = 29;
            game.player.faith = 5;
            game.player.max_faith = 5;
        },
        .manor => {
            game.progress.stage = .act2_manor;
            game.progress.vane_defeated = true;
            game.progress.twist = true;
            game.progress.capital_arrived = true;
            game.progress.lys_met = true;
            game.player.level = 8;
            game.player.max_hp = 236;
            game.player.damage = 34;
            game.player.faith = 5;
            game.player.max_faith = 5;
        },
        .sanctum => {
            game.progress.stage = .act3_sanctum;
            game.progress.vane_defeated = true;
            game.progress.twist = true;
            game.progress.capital_arrived = true;
            game.progress.lys_met = true;
            game.progress.amara_rescued = true;
            game.progress.darius_defeated = true;
            game.player.level = 10;
            game.player.max_hp = 286;
            game.player.damage = 41;
            game.player.faith = 6;
            game.player.max_faith = 6;
        },
    }
    game.player.hp = game.player.max_hp;
    game.enterZone(id, null, false);
    game.mode = .playing;
    game.showWhisper("'Thy word is a lamp unto my feet, and a light unto my path.' — Psalm 119:105");
}

pub fn main() !void {
    const allocator = std.heap.page_allocator;
    const args = try std.process.argsAlloc(allocator);
    defer std.process.argsFree(allocator, args);

    var smoke = false;
    var autostart = false;
    var no_audio = false;
    var frames: u32 = 90;
    var zone_override: ?core.ZoneId = null;
    var scene_override: ?core.SceneId = null;
    var boss_override: ?core.EnemyKind = null;
    var auto_advance = false;
    var shot_buf: [1024:0]u8 = [_:0]u8{0} ** 1024;
    var shot: ?[:0]u8 = null;

    var i: usize = 1;
    while (i < args.len) : (i += 1) {
        const arg = args[i];
        if (std.mem.eql(u8, arg, "--help") or std.mem.eql(u8, arg, "-h")) {
            usage();
            return;
        } else if (std.mem.eql(u8, arg, "--smoke")) {
            smoke = true;
        } else if (std.mem.eql(u8, arg, "--autostart")) {
            autostart = true;
        } else if (std.mem.eql(u8, arg, "--no-audio")) {
            no_audio = true;
        } else if (std.mem.startsWith(u8, arg, "--frames=")) {
            frames = parseU32(arg[9..], frames);
        } else if (std.mem.eql(u8, arg, "--frames") and i + 1 < args.len) {
            i += 1;
            frames = parseU32(args[i], frames);
        } else if (std.mem.startsWith(u8, arg, "--zone=")) {
            zone_override = std.meta.stringToEnum(core.ZoneId, arg[7..]);
            if (zone_override == null) std.debug.print("unknown zone: {s}\n", .{arg[7..]});
        } else if (std.mem.eql(u8, arg, "--zone") and i + 1 < args.len) {
            i += 1;
            zone_override = std.meta.stringToEnum(core.ZoneId, args[i]);
        } else if (std.mem.startsWith(u8, arg, "--scene=")) {
            scene_override = std.meta.stringToEnum(core.SceneId, arg[8..]);
            if (scene_override == null) std.debug.print("unknown scene: {s}\n", .{arg[8..]});
        } else if (std.mem.eql(u8, arg, "--scene") and i + 1 < args.len) {
            i += 1;
            scene_override = std.meta.stringToEnum(core.SceneId, args[i]);
        } else if (std.mem.eql(u8, arg, "--auto-advance")) {
            auto_advance = true;
        } else if (std.mem.startsWith(u8, arg, "--boss=")) {
            boss_override = std.meta.stringToEnum(core.EnemyKind, arg[7..]);
            if (boss_override == null) std.debug.print("unknown boss: {s}\n", .{arg[7..]});
        } else if (std.mem.startsWith(u8, arg, "--shot=")) {
            shot = std.fmt.bufPrintZ(&shot_buf, "{s}", .{arg[7..]}) catch null;
            smoke = true;
        } else if (std.mem.eql(u8, arg, "--shot") and i + 1 < args.len) {
            i += 1;
            shot = std.fmt.bufPrintZ(&shot_buf, "{s}", .{args[i]}) catch null;
            smoke = true;
        } else if (std.mem.startsWith(u8, arg, "--")) {
            std.debug.print("unknown option: {s}\n", .{arg});
        }
    }

    rl.SetConfigFlags(rl.FLAG_WINDOW_RESIZABLE | rl.FLAG_VSYNC_HINT | rl.FLAG_MSAA_4X_HINT);
    rl.InitWindow(1280, 720, "Fallen-Misq: The Song of Eliab");
    if (!rl.IsWindowReady()) {
        std.debug.print("failed to initialize window\n", .{});
        return error.WindowInitFailed;
    }
    defer rl.CloseWindow();
    rl.SetExitKey(0);
    rl.SetTargetFPS(60);
    rl.SetWindowMinSize(960, 540);

    var art = draw.Art.init();
    defer art.deinit();

    var aud = if (no_audio) audio.Audio{ .allocator = allocator } else audio.Audio.init(allocator);
    defer aud.deinit();

    const target = rl.LoadRenderTexture(@intFromFloat(VIRTUAL_W), @intFromFloat(VIRTUAL_H));
    if (target.id == 0) {
        std.debug.print("failed to create render target\n", .{});
        return error.RenderTargetFailed;
    }
    defer rl.UnloadRenderTexture(target);
    rl.SetTextureFilter(target.texture, rl.TEXTURE_FILTER_BILINEAR);

    var game = game_mod.Game.init(allocator, &art, &aud);
    defer game.deinit();

    if (zone_override) |zid| {
        setupDebugZone(&game, zid);
    } else if (autostart) {
        game.startNewGame();
    }
    if (scene_override) |sid| {
        game.startScene(sid);
    }
    if (boss_override) |kind| {
        game.activateBoss(kind);
    }
    game.debug_auto_advance = auto_advance;

    const capture_frame: u32 = if (frames > 6) frames - 6 else frames;
    var frame: u32 = 0;
    var captured = false;
    while (!rl.WindowShouldClose() and !game.quit) {
        const raw_dt = rl.GetFrameTime();
        const dt = core.clamp(raw_dt, 0, 0.05);

        const sw: f32 = @floatFromInt(rl.GetScreenWidth());
        const sh: f32 = @floatFromInt(rl.GetScreenHeight());
        const scale = @min(sw / VIRTUAL_W, sh / VIRTUAL_H);
        const dw = VIRTUAL_W * scale;
        const dh = VIRTUAL_H * scale;
        const dx = (sw - dw) * 0.5;
        const dy = (sh - dh) * 0.5;
        const mp = rl.GetMousePosition();
        const mouse = core.Vec2{
            .x = core.clamp((mp.x - dx) / scale, 0, VIRTUAL_W),
            .y = core.clamp((mp.y - dy) / scale, 0, VIRTUAL_H),
        };

        game.update(dt, mouse);

        rl.BeginTextureMode(target);
        rl.ClearBackground(core.rgba(7, 8, 13, 255));
        game.render();
        rl.EndTextureMode();

        rl.BeginDrawing();
        rl.ClearBackground(rl.BLACK);
        const src = rl.Rectangle{ .x = 0, .y = 0, .width = @floatFromInt(target.texture.width), .height = -@as(f32, @floatFromInt(target.texture.height)) };
        const dst = rl.Rectangle{ .x = dx, .y = dy, .width = dw, .height = dh };
        rl.DrawTexturePro(target.texture, src, dst, .{ .x = 0, .y = 0 }, 0, rl.WHITE);
        rl.EndDrawing();

        frame += 1;
        if (shot) |path| {
            if (!captured and frame >= capture_frame) {
                rl.TakeScreenshot(path.ptr);
                captured = true;
                std.debug.print("saved screenshot: {s}\n", .{path});
            }
        }
        if (smoke and frame >= frames) break;
        if (shot != null and captured and frame >= capture_frame + 1) break;
    }

    if (smoke) {
        var active_boss: ?core.EnemyKind = null;
        var ei: usize = 0;
        while (ei < game.zone.enemy_count) : (ei += 1) {
            const e = game.zone.enemies[ei];
            if (e.active and e.boss and e.state != .dead) active_boss = e.kind;
        }
        if (active_boss) |kind| {
            std.debug.print("smoke run complete: {d} frames, mode={s}, zone={s}, boss={s}\n", .{ frame, @tagName(game.mode), @tagName(game.zone.id), @tagName(kind) });
        } else {
            std.debug.print("smoke run complete: {d} frames, mode={s}, zone={s}, boss=none\n", .{ frame, @tagName(game.mode), @tagName(game.zone.id) });
        }
    }
}
