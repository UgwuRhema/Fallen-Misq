const std = @import("std");
const core = @import("core.zig");
const rl = @import("rl.zig").c;
const iso = @import("iso.zig");
const draw = @import("draw.zig");
const gfx = @import("draw.zig");
const chars = @import("chars.zig");
const props = @import("props.zig");
const story = @import("story.zig");
const audio = @import("audio.zig");
const world = @import("world.zig");
const wu = @import("world_util.zig");

const Vec2 = core.Vec2;
const Rect = core.Rect;
const Color = core.Color;
const GameMode = core.GameMode;

const SAVE_PATH = "fallen-misq.save";
const SAVE_MAGIC: u32 = 0x464D4951;
const SAVE_VERSION: u32 = 1;
const CENTER = Vec2{ .x = core.VIRTUAL_W * 0.5, .y = core.VIRTUAL_H * 0.5 };

const SaveFile = struct {
    magic: u32 = SAVE_MAGIC,
    version: u32 = SAVE_VERSION,
    data: core.SaveData = .{},
};

const Transition = struct {
    active: bool = false,
    out: bool = true,
    t: f32 = 0,
    zone: core.ZoneId = .estate,
    spawn: Vec2 = .{},
    has_spawn: bool = false,
};

const Upgrade = enum(u8) {
    blade,
    vitality,
    lightfoot,
    faith,
    mercy,
    disciple,
};

const UPGRADE_COUNT = @typeInfo(Upgrade).@"enum".fields.len;

fn upgradeName(u: Upgrade) []const u8 {
    return switch (u) {
        .blade => "Iron Edge",
        .vitality => "Shepherd's Vigor",
        .lightfoot => "Lightfoot",
        .faith => "Deep Faith",
        .mercy => "Mercy's Echo",
        .disciple => "Disciple's Mind",
    };
}

fn upgradeDesc(u: Upgrade) []const u8 {
    return switch (u) {
        .blade => "+4 sword damage.",
        .vitality => "+25 maximum health and mend 35.",
        .lightfoot => "+0.30 movement speed.",
        .faith => "+1 maximum faith, restored.",
        .mercy => "Heal for 8% of sword damage dealt.",
        .disciple => "Gain 15% more experience.",
    };
}

fn upgradeColor(u: Upgrade) Color {
    return switch (u) {
        .blade => core.rgba(206, 174, 108, 255),
        .vitality => core.rgba(184, 74, 72, 255),
        .lightfoot => core.rgba(118, 176, 142, 255),
        .faith => core.rgba(214, 198, 132, 255),
        .mercy => core.rgba(158, 130, 190, 255),
        .disciple => core.rgba(120, 154, 196, 255),
    };
}

const ItemKind = enum(u8) { prop, npc, enemy, player };

const RenderItem = struct {
    depth: f32,
    kind: ItemKind,
    index: u16,
};

const ShopItem = struct {
    name: []const u8,
    desc: []const u8,
    price: i32,
};

const shop_items = [_]ShopItem{
    .{ .name = "Healing Draught", .desc = "Adds one potion. E to drink.", .price = 15 },
    .{ .name = "Traveler's Bread", .desc = "Restores 35 health now.", .price = 10 },
    .{ .name = "Whetstone", .desc = "Permanently +2 sword damage.", .price = 35 },
    .{ .name = "Vigil Oil", .desc = "Restores all faith.", .price = 20 },
    .{ .name = "Pilgrim's Cord", .desc = "+10 maximum health.", .price = 45 },
};

fn renderLessThan(_: void, a: RenderItem, b: RenderItem) bool {
    if (a.depth == b.depth) return @intFromEnum(a.kind) < @intFromEnum(b.kind);
    return a.depth < b.depth;
}

fn tileBaseColor(t: core.Tile) Color {
    return switch (t) {
        .grass => core.rgba(73, 101, 59, 255),
        .grass_dark => core.rgba(56, 83, 48, 255),
        .dirt => core.rgba(104, 83, 58, 255),
        .path => core.rgba(139, 120, 88, 255),
        .stone => core.rgba(101, 101, 104, 255),
        .cobble => core.rgba(87, 89, 95, 255),
        .marble => core.rgba(170, 164, 152, 255),
        .carpet => core.rgba(104, 34, 39, 255),
        .water => core.rgba(46, 80, 108, 255),
        .wood => core.rgba(101, 72, 47, 255),
        .blood => core.rgba(82, 20, 25, 255),
        .sand => core.rgba(154, 136, 98, 255),
        .hedge => core.rgba(45, 72, 41, 255),
        .void => core.rgba(0, 0, 0, 0),
    };
}

fn interactLabel(kind: core.InteractKind) []const u8 {
    return switch (kind) {
        .none => "",
        .talk_mara => "Speak with Mara",
        .talk_grim => "Speak with Grim",
        .chore_well => "Draw water",
        .chore_wood => "Chop wood",
        .chore_stable => "Muck the stable",
        .bed => "Sleep",
        .gate_estate => "Open the gate",
        .campfire => "Rest at the fire",
        .talk_anselm => "Speak with Anselm",
        .gate_keep => "Enter the keep",
        .talk_lys => "Speak with Lys",
        .merchant => "Trade",
        .shrine => "Pray at the shrine",
        .talk_crier => "Hear the crier",
        .beggar => "Give alms",
        .cathedral => "Pray in the cathedral",
        .manor_gate => "Enter the manor",
        .talk_amara => "Speak with Amara",
        .crypt_stairs => "Descend the stair",
        .chest => "Open the chest",
        .talk_priest => "Speak with the priest",
        .sign => "Read the sign",
    };
}

fn objectiveFor(p: *const core.Progress) []const u8 {
    return switch (p.stage) {
        .prologue_wake => "Wake. Read. Begin the day.",
        .prologue_work => if (p.chores >= 3) "Sleep in the slave quarters." else "Finish the chores: the well, the woodpile, the stable.",
        .prologue_bed => "Sleep in the slave quarters.",
        .prologue_night => "Escape through the estate gate.",
        .act1_ashwood => "Flee into the Ashwood. Find the north road.",
        .act1_bandits => "Clear the north road of bandits.",
        .act1_keep => "Enter Vane's Keep and find the master.",
        .act1_vane => "Face Kael Vane in the courtyard.",
        .act2_capital => "Reach Lorn and learn where Amara is held.",
        .act2_manor => "Enter Morvane Manor by the servant gate.",
        .act2_rescue => "Find Princess Amara in the east wing.",
        .act2_escape => "Defeat Darius and reach the crypt stair.",
        .act3_sanctum => "Descend into the Sanctum. Stop the Pale Crown.",
        .ending => "Climb into the morning.",
        .complete => "The road east is open.",
    };
}

fn stageName(s: core.Stage) []const u8 {
    return switch (s) {
        .prologue_wake, .prologue_work, .prologue_bed => "Prologue — The House of Vane",
        .prologue_night => "Prologue — Night",
        .act1_ashwood, .act1_bandits => "Act I — The Wilds",
        .act1_keep, .act1_vane => "Act I — The Master",
        .act2_capital, .act2_manor, .act2_rescue, .act2_escape => "Act II — The Gilded City",
        .act3_sanctum => "Act III — The Pale Crown",
        .ending, .complete => "Epilogue — The Road East",
    };
}

fn drawUpgradeIcon(u: Upgrade, c: Vec2, s: f32, color: Color) void {
    const p = struct {
        fn at(center: Vec2, scale: f32, x: f32, y: f32) rl.Vector2 {
            return .{ .x = center.x + x * scale, .y = center.y + y * scale };
        }
    };
    switch (u) {
        .blade => {
            rl.DrawLineEx(p.at(c, s, -20, 26), p.at(c, s, 16, -28), 5.0 * s, core.rgba(20, 16, 14, 220));
            rl.DrawLineEx(p.at(c, s, -20, 26), p.at(c, s, 16, -28), 3.0 * s, color);
            rl.DrawLineEx(p.at(c, s, 2, -2), p.at(c, s, 22, 8), 3.0 * s, core.rgba(226, 210, 176, 255));
            rl.DrawCircleV(p.at(c, s, 16, -28), 2.4 * s, core.rgba(255, 248, 222, 255));
        },
        .vitality => {
            rl.DrawCircleV(p.at(c, s, -9, -5), 12.0 * s, color);
            rl.DrawCircleV(p.at(c, s, 9, -5), 12.0 * s, color);
            rl.DrawTriangle(p.at(c, s, -20, -2), p.at(c, s, 20, -2), p.at(c, s, 0, 27), color);
            rl.DrawCircleV(p.at(c, s, -10, -9), 3.0 * s, core.rgba(255, 232, 220, 160));
        },
        .lightfoot => {
            rl.DrawLineEx(p.at(c, s, -24, -15), p.at(c, s, -4, 0), 4.0 * s, color);
            rl.DrawLineEx(p.at(c, s, -4, 0), p.at(c, s, -24, 15), 4.0 * s, color);
            rl.DrawLineEx(p.at(c, s, -4, -15), p.at(c, s, 16, 0), 4.0 * s, color);
            rl.DrawLineEx(p.at(c, s, 16, 0), p.at(c, s, -4, 15), 4.0 * s, color);
            rl.DrawLineEx(p.at(c, s, 20, -12), p.at(c, s, 28, -12), 2.0 * s, core.alpha(color, 140));
            rl.DrawLineEx(p.at(c, s, 20, 12), p.at(c, s, 30, 12), 2.0 * s, core.alpha(color, 120));
        },
        .faith => {
            rl.DrawTriangle(p.at(c, s, -13, 8), p.at(c, s, 13, 8), p.at(c, s, 0, -32), color);
            rl.DrawCircleV(p.at(c, s, 0, 8), 13.0 * s, color);
            rl.DrawTriangle(p.at(c, s, -7, 10), p.at(c, s, 7, 10), p.at(c, s, 0, -16), core.rgba(255, 244, 206, 230));
            rl.DrawCircleV(p.at(c, s, 0, 10), 6.0 * s, core.rgba(255, 244, 206, 230));
        },
        .mercy => {
            rl.DrawCircleV(p.at(c, s, 0, 8), 13.0 * s, color);
            rl.DrawTriangle(p.at(c, s, -12, 3), p.at(c, s, 12, 3), p.at(c, s, 0, -28), color);
            rl.DrawLineEx(p.at(c, s, 0, -2), p.at(c, s, 0, 17), 2.4 * s, core.rgba(255, 240, 220, 220));
            rl.DrawLineEx(p.at(c, s, -7, 6), p.at(c, s, 7, 6), 2.4 * s, core.rgba(255, 240, 220, 220));
        },
        .disciple => {
            const paper = core.mixColor(color, core.WHITE, 0.45);
            rl.DrawTriangle(p.at(c, s, -27, 20), p.at(c, s, -27, -14), p.at(c, s, -2, -4), core.rgba(20, 16, 14, 220));
            rl.DrawTriangle(p.at(c, s, 27, 20), p.at(c, s, 27, -14), p.at(c, s, 2, -4), core.rgba(20, 16, 14, 220));
            rl.DrawTriangle(p.at(c, s, -25, 17), p.at(c, s, -25, -10), p.at(c, s, -3, -1), paper);
            rl.DrawTriangle(p.at(c, s, 25, 17), p.at(c, s, 25, -10), p.at(c, s, 3, -1), paper);
            rl.DrawLineEx(p.at(c, s, 0, -2), p.at(c, s, 0, 21), 2.4 * s, color);
            rl.DrawLineEx(p.at(c, s, -19, 2), p.at(c, s, -8, 5), 1.2 * s, core.alpha(color, 150));
            rl.DrawLineEx(p.at(c, s, -19, 8), p.at(c, s, -8, 11), 1.2 * s, core.alpha(color, 150));
            rl.DrawLineEx(p.at(c, s, 19, 2), p.at(c, s, 8, 5), 1.2 * s, core.alpha(color, 150));
            rl.DrawLineEx(p.at(c, s, 19, 8), p.at(c, s, 8, 11), 1.2 * s, core.alpha(color, 150));
        },
    }
}

fn formatClock(buf: []u8, seconds: f32) []const u8 {
    const total: u32 = @intFromFloat(@max(0, seconds));
    const mins = total / 60;
    const secs = total % 60;
    return std.fmt.bufPrint(buf, "{d}:{d:0>2}", .{ mins, secs }) catch "0:00";
}

pub const Game = struct {
    allocator: std.mem.Allocator,
    art: *draw.Art,
    audio: *audio.Audio,
    zone: core.Zone = .{},
    player: core.Player = .{},
    progress: core.Progress = .{},
    mode: GameMode = .title,
    mode_return: GameMode = .title,
    cam: rl.Camera2D = .{
        .offset = .{ .x = core.VIRTUAL_W * 0.5, .y = core.VIRTUAL_H * 0.5 },
        .target = .{ .x = 0, .y = 0 },
        .rotation = 0,
        .zoom = 1.12,
    },
    rng: core.Rng = core.Rng.init(1),
    time: f32 = 0,
    title_t: f32 = 0,
    mouse: Vec2 = .{},
    quit: bool = false,
    save_valid: bool = false,
    debug_auto_advance: bool = false,

    projectiles: [core.MAX_PROJECTILES]core.Projectile = [_]core.Projectile{.{}} ** core.MAX_PROJECTILES,
    particles: [core.MAX_PARTICLES]core.Particle = [_]core.Particle{.{}} ** core.MAX_PARTICLES,
    floaters: [core.MAX_FLOATERS]core.Floater = [_]core.Floater{.{}} ** core.MAX_FLOATERS,

    hitstop: f32 = 0,
    shake: f32 = 0,
    flash: f32 = 0,
    flash_color: Color = core.WHITE,
    footstep_t: f32 = 0,
    zone_banner_t: f32 = 0,
    boss_banner_t: f32 = 0,
    boss_banner_name: []const u8 = "",

    scene: core.SceneId = .intro,
    lines: []const story.Line = &.{},
    line_idx: usize = 0,
    line_reveal: f32 = 0,
    line_done: bool = false,
    dialogue_backdrop: story.Backdrop = .world,
    verse_id: core.VerseId = .psalm23,
    verse_t: f32 = 0,
    verse_from_dialogue: bool = false,

    title_sel: u8 = 0,
    pause_sel: u8 = 0,
    shop_sel: u8 = 0,
    dead_sel: u8 = 0,
    journal_tab: u8 = 0,
    journal_sel: usize = 0,
    journal_scroll: usize = 0,
    journal_return: GameMode = .playing,
    upgrade_sel: u8 = 0,
    upgrade_cards: [3]Upgrade = .{ .blade, .vitality, .lightfoot },
    pending_levels: u8 = 0,

    death_timer: f32 = 0,
    transition: Transition = .{},
    checkpoint_zone: core.ZoneId = .estate,
    checkpoint_pos: Vec2 = .{},

    toast_buf: [160]u8 = [_]u8{0} ** 160,
    toast_len: usize = 0,
    toast_t: f32 = 0,
    whisper_buf: [192]u8 = [_]u8{0} ** 192,
    whisper_len: usize = 0,
    whisper_t: f32 = 0,

    boss_idx: ?usize = null,
    boss_scene: ?core.SceneId = null,
    boss_timer: f32 = 0,
    morvane_summons: u8 = 0,
    prompt_idx: ?usize = null,
    vane_block_t: f32 = 0,
    epilogue_t: f32 = 0,
    season2_t: f32 = 0,

    pub fn init(allocator: std.mem.Allocator, art: *draw.Art, aud: *audio.Audio) Game {
        var g = Game{ .allocator = allocator, .art = art, .audio = aud };
        const seed: u64 = @as(u64, @bitCast(std.time.milliTimestamp())) ^ 0x9E3779B97F4A7C15;
        g.rng = core.Rng.init(seed);
        g.save_valid = checkSave();
        g.title_sel = 0;
        g.audio.setMusic(.title);
        return g;
    }

    pub fn deinit(self: *Game) void {
        _ = self;
    }

    fn checkSave() bool {
        var f: SaveFile = std.mem.zeroes(SaveFile);
        const file = std.fs.cwd().openFile(SAVE_PATH, .{}) catch return false;
        defer file.close();
        const n = file.readAll(std.mem.asBytes(&f)) catch return false;
        if (n < @sizeOf(SaveFile)) return false;
        return f.magic == SAVE_MAGIC and f.version == SAVE_VERSION and f.data.valid;
    }

    fn readSave(self: *Game, out: *SaveFile) bool {
        _ = self;
        out.* = std.mem.zeroes(SaveFile);
        const file = std.fs.cwd().openFile(SAVE_PATH, .{}) catch return false;
        defer file.close();
        const n = file.readAll(std.mem.asBytes(out)) catch return false;
        if (n < @sizeOf(SaveFile)) return false;
        return out.magic == SAVE_MAGIC and out.version == SAVE_VERSION and out.data.valid;
    }

    pub fn saveGame(self: *Game, silent: bool) void {
        if (self.player.dead) return;
        if (self.progress.stage == .prologue_wake) return;
        var f: SaveFile = std.mem.zeroes(SaveFile);
        f.magic = SAVE_MAGIC;
        f.version = SAVE_VERSION;
        f.data.valid = true;
        f.data.stage = self.progress.stage;
        f.data.zone = self.zone.id;
        f.data.checkpoint_zone = self.checkpoint_zone;
        f.data.checkpoint_pos = self.checkpoint_pos;
        f.data.player = self.player;
        f.data.progress = self.progress;
        const file = std.fs.cwd().createFile(SAVE_PATH, .{}) catch {
            if (!silent) self.showToast("The journey could not be saved.");
            return;
        };
        defer file.close();
        file.writeAll(std.mem.asBytes(&f)) catch {
            if (!silent) self.showToast("The journey could not be saved.");
            return;
        };
        self.save_valid = true;
        if (!silent) self.showToast("Journey saved.");
    }

    pub fn startNewGame(self: *Game) void {
        self.player = .{};
        self.progress = .{};
        self.progress.stage = .prologue_wake;
        self.pending_levels = 0;
        self.boss_idx = null;
        self.boss_scene = null;
        self.boss_timer = 0;
        self.death_timer = 0;
        self.player.hp = self.player.max_hp;
        self.player.faith = self.player.max_faith;
        self.enterZone(.estate, .{ .x = 7, .y = 11 }, false);
        self.startScene(.intro);
    }

    pub fn continueGame(self: *Game) void {
        var f: SaveFile = undefined;
        if (!self.readSave(&f)) {
            self.showToast("No journey to continue.");
            self.save_valid = false;
            return;
        }
        self.progress = f.data.progress;
        self.player = f.data.player;
        self.player.dead = false;
        self.player.hp = @max(1, self.player.hp);
        self.checkpoint_zone = f.data.checkpoint_zone;
        self.checkpoint_pos = f.data.checkpoint_pos;
        self.pending_levels = 0;
        self.boss_idx = null;
        self.boss_scene = null;
        self.boss_timer = 0;
        self.death_timer = 0;
        self.enterZone(f.data.zone, f.data.player.pos, false);
        self.checkpoint_zone = f.data.checkpoint_zone;
        self.checkpoint_pos = f.data.checkpoint_pos;
        self.mode = .playing;
        self.audio.setDucked(false);
        self.showToast("Journey resumed.");
    }

    fn returnToTitle(self: *Game) void {
        self.mode = .title;
        self.title_t = 0;
        self.title_sel = 0;
        self.audio.setDucked(false);
        self.audio.setMusic(.title);
        self.save_valid = checkSave();
    }

    fn clearTransient(self: *Game) void {
        for (&self.projectiles) |*p| p.* = .{};
        for (&self.particles) |*p| p.* = .{};
        for (&self.floaters) |*f| f.* = .{};
        self.prompt_idx = null;
    }

    pub fn enterZone(self: *Game, id: core.ZoneId, spawn: ?Vec2, play_entry: bool) void {
        world.build(&self.zone, id, &self.progress);
        const p = spawn orelse self.zone.spawn;
        self.player.pos = p;
        self.player.vel = .{};
        self.player.dead = false;
        self.player.attack_anim = 0;
        self.player.dodge_timer = 0;
        self.player.pray_timer = 0;
        self.player.invuln = 0.8;
        self.player.facing = .{ .x = 0, .y = 1 };
        self.checkpoint_zone = id;
        self.checkpoint_pos = p;
        self.boss_idx = null;
        self.boss_scene = null;
        self.boss_timer = 0;
        self.morvane_summons = 0;
        self.death_timer = 0;
        self.zone_banner_t = 4.2;
        self.boss_banner_t = 0;
        const cam_target = iso.worldToIso(p, 0);
        self.cam.target = .{ .x = cam_target.x, .y = cam_target.y };
        self.cam.offset = .{ .x = CENTER.x, .y = CENTER.y };
        self.cam.zoom = 1.12;
        self.clearTransient();
        self.audio.setMusic(self.zone.music);
        self.audio.setDucked(false);
        self.mode = .playing;
        if (self.progress.amara_rescued) self.makeAmaraFollow();
        if (play_entry) self.maybeEntryScene(id);
        self.saveGame(true);
    }

    fn maybeEntryScene(self: *Game, id: core.ZoneId) void {
        switch (id) {
            .keep => {
                if (!self.progress.vane_defeated and self.progress.stage == .act1_keep) self.startScene(.keep_approach);
            },
            .capital => {
                if (!self.progress.capital_arrived) self.startScene(.capital_arrive);
            },
            .manor => {
                if (!self.progress.amara_rescued and self.progress.stage == .act2_manor) self.startScene(.manor_enter);
            },
            else => {},
        }
    }

    fn makeAmaraFollow(self: *Game) void {
        var i: usize = 0;
        while (i < self.zone.npc_count) : (i += 1) {
            const n = &self.zone.npcs[i];
            if (!n.active or n.char != .amara) continue;
            n.following = true;
            if (n.pos.distSq(self.player.pos) > 9) n.pos = self.player.pos.add(.{ .x = 0.9, .y = 0.8 });
        }
    }

    fn beginTransition(self: *Game, id: core.ZoneId, spawn: ?Vec2) void {
        self.transition = .{
            .active = true,
            .out = true,
            .t = 0,
            .zone = id,
            .spawn = spawn orelse .{},
            .has_spawn = spawn != null,
        };
        self.player.vel = .{};
        self.player.attack_anim = 0;
        self.mode = .playing;
        self.audio.setDucked(false);
    }

    fn updateTransition(self: *Game, dt: f32) void {
        self.transition.t += dt * 1.7;
        if (self.transition.t >= 1.0) {
            if (self.transition.out) {
                self.transition.out = false;
                self.transition.t = 0;
                self.enterZone(
                    self.transition.zone,
                    if (self.transition.has_spawn) self.transition.spawn else null,
                    true,
                );
            } else {
                self.transition.active = false;
                self.transition.t = 0;
            }
        }
    }

    pub fn startScene(self: *Game, id: core.SceneId) void {
        const sc = story.scene(id);
        self.scene = id;
        self.lines = sc.lines;
        self.line_idx = 0;
        self.line_reveal = 0;
        self.line_done = false;
        self.dialogue_backdrop = sc.backdrop;
        if (sc.music != .none) self.audio.setMusic(sc.music);
        self.audio.setDucked(true);
        self.player.vel = .{};
        self.player.attack_anim = 0;
        self.player.pray_timer = 0;
        self.mode = .dialogue;
        self.beginLine();
    }

    fn beginLine(self: *Game) void {
        if (self.line_idx >= self.lines.len) {
            self.endDialogue();
            return;
        }
        self.line_reveal = 0;
        self.line_done = false;
        const line = self.lines[self.line_idx];
        if (line.kind == .verse) {
            _ = self.progress.unlockVerse(line.verse);
            self.verse_id = line.verse;
            self.verse_from_dialogue = true;
            self.verse_t = 0;
            self.mode = .verse;
            self.audio.playSfx(.verse);
        }
    }

    fn endDialogue(self: *Game) void {
        self.finishScene(self.scene);
    }

    fn finishScene(self: *Game, id: core.SceneId) void {
        self.mode = .playing;
        self.audio.setDucked(false);
        switch (id) {
            .intro => {
                self.progress.stage = .prologue_work;
                self.showToast("Speak with Mara, then finish your chores.");
                self.audio.setMusic(self.zone.music);
                self.saveGame(true);
            },
            .mara_gift => {
                self.progress.bible = true;
                self.audio.setMusic(self.zone.music);
                self.saveGame(true);
            },
            .grim_tasks => {
                self.audio.setMusic(self.zone.music);
                self.showToast("Chores: draw water, chop wood, muck the stable.");
            },
            .night_arrest => {
                self.progress.night = true;
                self.progress.stage = .prologue_night;
                self.player.damage = @max(self.player.damage, 18);
                self.audio.setMusic(.estate);
                self.beginTransition(.estate, .{ .x = 7.0, .y = 10.6 });
                _ = self.progress.unlockVerse(.psalm27_1);
                self.showWhisper("Psalm 27:1 — The LORD is my light and my salvation.");
            },
            .estate_escape => {
                self.progress.stage = .act1_ashwood;
                self.progress.guards_dead = true;
                _ = self.progress.unlockVerse(.exodus14_14);
                self.beginTransition(.ashwood, null);
            },
            .anselm_meet => {
                self.progress.anselm_met = true;
                self.progress.stage = .act1_bandits;
                _ = self.progress.unlockVerse(.hebrews13_5);
                self.showWhisper("'I will never leave thee, nor forsake thee.' — Hebrews 13:5");
                self.audio.setMusic(self.zone.music);
                self.saveGame(true);
            },
            .bandit_cleared => {
                self.progress.captain_dead = true;
                self.progress.stage = .act1_keep;
                _ = self.progress.unlockVerse(.psalm46_1);
                self.audio.setMusic(self.zone.music);
                self.showToast("The north road is open. Vane's Keep lies ahead.");
                self.saveGame(true);
            },
            .keep_approach => {
                self.progress.stage = .act1_vane;
                self.audio.setMusic(self.zone.music);
                self.saveGame(true);
            },
            .vane_intro => {
                self.activateBoss(.vane);
            },
            .vane_defeat => {
                self.progress.vane_defeated = true;
                self.progress.twist = true;
                self.progress.stage = .act2_capital;
                _ = self.progress.unlockVerse(.matthew5_44);
                _ = self.progress.unlockVerse(.john15_13);
                self.player.hp = @min(self.player.max_hp, self.player.hp + self.player.max_hp * 0.5);
                self.player.faith = self.player.max_faith;
                self.audio.setMusic(self.zone.music);
                self.beginTransition(.capital, null);
            },
            .capital_arrive => {
                self.progress.capital_arrived = true;
                self.audio.setMusic(self.zone.music);
                self.saveGame(true);
            },
            .capital_rumor => {
                self.progress.rumor_heard = true;
                self.audio.setMusic(self.zone.music);
            },
            .lys_meet => {
                self.progress.lys_met = true;
                self.progress.stage = .act2_manor;
                self.audio.setMusic(self.zone.music);
                self.showToast("The servant gate of Morvane Manor is open.");
                self.saveGame(true);
            },
            .manor_enter => {
                self.audio.setMusic(self.zone.music);
            },
            .amara_meet => {
                self.progress.amara_rescued = true;
                self.progress.stage = .act2_rescue;
                _ = self.progress.unlockVerse(.corinthians13);
                _ = self.progress.unlockVerse(.ruth1_16);
                self.makeAmaraFollow();
                self.audio.setMusic(self.zone.music);
                self.showWhisper("'Whither thou goest, I will go.' — Ruth 1:16");
                self.saveGame(true);
            },
            .darius_intro => {
                self.activateBoss(.darius);
            },
            .darius_defeat => {
                self.progress.darius_defeated = true;
                self.progress.stage = .act2_escape;
                _ = self.progress.unlockVerse(.psalm27_1);
                self.player.hp = @min(self.player.max_hp, self.player.hp + self.player.max_hp * 0.4);
                self.player.faith = self.player.max_faith;
                self.audio.setMusic(self.zone.music);
                self.showToast("The crypt stair lies open beneath the blood rune.");
                self.saveGame(true);
            },
            .crypt_descent => {
                self.progress.stage = .act3_sanctum;
                self.beginTransition(.sanctum, null);
            },
            .morvane_intro => {
                self.activateBoss(.morvane);
            },
            .morvane_defeat => {
                self.progress.morvane_defeated = true;
                self.progress.stage = .ending;
                _ = self.progress.unlockVerse(.isaiah53_5);
                self.player.hp = self.player.max_hp;
                self.player.faith = self.player.max_faith;
                self.audio.setMusic(.ending);
                self.startScene(.king_refusal);
            },
            .king_refusal => {
                self.startScene(.ending);
            },
            .ending => {
                self.progress.ending_seen = true;
                self.progress.stage = .complete;
                self.audio.setMusic(.ending);
                self.audio.setDucked(false);
                self.mode = .epilogue;
                self.epilogue_t = 0;
            },
        }
    }

    pub fn activateBoss(self: *Game, kind: core.EnemyKind) void {
        var i: usize = 0;
        while (i < self.zone.enemy_count) : (i += 1) {
            const e = &self.zone.enemies[i];
            // Dormant bosses are stored with active = false; they are the ones
            // that need waking here. Skip only enemies already dead.
            if (e.kind != kind or e.state == .dead) continue;
            e.active = true;
            e.state = .idle;
            e.aggro = true;
            e.boss = true;
            e.hp = e.max_hp;
            e.phase = 1;
            self.boss_idx = i;
            self.zone.boss_active = true;
            self.boss_banner_name = core.enemyName(kind);
            self.boss_banner_t = 2.8;
            self.audio.setMusic(.boss);
            self.audio.playSfx(.boss_roar);
            self.shake = @max(self.shake, 0.45);
            self.checkpoint_zone = self.zone.id;
            self.checkpoint_pos = self.player.pos;
            self.saveGame(true);
            return;
        }
    }

    fn showToast(self: *Game, text: []const u8) void {
        const n = @min(text.len, self.toast_buf.len);
        @memcpy(self.toast_buf[0..n], text[0..n]);
        self.toast_len = n;
        self.toast_t = 3.6;
    }

    pub fn showWhisper(self: *Game, text: []const u8) void {
        const n = @min(text.len, self.whisper_buf.len);
        @memcpy(self.whisper_buf[0..n], text[0..n]);
        self.whisper_len = n;
        self.whisper_t = 7.0;
        self.audio.playSfx(.verse);
    }

    pub fn update(self: *Game, dt: f32, mouse: Vec2) void {
        self.mouse = mouse;
        self.time += dt;
        self.title_t += dt;
        self.audio.update(dt);
        self.tickTimers(dt);
        if (self.transition.active) {
            self.updateTransition(dt);
            return;
        }
        switch (self.mode) {
            .title => self.updateTitle(),
            .controls => self.updateControls(),
            .playing => self.updatePlaying(dt),
            .dialogue => self.updateDialogue(dt),
            .verse => self.updateVerse(dt),
            .pause => self.updatePause(),
            .journal => self.updateJournal(),
            .upgrade => self.updateUpgrade(),
            .shop => self.updateShop(),
            .dead => self.updateDead(),
            .epilogue => self.updateEpilogue(dt),
            .season2 => self.updateSeason2(dt),
        }
    }

    fn tickTimers(self: *Game, dt: f32) void {
        if (self.zone_banner_t > 0) self.zone_banner_t = @max(0, self.zone_banner_t - dt);
        if (self.boss_banner_t > 0) self.boss_banner_t = @max(0, self.boss_banner_t - dt);
        if (self.toast_t > 0) self.toast_t = @max(0, self.toast_t - dt);
        if (self.whisper_t > 0) self.whisper_t = @max(0, self.whisper_t - dt);
        if (self.flash > 0) self.flash = @max(0, self.flash - dt * 2.6);
        if (self.vane_block_t > 0) self.vane_block_t = @max(0, self.vane_block_t - dt);
        self.shake = core.approach(self.shake, 0, dt * 2.8);
    }

    fn titleItemCount(self: *Game) usize {
        return if (self.save_valid) 4 else 3;
    }

    fn titleItemLabel(self: *Game, i: usize) []const u8 {
        if (self.save_valid) {
            return switch (i) {
                0 => "Continue",
                1 => "New Game",
                2 => "Controls",
                else => "Quit",
            };
        }
        return switch (i) {
            0 => "New Game",
            1 => "Controls",
            else => "Quit",
        };
    }

    fn titleItemRect(i: usize) Rect {
        return .{ .x = 790, .y = 340 + @as(f32, @floatFromInt(i)) * 58, .w = 380, .h = 46 };
    }

    fn updateTitle(self: *Game) void {
        const count = self.titleItemCount();
        if (rl.IsKeyPressed(rl.KEY_UP) or rl.IsKeyPressed(rl.KEY_W)) {
            self.title_sel = @intCast((@as(usize, self.title_sel) + count - 1) % count);
            self.audio.playSfx(.ui);
        }
        if (rl.IsKeyPressed(rl.KEY_DOWN) or rl.IsKeyPressed(rl.KEY_S)) {
            self.title_sel = @intCast((@as(usize, self.title_sel) + 1) % count);
            self.audio.playSfx(.ui);
        }
        var i: usize = 0;
        while (i < count) : (i += 1) {
            if (titleItemRect(i).contains(self.mouse)) self.title_sel = @intCast(i);
        }
        const click = rl.IsMouseButtonPressed(rl.MOUSE_BUTTON_LEFT);
        if (rl.IsKeyPressed(rl.KEY_ENTER) or rl.IsKeyPressed(rl.KEY_KP_ENTER) or rl.IsKeyPressed(rl.KEY_SPACE) or
            (click and titleItemRect(self.title_sel).contains(self.mouse)))
        {
            self.audio.playSfx(.ui);
            self.activateTitle(self.title_sel);
        }
    }

    fn activateTitle(self: *Game, sel: u8) void {
        if (self.save_valid) {
            switch (sel) {
                0 => self.continueGame(),
                1 => self.startNewGame(),
                2 => {
                    self.mode_return = .title;
                    self.mode = .controls;
                },
                else => self.quit = true,
            }
        } else {
            switch (sel) {
                0 => self.startNewGame(),
                1 => {
                    self.mode_return = .title;
                    self.mode = .controls;
                },
                else => self.quit = true,
            }
        }
    }

    fn updateControls(self: *Game) void {
        if (rl.IsKeyPressed(rl.KEY_ESCAPE) or rl.IsKeyPressed(rl.KEY_ENTER) or rl.IsKeyPressed(rl.KEY_KP_ENTER) or rl.IsKeyPressed(rl.KEY_SPACE)) {
            self.mode = self.mode_return;
            self.audio.playSfx(.ui);
        }
    }

    fn openPause(self: *Game) void {
        self.mode = .pause;
        self.pause_sel = 0;
        self.audio.setDucked(true);
        self.audio.playSfx(.ui);
    }

    fn resumePlaying(self: *Game) void {
        self.mode = .playing;
        self.audio.setDucked(false);
        self.audio.playSfx(.ui);
    }

    fn updatePause(self: *Game) void {
        if (rl.IsKeyPressed(rl.KEY_ESCAPE)) {
            self.resumePlaying();
            return;
        }
        if (rl.IsKeyPressed(rl.KEY_UP) or rl.IsKeyPressed(rl.KEY_W)) {
            self.pause_sel = @intCast((@as(usize, self.pause_sel) + 4) % 5);
            self.audio.playSfx(.ui);
        }
        if (rl.IsKeyPressed(rl.KEY_DOWN) or rl.IsKeyPressed(rl.KEY_S)) {
            self.pause_sel = @intCast((@as(usize, self.pause_sel) + 1) % 5);
            self.audio.playSfx(.ui);
        }
        if (rl.IsKeyPressed(rl.KEY_ENTER) or rl.IsKeyPressed(rl.KEY_KP_ENTER) or rl.IsKeyPressed(rl.KEY_SPACE)) {
            self.audio.playSfx(.ui);
            switch (self.pause_sel) {
                0 => self.resumePlaying(),
                1 => self.openJournal(.pause),
                2 => {
                    self.mode_return = .pause;
                    self.mode = .controls;
                },
                3 => self.saveGame(false),
                else => {
                    self.saveGame(true);
                    self.returnToTitle();
                },
            }
        }
    }

    fn openJournal(self: *Game, ret: GameMode) void {
        self.journal_return = ret;
        self.journal_tab = 0;
        self.journal_sel = 0;
        self.journal_scroll = 0;
        self.mode = .journal;
        self.audio.setDucked(true);
        self.audio.playSfx(.ui);
    }

    fn closeJournal(self: *Game) void {
        self.mode = self.journal_return;
        if (self.journal_return == .playing) self.audio.setDucked(false);
        self.audio.playSfx(.ui);
    }

    fn updateJournal(self: *Game) void {
        if (rl.IsKeyPressed(rl.KEY_TAB) or rl.IsKeyPressed(rl.KEY_ESCAPE)) {
            self.closeJournal();
            return;
        }
        if (rl.IsKeyPressed(rl.KEY_LEFT) or rl.IsKeyPressed(rl.KEY_A) or rl.IsKeyPressed(rl.KEY_RIGHT) or rl.IsKeyPressed(rl.KEY_D)) {
            self.journal_tab = if (self.journal_tab == 0) 1 else 0;
            self.journal_sel = 0;
            self.journal_scroll = 0;
            self.audio.playSfx(.ui);
        }
        if (self.journal_tab == 1) {
            const total = core.VERSE_COUNT;
            if (rl.IsKeyPressed(rl.KEY_UP) or rl.IsKeyPressed(rl.KEY_W)) {
                self.journal_sel = if (self.journal_sel == 0) total - 1 else self.journal_sel - 1;
                self.audio.playSfx(.ui);
            }
            if (rl.IsKeyPressed(rl.KEY_DOWN) or rl.IsKeyPressed(rl.KEY_S)) {
                self.journal_sel = (self.journal_sel + 1) % total;
                self.audio.playSfx(.ui);
            }
            const wheel = rl.GetMouseWheelMove();
            if (wheel > 0 and self.journal_sel > 0) self.journal_sel -= 1;
            if (wheel < 0 and self.journal_sel + 1 < total) self.journal_sel += 1;
            const visible: usize = 12;
            if (self.journal_sel < self.journal_scroll) self.journal_scroll = self.journal_sel;
            if (self.journal_sel >= self.journal_scroll + visible) self.journal_scroll = self.journal_sel + 1 - visible;
        }
    }

    fn openUpgrade(self: *Game) void {
        if (self.pending_levels == 0) return;
        self.rollUpgradeCards();
        self.upgrade_sel = 0;
        self.mode = .upgrade;
        self.audio.setDucked(true);
        self.audio.playSfx(.level);
        self.flash = 0.55;
        self.flash_color = core.rgba(240, 210, 130, 255);
        self.shake = @max(self.shake, 0.18);
    }

    fn rollUpgradeCards(self: *Game) void {
        var i: usize = 0;
        while (i < 3) : (i += 1) {
            var tries: u8 = 0;
            while (tries < 20) : (tries += 1) {
                const pick: Upgrade = @enumFromInt(self.rng.int(UPGRADE_COUNT));
                var dup = false;
                var j: usize = 0;
                while (j < i) : (j += 1) {
                    if (self.upgrade_cards[j] == pick) dup = true;
                }
                if (!dup) {
                    self.upgrade_cards[i] = pick;
                    break;
                }
            }
        }
    }

    fn updateUpgrade(self: *Game) void {
        if (rl.IsKeyPressed(rl.KEY_LEFT) or rl.IsKeyPressed(rl.KEY_A)) {
            self.upgrade_sel = @intCast((@as(usize, self.upgrade_sel) + 2) % 3);
            self.audio.playSfx(.ui);
        }
        if (rl.IsKeyPressed(rl.KEY_RIGHT) or rl.IsKeyPressed(rl.KEY_D) or rl.IsKeyPressed(rl.KEY_TAB)) {
            self.upgrade_sel = @intCast((@as(usize, self.upgrade_sel) + 1) % 3);
            self.audio.playSfx(.ui);
        }
        var chosen: ?usize = null;
        if (rl.IsKeyPressed(rl.KEY_ONE)) chosen = 0;
        if (rl.IsKeyPressed(rl.KEY_TWO)) chosen = 1;
        if (rl.IsKeyPressed(rl.KEY_THREE)) chosen = 2;
        if (rl.IsKeyPressed(rl.KEY_ENTER) or rl.IsKeyPressed(rl.KEY_KP_ENTER) or rl.IsKeyPressed(rl.KEY_SPACE)) chosen = self.upgrade_sel;
        if (self.debug_auto_advance) chosen = 0;
        if (chosen) |idx| self.applyUpgrade(self.upgrade_cards[idx]);
    }

    fn applyUpgrade(self: *Game, u: Upgrade) void {
        switch (u) {
            .blade => self.player.damage += 4,
            .vitality => {
                self.player.max_hp += 25;
                self.player.hp = @min(self.player.max_hp, self.player.hp + 35);
            },
            .lightfoot => self.player.speed += 0.30,
            .faith => {
                self.player.max_faith += 1;
                self.player.faith = self.player.max_faith;
            },
            .mercy => self.progress.lifesteal = @min(0.40, self.progress.lifesteal + 0.08),
            .disciple => self.progress.xp_mult += 0.15,
        }
        self.progress.upgrade_count +|= 1;
        self.showToast(upgradeName(u));
        self.audio.playSfx(.level);
        if (self.pending_levels > 0) self.pending_levels -= 1;
        if (self.pending_levels > 0) {
            self.rollUpgradeCards();
            self.upgrade_sel = 0;
        } else {
            self.mode = .playing;
            self.audio.setDucked(false);
        }
    }

    fn updateShop(self: *Game) void {
        if (rl.IsKeyPressed(rl.KEY_ESCAPE) or rl.IsKeyPressed(rl.KEY_TAB)) {
            self.mode = .playing;
            self.audio.setDucked(false);
            self.audio.playSfx(.ui);
            return;
        }
        if (rl.IsKeyPressed(rl.KEY_UP) or rl.IsKeyPressed(rl.KEY_W)) {
            self.shop_sel = @intCast((@as(usize, self.shop_sel) + shop_items.len - 1) % shop_items.len);
            self.audio.playSfx(.ui);
        }
        if (rl.IsKeyPressed(rl.KEY_DOWN) or rl.IsKeyPressed(rl.KEY_S)) {
            self.shop_sel = @intCast((@as(usize, self.shop_sel) + 1) % shop_items.len);
            self.audio.playSfx(.ui);
        }
        if (rl.IsKeyPressed(rl.KEY_ENTER) or rl.IsKeyPressed(rl.KEY_KP_ENTER) or rl.IsKeyPressed(rl.KEY_SPACE)) {
            self.buyShopItem(self.shop_sel);
        }
    }

    fn buyShopItem(self: *Game, idx: u8) void {
        const item = shop_items[@as(usize, idx) % shop_items.len];
        if (self.player.coins < item.price) {
            self.showToast("Not enough coin.");
            self.audio.playSfx(.ui);
            return;
        }
        self.player.coins -= item.price;
        switch (idx) {
            0 => self.player.potions += 1,
            1 => self.player.hp = @min(self.player.max_hp, self.player.hp + 35),
            2 => self.player.damage += 2,
            3 => self.player.faith = self.player.max_faith,
            else => {
                self.player.max_hp += 10;
                self.player.hp = @min(self.player.max_hp, self.player.hp + 10);
            },
        }
        self.audio.playSfx(.coin);
        self.showToast("Purchase made.");
    }

    fn updateDead(self: *Game) void {
        if (rl.IsKeyPressed(rl.KEY_UP) or rl.IsKeyPressed(rl.KEY_W) or rl.IsKeyPressed(rl.KEY_DOWN) or rl.IsKeyPressed(rl.KEY_S)) {
            self.dead_sel = if (self.dead_sel == 0) 1 else 0;
            self.audio.playSfx(.ui);
        }
        if (rl.IsKeyPressed(rl.KEY_ENTER) or rl.IsKeyPressed(rl.KEY_KP_ENTER) or rl.IsKeyPressed(rl.KEY_SPACE)) {
            if (self.dead_sel == 0) {
                self.player.dead = false;
                self.player.hp = self.player.max_hp;
                self.player.faith = self.player.max_faith;
                self.player.invuln = 1.2;
                self.death_timer = 0;
                self.boss_scene = null;
                self.boss_timer = 0;
                self.audio.setDucked(false);
                self.beginTransition(self.checkpoint_zone, self.checkpoint_pos);
            } else {
                self.returnToTitle();
            }
        }
    }

    fn updateEpilogue(self: *Game, dt: f32) void {
        self.epilogue_t += dt;
        if (self.epilogue_t > 1.0 and (rl.IsKeyPressed(rl.KEY_ENTER) or rl.IsKeyPressed(rl.KEY_KP_ENTER) or rl.IsKeyPressed(rl.KEY_SPACE))) {
            self.mode = .season2;
            self.season2_t = 0;
            self.audio.playSfx(.ui);
        }
    }

    fn updateSeason2(self: *Game, dt: f32) void {
        self.season2_t += dt;
        if (self.season2_t > 1.2 and (rl.IsKeyPressed(rl.KEY_ENTER) or rl.IsKeyPressed(rl.KEY_KP_ENTER) or rl.IsKeyPressed(rl.KEY_SPACE) or rl.IsKeyPressed(rl.KEY_ESCAPE))) {
            self.returnToTitle();
        }
    }

    fn updateDialogue(self: *Game, dt: f32) void {
        const line = self.lines[self.line_idx];
        self.line_reveal += dt * 58.0;
        if (self.line_reveal >= @as(f32, @floatFromInt(line.text.len))) self.line_done = true;
        var advance = rl.IsKeyPressed(rl.KEY_SPACE) or rl.IsKeyPressed(rl.KEY_ENTER) or
            rl.IsKeyPressed(rl.KEY_KP_ENTER) or rl.IsMouseButtonPressed(rl.MOUSE_BUTTON_LEFT);
        if (self.debug_auto_advance and self.line_reveal > 6) advance = true;
        if (advance) {
            self.audio.playSfx(.ui);
            if (!self.line_done) {
                self.line_reveal = 999999;
                self.line_done = true;
            } else {
                self.line_idx += 1;
                self.beginLine();
            }
        }
    }

    fn updateVerse(self: *Game, dt: f32) void {
        self.verse_t += dt;
        if (self.verse_t < 0.35) return;
        var advance = rl.IsKeyPressed(rl.KEY_SPACE) or rl.IsKeyPressed(rl.KEY_ENTER) or
            rl.IsKeyPressed(rl.KEY_KP_ENTER) or rl.IsMouseButtonPressed(rl.MOUSE_BUTTON_LEFT) or rl.IsKeyPressed(rl.KEY_ESCAPE);
        if (self.debug_auto_advance and self.verse_t > 0.5) advance = true;
        if (!advance) return;
        self.audio.playSfx(.ui);
        if (self.verse_from_dialogue) {
            self.mode = .dialogue;
            self.audio.setDucked(true);
            self.line_idx += 1;
            self.beginLine();
        } else {
            self.mode = .playing;
            self.audio.setDucked(false);
        }
    }

    fn updatePlaying(self: *Game, dt: f32) void {
        if (self.pending_levels > 0) {
            self.openUpgrade();
            return;
        }
        if (self.player.dead) {
            self.death_timer += dt;
            self.player.anim_t += dt;
            self.updateParticles(dt * 0.4);
            self.updateFloaters(dt);
            self.updateCamera(dt);
            if (self.death_timer > 1.3) {
                self.mode = .dead;
                self.dead_sel = 0;
                self.audio.setDucked(true);
            }
            return;
        }
        if (rl.IsKeyPressed(rl.KEY_ESCAPE)) {
            self.openPause();
            return;
        }
        if (rl.IsKeyPressed(rl.KEY_TAB)) {
            self.openJournal(.playing);
            return;
        }

        var wdt = dt;
        if (self.hitstop > 0) {
            self.hitstop = @max(0, self.hitstop - dt);
            wdt = dt * 0.12;
        }
        self.progress.play_time += dt;

        const aim_world = iso.mouseWorld(self.cam, self.mouse, 0.7);
        const aim_delta = aim_world.sub(self.player.pos);
        if (aim_delta.lengthSq() > 0.0025) self.player.aim = aim_delta.normalized();

        var sx: f32 = 0;
        var sy: f32 = 0;
        if (rl.IsKeyDown(rl.KEY_A)) sx -= 1;
        if (rl.IsKeyDown(rl.KEY_D)) sx += 1;
        if (rl.IsKeyDown(rl.KEY_W)) sy -= 1;
        if (rl.IsKeyDown(rl.KEY_S)) sy += 1;
        var move_world = Vec2{};
        if (sx != 0 or sy != 0) {
            move_world = (Vec2{ .x = sx + sy * 2.0, .y = sy * 2.0 - sx }).normalized();
            self.player.facing = move_world;
        }

        if (rl.IsKeyPressed(rl.KEY_SPACE) and self.player.dodge_cd <= 0 and self.player.pray_timer <= 0) {
            const dir = if (move_world.lengthSq() > 0.01) move_world else self.player.aim;
            self.player.dodge_timer = 0.20;
            self.player.dodge_cd = 0.88;
            self.player.invuln = @max(self.player.invuln, 0.38);
            self.player.vel = dir.mul(11.0);
            self.audio.playSfx(.dash);
            self.burst(.dust, self.player.pos, 7, core.rgba(180, 160, 130, 150), 1.4, 3.0, 0.45);
        }
        if (rl.IsKeyPressed(rl.KEY_Q)) self.startPrayer();
        if (rl.IsKeyPressed(rl.KEY_E)) self.usePotion();
        if (rl.IsMouseButtonDown(rl.MOUSE_BUTTON_LEFT) and self.player.attack_cd <= 0 and self.player.dodge_timer <= 0 and self.player.pray_timer <= 0) {
            self.playerAttack();
        }

        self.player.moving = false;
        if (self.player.dodge_timer > 0) {
            self.player.dodge_timer = @max(0, self.player.dodge_timer - wdt);
            const delta = self.player.vel.mul(wdt);
            wu.moveCircle(&self.zone, &self.player.pos, delta, 0.28);
            self.player.vel = self.player.vel.mul(0.90);
            self.player.moving = true;
            if (self.rng.chance(0.5)) self.spawnParticle(.dust, self.player.pos, 0.05, .{ .x = self.rng.range(-0.4, 0.4), .y = self.rng.range(-0.4, 0.4) }, core.rgba(160, 140, 115, 120), 3.0, 0.35);
        } else {
            var speed = self.player.speed;
            if (self.player.pray_timer > 0) speed *= 0.30;
            if (move_world.lengthSq() > 0.01) {
                self.player.moving = true;
                wu.moveCircle(&self.zone, &self.player.pos, move_world.mul(speed * wdt), 0.28);
                self.footstep_t -= wdt;
                if (self.footstep_t <= 0) {
                    self.footstep_t = 0.34;
                    self.spawnParticle(.dust, self.player.pos, 0.04, .{ .x = self.rng.range(-0.25, 0.25), .y = self.rng.range(-0.25, 0.25) }, core.rgba(150, 135, 110, 95), 2.6, 0.32);
                }
            }
        }
        self.player.anim_t += wdt * (if (self.player.moving) @as(f32, 8.0) else 2.2);

        self.player.attack_cd = @max(0, self.player.attack_cd - wdt);
        self.player.dodge_cd = @max(0, self.player.dodge_cd - wdt);
        self.player.invuln = @max(0, self.player.invuln - wdt);
        self.player.hurt_flash = @max(0, self.player.hurt_flash - wdt * 3.5);
        self.player.pray_cd = @max(0, self.player.pray_cd - wdt);
        self.player.potion_cd = @max(0, self.player.potion_cd - wdt);
        self.player.combo_timer = @max(0, self.player.combo_timer - wdt);
        if (self.player.combo_timer <= 0) self.player.combo = 0;
        self.player.resolve = @max(0, self.player.resolve - wdt);
        if (self.player.attack_anim > 0) {
            self.player.attack_anim += wdt * 4.6;
            if (self.player.attack_anim >= 1) self.player.attack_anim = 0;
        }
        if (self.player.pray_timer > 0) {
            self.player.pray_timer -= wdt;
            if (self.rng.chance(0.5)) self.spawnParticle(.holy, self.player.pos, 0.4, .{ .x = self.rng.range(-0.7, 0.7), .y = self.rng.range(-0.7, 0.7) }, core.rgba(255, 226, 150, 190), 3.0, 0.7);
            if (self.player.pray_timer <= 0) self.completePrayer();
        }

        self.updatePrompt();
        if (rl.IsKeyPressed(rl.KEY_F)) {
            if (self.prompt_idx) |idx| {
                self.interact(idx);
                if (self.mode != .playing) return;
            }
        }

        self.updateEnemies(wdt);
        self.updateProjectiles(wdt);
        self.updatePickups(wdt);
        self.updateParticles(wdt);
        self.updateFloaters(wdt);
        self.updateCompanion(wdt);
        self.updateTriggers();
        self.updateBossTimer(wdt);
        self.updateCamera(dt);
        self.checkLowHealth();
    }

    fn startPrayer(self: *Game) void {
        if (self.player.faith <= 0) {
            self.showToast("No faith remains. Rest at a campfire.");
            return;
        }
        if (self.player.pray_cd > 0 or self.player.pray_timer > 0) return;
        self.player.faith -= 1;
        self.player.pray_timer = 0.85;
        self.player.pray_cd = 1.1;
        self.player.attack_anim = 0;
        self.audio.playSfx(.pray);
        self.burst(.holy, self.player.pos, 10, core.rgba(255, 224, 150, 180), 1.2, 3.5, 0.9);
        self.spawnParticle(.ring, self.player.pos, 0.05, .{}, core.rgba(255, 220, 150, 180), 0.6, 0.8);
    }

    fn completePrayer(self: *Game) void {
        const heal = 30.0 + @as(f32, @floatFromInt(self.player.level)) * 5.0;
        const before = self.player.hp;
        self.player.hp = @min(self.player.max_hp, self.player.hp + heal);
        self.player.resolve = 6.0;
        const gained = @as(i32, @intFromFloat(self.player.hp - before));
        if (gained > 0) self.spawnNumberFloater(self.player.pos, 1.2, gained, core.rgba(140, 230, 150, 255), .heal);
        self.audio.playSfx(.heal);
        self.flash = 0.22;
        self.flash_color = core.rgba(255, 226, 160, 255);
        self.burst(.holy, self.player.pos, 16, core.rgba(255, 232, 170, 210), 2.0, 4.0, 1.0);
        self.spawnParticle(.ring, self.player.pos, 0.05, .{}, core.rgba(255, 230, 170, 220), 0.5, 1.1);
    }

    fn usePotion(self: *Game) void {
        if (self.player.potions <= 0) {
            self.showToast("No potions remain.");
            return;
        }
        if (self.player.hp >= self.player.max_hp) {
            self.showToast("You are already whole.");
            return;
        }
        if (self.player.potion_cd > 0) return;
        self.player.potions -= 1;
        self.player.potion_cd = 0.8;
        const before = self.player.hp;
        self.player.hp = @min(self.player.max_hp, self.player.hp + 45);
        const gained = @as(i32, @intFromFloat(self.player.hp - before));
        self.spawnNumberFloater(self.player.pos, 1.2, gained, core.rgba(140, 230, 150, 255), .heal);
        self.audio.playSfx(.heal);
        self.burst(.holy, self.player.pos, 8, core.rgba(210, 120, 110, 170), 1.2, 3.0, 0.7);
    }

    fn playerAttack(self: *Game) void {
        self.player.combo = if (self.player.combo_timer > 0) @min(self.player.combo + 1, 3) else 1;
        self.player.combo_timer = 0.95;
        const heavy = self.player.combo == 3;
        self.player.attack_cd = if (heavy) 0.52 else 0.34;
        self.player.attack_anim = 0.01;
        self.player.facing = self.player.aim;
        self.player.swing_angle = std.math.atan2(self.player.aim.y, self.player.aim.x);
        self.audio.playSfxPitch(.swing, 0.9 + @as(f32, @floatFromInt(self.player.combo)) * 0.07, 0.72);
        const base = self.player.damage * (if (heavy) @as(f32, 1.55) else 1.0) * (if (self.player.resolve > 0) @as(f32, 1.20) else 1.0);
        var hit_any = false;
        var i: usize = 0;
        while (i < self.zone.enemy_count) : (i += 1) {
            const e = &self.zone.enemies[i];
            if (!e.active or e.state == .dead or e.state == .dormant) continue;
            const to = e.pos.sub(self.player.pos);
            const dist = to.length();
            const reach: f32 = (if (heavy) @as(f32, 1.95) else 1.62) + e.radius;
            if (dist > reach or dist < 0.001) continue;
            const facing_dot = to.normalized().dot(self.player.aim);
            if (!heavy and facing_dot < 0.10) continue;
            var dmg = base * self.rng.range(0.90, 1.10);
            const crit = self.rng.chance(0.12);
            if (crit) dmg *= 1.8;
            self.damageEnemy(e, dmg, crit);
            hit_any = true;
        }
        const lunge = self.player.aim.mul(if (heavy) 0.16 else 0.10);
        wu.moveCircle(&self.zone, &self.player.pos, lunge, 0.28);
        var k: usize = 0;
        while (k < 4) : (k += 1) {
            const spread = self.rng.range(-0.5, 0.5);
            const dir = self.player.aim;
            self.spawnParticle(.slash, self.player.pos, 0.7, .{ .x = dir.x + spread, .y = dir.y + spread }, core.rgba(255, 238, 190, 200), 2.0, 0.22);
        }
        if (hit_any) {
            self.hitstop = @max(self.hitstop, 0.045);
            self.shake = @max(self.shake, 0.16);
        }
    }

    fn updatePrompt(self: *Game) void {
        self.prompt_idx = null;
        var best: f32 = 999999;
        var i: usize = 0;
        while (i < self.zone.interact_count) : (i += 1) {
            const it = &self.zone.interactables[i];
            if (!it.active) continue;
            if (it.used and (it.kind == .chore_well or it.kind == .chore_wood or it.kind == .chore_stable or it.kind == .chest)) continue;
            const d = it.pos.distSq(self.player.pos);
            const r = it.radius + 0.55;
            if (d <= r * r and d < best) {
                best = d;
                self.prompt_idx = i;
            }
        }
    }

    fn interact(self: *Game, idx: usize) void {
        const it = &self.zone.interactables[idx];
        switch (it.kind) {
            .talk_mara => {
                if (!self.progress.bible) {
                    self.startScene(.mara_gift);
                } else {
                    self.showWhisper("Mara: 'The Word is a lamp, not a shroud.'");
                }
            },
            .talk_grim => {
                if (self.progress.chores < 3) {
                    self.startScene(.grim_tasks);
                } else {
                    self.showToast("Grim nods toward the quarters. 'Sleep. Dawn comes early.'");
                }
            },
            .chore_well, .chore_wood, .chore_stable => {
                if (it.used) {
                    self.showToast("That chore is already done.");
                    return;
                }
                it.used = true;
                self.progress.chores +|= 1;
                self.addXp(15);
                self.audio.playSfx(.pickup);
                self.burst(.dust, it.pos, 8, core.rgba(170, 150, 115, 160), 1.6, 3.2, 0.6);
                if (self.progress.chores >= 3) {
                    self.showToast("The yard is ready. Sleep in the slave quarters.");
                } else {
                    self.showToast("Chore complete.");
                }
            },
            .bed => {
                if (self.progress.chores >= 3) {
                    self.startScene(.night_arrest);
                } else {
                    self.showToast("There is still work to be done.");
                }
            },
            .gate_estate => {
                if (self.progress.night) {
                    self.startScene(.estate_escape);
                } else {
                    self.showToast("The gate is barred until your work is done.");
                }
            },
            .campfire => self.restAtCampfire(),
            .talk_anselm => {
                if (!self.progress.anselm_met) {
                    self.startScene(.anselm_meet);
                } else {
                    self.showToast("'Clear the north road,' Anselm says. 'Then find Vane.'");
                }
            },
            .gate_keep => {
                if (self.progress.captain_dead or @intFromEnum(self.progress.stage) >= @intFromEnum(core.Stage.act1_keep)) {
                    self.beginTransition(.keep, null);
                } else {
                    self.showToast("Bandits hold the north road.");
                }
            },
            .talk_lys => {
                if (!self.progress.lys_met) {
                    self.startScene(.lys_meet);
                } else {
                    self.showToast("'The east wing. Go. Before the bells.'");
                }
            },
            .merchant => {
                self.mode = .shop;
                self.shop_sel = 0;
                self.audio.setDucked(true);
                self.audio.playSfx(.ui);
            },
            .shrine, .cathedral => {
                const vid: core.VerseId = @enumFromInt(it.data % core.VERSE_COUNT);
                _ = self.progress.unlockVerse(vid);
                self.progress.shrines_found +|= 1;
                self.player.hp = @min(self.player.max_hp, self.player.hp + 15);
                self.player.faith = @min(self.player.max_faith, self.player.faith + 1);
                self.openVerse(vid, false);
                self.saveGame(true);
            },
            .talk_crier => {
                if (!self.progress.rumor_heard) {
                    self.startScene(.capital_rumor);
                } else {
                    self.showToast("'Moonrise. The bells will ring for the Morvane wedding.'");
                }
            },
            .beggar => self.helpBeggar(),
            .manor_gate => {
                if (self.progress.lys_met) {
                    self.beginTransition(.manor, null);
                } else {
                    self.showToast("The Morvane gate is sealed. Find Lys first.");
                }
            },
            .talk_amara => {
                if (!self.progress.amara_rescued) {
                    self.startScene(.amara_meet);
                } else {
                    self.showToast("'Stay close, my lady.'");
                }
            },
            .crypt_stairs => {
                if (self.progress.darius_defeated) {
                    self.startScene(.crypt_descent);
                } else {
                    self.showToast("The stair is sealed. Darius holds the key.");
                }
            },
            .chest => self.openChest(it),
            .talk_priest => {
                _ = self.progress.unlockVerse(.psalm23);
                self.openVerse(.psalm23, false);
            },
            .sign => self.showToast("North: Vane's Keep. South: the Ashwood."),
            .none => {},
        }
    }

    fn restAtCampfire(self: *Game) void {
        self.player.hp = self.player.max_hp;
        self.player.faith = self.player.max_faith;
        self.checkpoint_zone = self.zone.id;
        self.checkpoint_pos = self.player.pos;
        self.audio.playSfx(.heal);
        self.flash = 0.20;
        self.flash_color = core.rgba(255, 214, 140, 255);
        self.burst(.holy, self.player.pos, 18, core.rgba(255, 220, 150, 180), 1.8, 3.5, 1.2);
        self.showToast("You rest. Faith restored. Journey saved.");
        self.saveGame(true);
    }

    fn openVerse(self: *Game, id: core.VerseId, from_dialogue: bool) void {
        self.verse_id = id;
        self.verse_from_dialogue = from_dialogue;
        self.verse_t = 0;
        self.mode = .verse;
        self.audio.setDucked(true);
        self.audio.playSfx(.verse);
        _ = self.progress.unlockVerse(id);
    }

    fn helpBeggar(self: *Game) void {
        if (self.progress.beggar_helped) {
            self.showToast("The beggar bows his head in prayer.");
            return;
        }
        if (self.player.coins < 5) {
            self.showToast("You have nothing to give.");
            return;
        }
        self.player.coins -= 5;
        self.progress.beggar_helped = true;
        _ = self.progress.unlockVerse(.hebrews13_5);
        self.player.hp = @min(self.player.max_hp, self.player.hp + 20);
        self.audio.playSfx(.coin);
        self.openVerse(.hebrews13_5, false);
    }

    fn openChest(self: *Game, it: *core.Interactable) void {
        if (it.used) return;
        it.used = true;
        it.active = false;
        if (it.data == 1) {
            if (!self.progress.chest_ashwood) {
                self.progress.chest_ashwood = true;
                self.player.coins += 45;
                self.player.potions += 1;
                _ = self.progress.unlockVerse(.psalm118_6);
                self.showToast("Bandit chest: 45 coin, a draught, and a verse.");
            }
        } else if (it.data == 2) {
            if (!self.progress.chest_manor) {
                self.progress.chest_manor = true;
                self.player.coins += 70;
                self.player.potions += 2;
                _ = self.progress.unlockVerse(.psalm56_3);
                self.showToast("Morvane chest: 70 coin, two draughts, and a verse.");
            }
        }
        self.audio.playSfx(.coin);
        self.burst(.spark, it.pos, 14, core.rgba(240, 200, 100, 200), 2.0, 3.0, 0.8);
        self.saveGame(true);
    }

    fn updateTriggers(self: *Game) void {
        var i: usize = 0;
        while (i < self.zone.trigger_count) : (i += 1) {
            const t = &self.zone.triggers[i];
            if (!t.active or t.fired) continue;
            if (!t.rect.contains(self.player.pos)) continue;
            // Warn about lingering guards, but never hold the boss back: a
            // stuck or missed guard must not make Vane impossible to meet.
            if (t.scene == .vane_intro and self.hasLiveGuards() and self.vane_block_t <= 0) {
                self.showToast("Vane steps out — the courtyard guards still live!");
                self.vane_block_t = 4.0;
            }
            if (t.scene == .darius_intro and !self.progress.amara_rescued) continue;
            t.fired = true;
            self.startScene(t.scene);
            return;
        }
    }

    fn hasLiveGuards(self: *Game) bool {
        var i: usize = 0;
        while (i < self.zone.enemy_count) : (i += 1) {
            const e = &self.zone.enemies[i];
            if (!e.active or e.boss or e.state == .dead or e.state == .dormant) continue;
            return true;
        }
        return false;
    }

    fn updateBossTimer(self: *Game, dt: f32) void {
        if (self.boss_scene == null) return;
        self.boss_timer -= dt;
        if (self.boss_timer <= 0 and self.mode == .playing) {
            const sc = self.boss_scene.?;
            self.boss_scene = null;
            self.startScene(sc);
        }
    }

    fn addXp(self: *Game, amount: i32) void {
        const gain: i32 = @max(1, @as(i32, @intFromFloat(@as(f32, @floatFromInt(amount)) * self.progress.xp_mult)));
        self.player.xp += gain;
        self.spawnTextFloater(self.player.pos, 1.35, "+{d} XP", gain, core.rgba(150, 190, 240, 255), .xp);
        while (self.player.xp >= self.player.xp_next) {
            self.player.xp -= self.player.xp_next;
            self.player.level +|= 1;
            self.player.xp_next = 50 + @as(i32, self.player.level) * 35;
            self.player.max_hp += 12;
            self.player.hp = @min(self.player.max_hp, self.player.hp + 25);
            self.player.damage += 1.5;
            self.pending_levels +|= 1;
        }
    }

    fn spawnNumberFloater(self: *Game, pos: Vec2, z: f32, value: i32, color: Color, kind: core.FloaterKind) void {
        var i: usize = 0;
        while (i < core.MAX_FLOATERS) : (i += 1) {
            const f = &self.floaters[i];
            if (f.active) continue;
            f.* = .{ .active = true, .pos = pos, .z = z, .value = value, .kind = kind, .color = color, .life = 0.9, .max_life = 0.9 };
            const s = std.fmt.bufPrint(&f.buf, "{d}", .{value}) catch return;
            f.len = @intCast(s.len);
            return;
        }
    }

    fn spawnTextFloater(self: *Game, pos: Vec2, z: f32, comptime fmt: []const u8, value: i32, color: Color, kind: core.FloaterKind) void {
        var i: usize = 0;
        while (i < core.MAX_FLOATERS) : (i += 1) {
            const f = &self.floaters[i];
            if (f.active) continue;
            f.* = .{ .active = true, .pos = pos, .z = z, .value = value, .kind = kind, .color = color, .life = 1.15, .max_life = 1.15 };
            const has_value = comptime std.mem.indexOf(u8, fmt, "{d}") != null;
            const s = if (has_value)
                std.fmt.bufPrint(&f.buf, fmt, .{value}) catch return
            else
                std.fmt.bufPrint(&f.buf, fmt, .{}) catch return;
            f.len = @intCast(s.len);
            return;
        }
    }

    fn damageEnemy(self: *Game, e: *core.Enemy, amount: f32, crit: bool) void {
        if (!e.active or e.state == .dead) return;
        e.hp -= amount;
        e.hit_flash = 1.0;
        const shown: i32 = @max(1, @as(i32, @intFromFloat(amount)));
        self.spawnNumberFloater(e.pos, 1.0 + e.scale * 0.3, shown, if (crit) core.rgba(255, 214, 110, 255) else core.rgba(245, 238, 220, 255), if (crit) .crit else .damage);
        self.audio.playSfxPitch(.hit, 0.88 + self.rng.float() * 0.24, 0.60);
        self.burst(.blood, e.pos, if (crit) 10 else 6, core.rgba(142, 32, 38, 190), 2.4, 3.0, 0.55);
        self.burst(.spark, e.pos, 4, core.rgba(255, 224, 150, 200), 2.0, 2.2, 0.35);
        if (self.progress.lifesteal > 0 and self.player.hp < self.player.max_hp) {
            const heal = amount * self.progress.lifesteal;
            self.player.hp = @min(self.player.max_hp, self.player.hp + heal);
            const shown_heal: i32 = @max(1, @as(i32, @intFromFloat(heal)));
            self.spawnNumberFloater(self.player.pos, 1.25, shown_heal, core.rgba(150, 230, 150, 210), .heal);
        }
        if (e.hp <= 0) {
            self.killEnemy(e);
            return;
        }
        if (!e.boss) {
            e.state = .hurt;
            e.timer = 0.18;
            const push = e.pos.sub(self.player.pos).normalized().mul(0.20);
            wu.moveCircle(&self.zone, &e.pos, push, e.radius);
        }
    }

    fn killEnemy(self: *Game, e: *core.Enemy) void {
        e.hp = 0;
        e.state = .dead;
        e.death_timer = 0;
        e.aggro = false;
        self.progress.kills +|= 1;
        self.addXp(e.xp);
        self.audio.playSfxPitch(.die, 0.9 + self.rng.float() * 0.2, 0.65);
        self.burst(.blood, e.pos, 14, core.rgba(126, 28, 34, 200), 3.0, 4.0, 0.7);
        self.burst(.dust, e.pos, 8, core.rgba(130, 120, 105, 120), 1.6, 3.0, 0.8);
        self.dropLoot(e);
        if (e.boss) {
            self.zone.boss_active = false;
            self.boss_idx = null;
            self.boss_scene = switch (e.kind) {
                .captain => .bandit_cleared,
                .vane => .vane_defeat,
                .darius => .darius_defeat,
                .morvane => .morvane_defeat,
                else => null,
            };
            self.boss_timer = 1.5;
            self.shake = @max(self.shake, 0.75);
            self.flash = 0.55;
            self.flash_color = core.rgba(245, 210, 130, 255);
            self.hitstop = 0.10;
            self.boss_banner_t = 0;
        } else {
            self.hitstop = @max(self.hitstop, 0.055);
        }
    }

    fn dropLoot(self: *Game, e: *core.Enemy) void {
        var remaining = e.coins;
        if (remaining <= 0) remaining = 1;
        const parts: i32 = if (e.boss) 5 else 1 + @as(i32, @intCast(self.rng.int(3)));
        var i: i32 = 0;
        while (i < parts) : (i += 1) {
            const value = @max(1, @divTrunc(remaining, parts));
            const p = e.pos.add(.{ .x = self.rng.range(-0.6, 0.6), .y = self.rng.range(-0.6, 0.6) });
            self.spawnPickup(.coin, p, value);
        }
        if (self.rng.chance(if (e.boss) 0.8 else 0.12)) {
            self.spawnPickup(.potion, e.pos.add(.{ .x = 0.4, .y = 0.2 }), 1);
        }
        if (e.boss) {
            self.spawnPickup(.health, e.pos.add(.{ .x = -0.4, .y = 0.3 }), 25);
        }
    }

    fn damagePlayer(self: *Game, amount: f32, from: Vec2) void {
        if (self.player.dead or self.player.invuln > 0 or self.player.dodge_timer > 0) return;
        var dmg = amount;
        if (self.player.pray_timer > 0) dmg *= 0.70;
        self.player.hp -= dmg;
        self.player.hurt_flash = 1.0;
        self.player.invuln = 0.68;
        self.audio.playSfxPitch(.hurt, 0.9 + self.rng.float() * 0.2, 0.8);
        self.shake = @max(self.shake, 0.42);
        self.hitstop = @max(self.hitstop, 0.045);
        self.flash = 0.30;
        self.flash_color = core.rgba(160, 26, 30, 255);
        self.burst(.blood, self.player.pos, 9, core.rgba(150, 30, 36, 210), 2.4, 3.0, 0.55);
        const shown: i32 = @max(1, @as(i32, @intFromFloat(dmg)));
        self.spawnNumberFloater(self.player.pos, 1.15, -shown, core.rgba(230, 86, 78, 255), .damage);
        if (self.player.hp <= 0) {
            self.player.hp = 0;
            self.player.dead = true;
            self.death_timer = 0;
            self.progress.deaths +|= 1;
            self.audio.playSfx(.die);
            self.shake = 0.9;
            self.burst(.blood, self.player.pos, 22, core.rgba(120, 20, 26, 220), 3.2, 4.0, 0.9);
            _ = from;
        }
    }

    fn spawnPickup(self: *Game, kind: core.PickupKind, pos: Vec2, value: i32) void {
        var i: usize = 0;
        while (i < core.MAX_PICKUPS) : (i += 1) {
            const p = &self.zone.pickups[i];
            if (p.active) continue;
            p.* = .{
                .active = true,
                .pos = pos,
                .kind = kind,
                .value = value,
                .bob = self.rng.float() * 6.0,
                .life = 35,
            };
            if (i >= self.zone.pickup_count) self.zone.pickup_count = @intCast(i + 1);
            return;
        }
    }

    fn spawnProjectile(self: *Game, kind: core.ProjectileKind, pos: Vec2, dir: Vec2, speed: f32, damage: f32, hostile: bool) void {
        var i: usize = 0;
        while (i < core.MAX_PROJECTILES) : (i += 1) {
            const p = &self.projectiles[i];
            if (p.active) continue;
            p.* = .{
                .active = true,
                .pos = pos,
                .vel = dir.normalized().mul(speed),
                .radius = if (kind == .shockwave) 0.5 else 0.16,
                .damage = damage,
                .life = if (kind == .shockwave) 0.9 else 2.6,
                .max_life = if (kind == .shockwave) 0.9 else 2.6,
                .hostile = hostile,
                .kind = kind,
                .rot = std.math.atan2(dir.y, dir.x),
                .z = if (kind == .shockwave) 0.05 else 0.55,
            };
            return;
        }
    }

    fn rotateVec(v: Vec2, a: f32) Vec2 {
        const c = @cos(a);
        const s = @sin(a);
        return .{ .x = v.x * c - v.y * s, .y = v.x * s + v.y * c };
    }

    fn updateEnemies(self: *Game, dt: f32) void {
        var i: usize = 0;
        while (i < self.zone.enemy_count) : (i += 1) {
            self.updateEnemy(&self.zone.enemies[i], i, dt);
        }
    }

    fn updateEnemy(self: *Game, e: *core.Enemy, index: usize, dt: f32) void {
        if (!e.active) return;
        e.anim_t += dt * (1.2 + e.speed * 0.25);
        if (e.hit_flash > 0) e.hit_flash = @max(0, e.hit_flash - dt * 4.0);
        if (e.state == .dead) {
            e.death_timer += dt;
            if (e.death_timer >= 1.3) e.active = false;
            return;
        }
        if (e.state == .dormant) return;
        if (e.cooldown > 0) e.cooldown = @max(0, e.cooldown - dt);

        const to = self.player.pos.sub(e.pos);
        const dist = to.length();
        const dir = if (dist > 0.001) to.mul(1.0 / dist) else Vec2{ .x = 1, .y = 0 };

        if (e.kind == .morvane) {
            if (e.phase == 1 and e.hp < e.max_hp * 0.66) {
                e.phase = 2;
                self.summonWraiths(e.pos, 2);
                self.showToast("The dead answer Morvane!");
                self.audio.playSfx(.boss_roar);
                e.cooldown = 0;
            } else if (e.phase == 2 and e.hp < e.max_hp * 0.33) {
                e.phase = 3;
                self.summonWraiths(e.pos, 2);
                self.showToast("The Pale Crown drinks deep!");
                self.audio.playSfx(.boss_roar);
                e.cooldown = 0;
            }
        }

        if (!e.aggro and !self.player.dead and dist < e.aggro_range) e.aggro = true;
        if (!e.boss and e.aggro and dist > e.aggro_range * 2.3) {
            e.aggro = false;
            e.state = .idle;
        }
        if (e.aggro) e.facing = e.facing.lerp(dir, core.clamp(dt * 7.0, 0, 1)).normalized();

        switch (e.state) {
            .idle => {
                if (e.aggro) e.state = .chase;
            },
            .chase => {
                if (e.aggro and e.cooldown <= 0 and e.boss and dist > 1.7) {
                    e.state = .special;
                    e.timer = 0.70;
                    e.state_time = 0.70;
                    e.telegraph = 0;
                    e.special +|= 1;
                    e.cooldown = 4.2;
                    return;
                }
                if (e.ranged) {
                    if (e.aggro and e.cooldown <= 0 and dist < 9.0 and dist > 1.2) {
                        e.state = .windup;
                        e.timer = 0.62;
                        e.state_time = 0.62;
                        e.telegraph = 0;
                        return;
                    }
                    var mv = Vec2{};
                    if (dist > 5.8) mv = dir;
                    if (dist < 3.4) mv = dir.mul(-1);
                    if (mv.lengthSq() > 0.01) self.enemyMove(e, mv, dt, 1.0);
                } else {
                    if (e.aggro and e.cooldown <= 0 and dist < 1.18 + e.radius) {
                        e.state = .windup;
                        e.timer = 0.44;
                        e.state_time = 0.44;
                        e.telegraph = 0;
                        return;
                    }
                    if (e.aggro and dist > 0.95) self.enemyMove(e, dir, dt, 1.0);
                }
            },
            .windup => {
                e.timer -= dt;
                e.telegraph = 1.0 - core.clamp(e.timer / @max(e.state_time, 0.01), 0, 1);
                if (e.timer <= 0) {
                    e.state = .attack;
                    e.timer = 0.18;
                    self.performEnemyAttack(e, dir, dist);
                }
            },
            .attack => {
                e.timer -= dt;
                if (e.timer <= 0) {
                    e.state = .recover;
                    e.timer = 0.24;
                }
            },
            .recover => {
                e.timer -= dt;
                if (e.timer <= 0) {
                    e.state = .chase;
                    e.cooldown = if (e.ranged) 1.35 else 0.85;
                }
            },
            .hurt => {
                e.timer -= dt;
                if (e.timer <= 0) e.state = .chase;
            },
            .special => {
                e.timer -= dt;
                e.telegraph = 1.0 - core.clamp(e.timer / @max(e.state_time, 0.01), 0, 1);
                if (e.timer <= 0) {
                    self.executeBossSpecial(e, dir, dist);
                    e.state = .recover;
                    e.timer = 0.38;
                    e.cooldown = 3.4;
                }
            },
            .dormant, .dead => {},
        }

        var j: usize = 0;
        while (j < self.zone.enemy_count) : (j += 1) {
            if (index == j) continue;
            const o = &self.zone.enemies[j];
            if (!o.active or o.state == .dead or o.state == .dormant) continue;
            const d = e.pos.sub(o.pos);
            const rr = e.radius + o.radius;
            if (d.lengthSq() < rr * rr and d.lengthSq() > 0.0001) {
                const push = d.normalized().mul(dt * 0.6);
                wu.moveCircle(&self.zone, &e.pos, push, e.radius);
            }
        }
    }

    fn enemyMove(self: *Game, e: *core.Enemy, dir: Vec2, dt: f32, mult: f32) void {
        const delta = dir.mul(e.speed * mult * dt);
        wu.moveCircle(&self.zone, &e.pos, delta, e.radius);
    }

    fn performEnemyAttack(self: *Game, e: *core.Enemy, dir: Vec2, dist: f32) void {
        const origin = e.pos.add(dir.mul(0.35));
        if (e.ranged) {
            switch (e.kind) {
                .archer => {
                    self.spawnProjectile(.arrow, origin, dir, 9.5, e.damage, true);
                    self.audio.playSfx(.arrow);
                },
                .darius => {
                    var k: i32 = -1;
                    while (k <= 1) : (k += 1) {
                        const d = rotateVec(dir, @as(f32, @floatFromInt(k)) * 0.22);
                        self.spawnProjectile(.arrow, origin, d, 10.5, e.damage * 0.8, true);
                    }
                    self.audio.playSfx(.arrow);
                },
                .morvane => {
                    var k: i32 = -2;
                    while (k <= 2) : (k += 1) {
                        const d = rotateVec(dir, @as(f32, @floatFromInt(k)) * 0.18);
                        self.spawnProjectile(.blood_orb, origin, d, 6.8, e.damage * 0.7, true);
                    }
                    self.audio.playSfx(.explosion);
                },
                else => {
                    self.spawnProjectile(.blood_orb, origin, dir, 6.2, e.damage, true);
                    self.audio.playSfx(.explosion);
                },
            }
            return;
        }
        self.audio.playSfx(.swing);
        self.burst(.slash, origin, 3, core.rgba(240, 210, 170, 160), 1.5, 2.4, 0.25);
        if (dist < 1.55 + e.radius) self.damagePlayer(e.damage, e.pos);
        if (e.boss and e.kind == .vane) {
            self.spawnProjectile(.shockwave, e.pos, Vec2{ .x = 0, .y = 1 }, 0, e.damage * 0.55, true);
        }
    }

    fn executeBossSpecial(self: *Game, e: *core.Enemy, dir: Vec2, dist: f32) void {
        switch (e.kind) {
            .vane, .captain => {
                var k: usize = 0;
                while (k < 5) : (k += 1) wu.moveCircle(&self.zone, &e.pos, dir.mul(0.55), e.radius);
                self.burst(.dust, e.pos, 12, core.rgba(170, 150, 120, 160), 2.0, 3.5, 0.7);
                self.audio.playSfx(.explosion);
                self.shake = @max(self.shake, 0.45);
                self.spawnProjectile(.shockwave, e.pos, Vec2{ .x = 0, .y = 1 }, 0, e.damage * 0.8, true);
                if (e.pos.dist(self.player.pos) < 2.0) self.damagePlayer(e.damage * 1.15, e.pos);
            },
            .darius => {
                var tries: u8 = 0;
                while (tries < 12) : (tries += 1) {
                    const a = self.rng.range(0, std.math.tau);
                    const cand = self.player.pos.add(rotateVec(.{ .x = 4.4, .y = 0 }, a));
                    if (wu.isWalkable(&self.zone, cand, e.radius)) {
                        e.pos = cand;
                        break;
                    }
                }
                self.burst(.smoke, e.pos, 10, core.rgba(90, 40, 70, 160), 1.8, 4.0, 0.6);
                var k: i32 = -2;
                while (k <= 2) : (k += 1) {
                    const d = rotateVec(self.player.pos.sub(e.pos).normalized(), @as(f32, @floatFromInt(k)) * 0.16);
                    self.spawnProjectile(.blood_orb, e.pos, d, 7.2, e.damage * 0.7, true);
                }
                self.audio.playSfx(.arrow);
            },
            .morvane => {
                var k: usize = 0;
                while (k < 10) : (k += 1) {
                    const a = @as(f32, @floatFromInt(k)) / 10.0 * std.math.tau;
                    const d = Vec2{ .x = @cos(a), .y = @sin(a) };
                    self.spawnProjectile(.blood_orb, e.pos, d, 5.6, e.damage * 0.65, true);
                }
                self.spawnProjectile(.shockwave, e.pos, Vec2{ .x = 0, .y = 1 }, 0, e.damage * 0.8, true);
                self.audio.playSfx(.boss_roar);
                self.shake = @max(self.shake, 0.6);
            },
            else => {
                _ = dist;
                var k: i32 = -1;
                while (k <= 1) : (k += 1) {
                    const d = rotateVec(dir, @as(f32, @floatFromInt(k)) * 0.2);
                    self.spawnProjectile(.blood_orb, e.pos, d, 6.0, e.damage, true);
                }
            },
        }
    }

    fn summonWraiths(self: *Game, center: Vec2, count: u8) void {
        var n: u8 = 0;
        while (n < count) : (n += 1) {
            if (self.zone.enemy_count >= core.MAX_ENEMIES) return;
            const stats = core.enemyStats(.wraith);
            var pos = center.add(.{ .x = self.rng.range(-2.6, 2.6), .y = self.rng.range(-2.6, 2.6) });
            if (!wu.isWalkable(&self.zone, pos, stats.radius)) pos = center.add(.{ .x = 0.8, .y = 0.8 });
            const idx = self.zone.enemy_count;
            self.zone.enemies[idx] = .{
                .active = true,
                .kind = .wraith,
                .pos = pos,
                .home = pos,
                .hp = stats.hp,
                .max_hp = stats.hp,
                .damage = stats.damage,
                .speed = stats.speed,
                .radius = stats.radius,
                .state = .chase,
                .level = self.player.level,
                .xp = stats.xp,
                .coins = stats.coins,
                .boss = false,
                .aggro = true,
                .aggro_range = stats.aggro,
                .scale = stats.scale,
                .ranged = stats.ranged,
                .spawn_id = @intCast(idx),
                .anim_t = self.rng.float() * 3.0,
            };
            self.zone.enemy_count += 1;
            self.burst(.smoke, pos, 10, core.rgba(60, 90, 90, 160), 1.8, 4.0, 0.8);
        }
        self.morvane_summons +|= 1;
    }

    fn updateProjectiles(self: *Game, dt: f32) void {
        var i: usize = 0;
        while (i < core.MAX_PROJECTILES) : (i += 1) {
            const p = &self.projectiles[i];
            if (!p.active) continue;
            p.life -= dt;
            p.pos = p.pos.add(p.vel.mul(dt));
            if (p.vel.lengthSq() > 0.001) p.rot = std.math.atan2(p.vel.y, p.vel.x);
            if (p.kind == .shockwave) {
                p.grow += dt;
                p.radius = 0.5 + p.grow * 2.6;
            }
            if (p.hostile and !p.hit_player and !self.player.dead) {
                const rr = p.radius + 0.34;
                if (p.pos.distSq(self.player.pos) < rr * rr) {
                    self.damagePlayer(p.damage, p.pos);
                    p.hit_player = true;
                    if (p.kind != .shockwave) {
                        p.active = false;
                        continue;
                    }
                }
            }
            if (p.life <= 0) p.active = false;
        }
    }

    fn updateParticles(self: *Game, dt: f32) void {
        var i: usize = 0;
        while (i < core.MAX_PARTICLES) : (i += 1) {
            const p = &self.particles[i];
            if (!p.active) continue;
            p.life -= dt;
            if (p.life <= 0) {
                p.active = false;
                continue;
            }
            p.pos = p.pos.add(p.vel.mul(dt));
            p.z += p.vz * dt;
            p.vz -= p.gravity * dt;
            p.vel = p.vel.mul(@max(0, 1.0 - p.drag * dt));
            p.rot += dt * 2.0;
        }
    }

    fn spawnParticle(self: *Game, kind: core.ParticleKind, pos: Vec2, z: f32, vel: Vec2, color: Color, size: f32, life: f32) void {
        var i: usize = 0;
        while (i < core.MAX_PARTICLES) : (i += 1) {
            const p = &self.particles[i];
            if (p.active) continue;
            p.* = .{
                .active = true,
                .pos = pos,
                .z = z,
                .vel = vel,
                .vz = switch (kind) {
                    .ember, .holy, .mote => self.rng.range(0.3, 1.1),
                    .blood => self.rng.range(0.2, 1.4),
                    else => self.rng.range(0.1, 0.5),
                },
                .life = life,
                .max_life = life,
                .size = size,
                .color = color,
                .kind = kind,
                .gravity = switch (kind) {
                    .blood => 3.0,
                    .dust, .smoke => 0.4,
                    .ember, .holy, .mote => -0.15,
                    .leaf => 0.25,
                    else => 0,
                },
                .drag = switch (kind) {
                    .dust, .smoke => 1.8,
                    .leaf => 0.8,
                    else => 0.2,
                },
                .rot = self.rng.range(0, std.math.tau),
            };
            return;
        }
    }

    fn burst(self: *Game, kind: core.ParticleKind, pos: Vec2, count: usize, color: Color, speed: f32, size: f32, life: f32) void {
        var i: usize = 0;
        while (i < count) : (i += 1) {
            const a = self.rng.range(0, std.math.tau);
            const s = self.rng.range(speed * 0.3, speed);
            self.spawnParticle(kind, pos, self.rng.range(0.15, 0.8), .{ .x = @cos(a) * s, .y = @sin(a) * s }, color, size * self.rng.range(0.7, 1.3), life * self.rng.range(0.7, 1.2));
        }
    }

    fn updateFloaters(self: *Game, dt: f32) void {
        var i: usize = 0;
        while (i < core.MAX_FLOATERS) : (i += 1) {
            const f = &self.floaters[i];
            if (!f.active) continue;
            f.life -= dt;
            f.z += dt * 0.65;
            if (f.life <= 0) f.active = false;
        }
    }

    fn updatePickups(self: *Game, dt: f32) void {
        if (self.player.dead) return;
        var i: usize = 0;
        while (i < self.zone.pickup_count) : (i += 1) {
            const p = &self.zone.pickups[i];
            if (!p.active) continue;
            p.bob += dt * 3.2;
            p.life -= dt;
            if (p.life <= 0) {
                p.active = false;
                continue;
            }
            const to = self.player.pos.sub(p.pos);
            const d = to.length();
            if (d < 2.4 and d > 0.001) {
                p.pos = p.pos.add(to.mul(dt * (4.0 + (2.4 - d) * 2.0)));
            }
            if (d < 0.55) {
                p.active = false;
                switch (p.kind) {
                    .coin => {
                        self.player.coins += p.value;
                        self.audio.playSfxPitch(.coin, 0.95 + self.rng.float() * 0.2, 0.55);
                        self.spawnTextFloater(p.pos, 0.9, "+{d}", p.value, core.rgba(240, 200, 100, 255), .text);
                    },
                    .potion => {
                        self.player.potions += 1;
                        self.audio.playSfx(.pickup);
                        self.spawnTextFloater(p.pos, 0.9, "Potion", 1, core.rgba(220, 130, 120, 255), .text);
                    },
                    .health => {
                        self.player.hp = @min(self.player.max_hp, self.player.hp + @as(f32, @floatFromInt(p.value)));
                        self.audio.playSfx(.heal);
                        self.spawnNumberFloater(p.pos, 0.9, p.value, core.rgba(140, 230, 150, 255), .heal);
                    },
                }
                self.burst(.spark, p.pos, 6, core.rgba(240, 210, 120, 180), 1.4, 2.4, 0.4);
            }
        }
    }

    fn updateCompanion(self: *Game, dt: f32) void {
        var i: usize = 0;
        while (i < self.zone.npc_count) : (i += 1) {
            const n = &self.zone.npcs[i];
            if (!n.active or !n.following) continue;
            const target = self.player.pos.add(.{ .x = -self.player.facing.x * 1.15 + 0.45, .y = -self.player.facing.y * 1.15 - 0.45 });
            const to = target.sub(n.pos);
            const d = to.length();
            if (d > 12) {
                n.pos = target;
                continue;
            }
            if (d > 1.25) {
                const dir = to.normalized();
                wu.moveCircle(&self.zone, &n.pos, dir.mul(@min(4.2, d * 3.2) * dt), 0.24);
                n.facing = dir;
                n.anim_t += dt * 7.0;
            } else {
                n.anim_t += dt * 2.0;
                if (self.player.pos.distSq(n.pos) > 0.01) n.facing = self.player.pos.sub(n.pos).normalized();
            }
        }
    }

    fn updateCamera(self: *Game, dt: f32) void {
        var target = iso.worldToIso(self.player.pos, 0);
        if (self.mode == .playing or self.mode == .dialogue or self.mode == .verse) {
            target = target.add(self.mouse.sub(CENTER).mul(0.055));
        }
        const follow = 1.0 - @exp(-dt * 5.4);
        self.cam.target.x = core.lerp(self.cam.target.x, target.x, follow);
        self.cam.target.y = core.lerp(self.cam.target.y, target.y, follow);
        const zoom_target: f32 = if (self.zone.boss_active) 1.02 else 1.12;
        self.cam.zoom = core.approach(self.cam.zoom, zoom_target, dt * 0.9);
        const hw = CENTER.x / self.cam.zoom;
        const hh = CENTER.y / self.cam.zoom;
        const min_x = -@as(f32, @floatFromInt(self.zone.h)) * core.ISO_X + hw;
        const max_x = @as(f32, @floatFromInt(self.zone.w)) * core.ISO_X - hw;
        const min_y = hh - 50;
        const max_y = @as(f32, @floatFromInt(@as(u32, self.zone.w) + @as(u32, self.zone.h))) * core.ISO_Y - hh;
        self.cam.target.x = if (min_x > max_x) (min_x + max_x) * 0.5 else core.clamp(self.cam.target.x, min_x, max_x);
        self.cam.target.y = if (min_y > max_y) (min_y + max_y) * 0.5 else core.clamp(self.cam.target.y, min_y, max_y);
        const sh = self.shake * 11.0;
        self.cam.offset = .{
            .x = CENTER.x + (self.rng.float() * 2.0 - 1.0) * sh,
            .y = CENTER.y + (self.rng.float() * 2.0 - 1.0) * sh,
        };
    }

    fn checkLowHealth(self: *Game) void {
        if (self.player.dead or self.progress.whisper_seen) return;
        if (self.player.hp / self.player.max_hp > 0.25) return;
        self.progress.whisper_seen = true;
        _ = self.progress.unlockVerse(.isaiah41_10);
        self.showWhisper("'Fear thou not; for I am with thee.' — Isaiah 41:10");
    }

    // =====================================================================
    // Rendering
    // =====================================================================

    pub fn render(self: *Game) void {
        rl.ClearBackground(core.rgba(7, 8, 13, 255));
        switch (self.mode) {
            .title => self.drawTitle(),
            .controls => {
                if (self.mode_return == .title) {
                    self.drawTitleArt(false);
                    self.drawDim(150);
                } else {
                    self.drawWorld();
                    self.drawAtmosphere();
                    self.drawHUD();
                    self.drawDim(170);
                }
                self.drawControls();
            },
            .epilogue => self.drawEpilogue(),
            .season2 => self.drawSeason2(),
            else => {
                const backdrop: story.Backdrop = if (self.mode == .dialogue or self.mode == .verse) self.dialogue_backdrop else .world;
                switch (backdrop) {
                    .world => {
                        self.drawWorld();
                        self.drawAtmosphere();
                    },
                    .black => self.drawBlackBackdrop(),
                    .court => self.drawCourtBackdrop(),
                    .dawn => self.drawDawnBackdrop(),
                }
                switch (self.mode) {
                    .playing => {
                        self.drawHUD();
                    },
                    .dialogue => {
                        self.drawHUD();
                        self.drawDialogue();
                    },
                    .verse => {
                        self.drawVerse();
                    },
                    .pause => {
                        self.drawHUD();
                        self.drawPause();
                    },
                    .journal => {
                        self.drawHUD();
                        self.drawJournal();
                    },
                    .upgrade => self.drawUpgrade(),
                    .shop => {
                        self.drawHUD();
                        self.drawShop();
                    },
                    .dead => self.drawDead(),
                    else => {},
                }
            },
        }
        if (self.flash > 0) {
            const a: u8 = @intFromFloat(core.clamp(self.flash, 0, 1) * 150.0);
            rl.DrawRectangle(0, 0, @intFromFloat(core.VIRTUAL_W), @intFromFloat(core.VIRTUAL_H), core.alpha(self.flash_color, a));
        }
        self.drawTransition();
    }

    fn worldScreen(self: *const Game, p: Vec2, z: f32) Vec2 {
        const s = iso.worldToIso(p, z);
        return .{
            .x = (s.x - self.cam.target.x) * self.cam.zoom + self.cam.offset.x,
            .y = (s.y - self.cam.target.y) * self.cam.zoom + self.cam.offset.y,
        };
    }

    fn drawWorld(self: *Game) void {
        rl.BeginMode2D(self.cam);
        self.drawTiles();
        self.drawFlatProps();
        self.drawTelegraphs();
        self.drawSortedWorld();
        self.drawInteractMarkers();
        self.drawProjectiles();
        self.drawPickups();
        self.drawParticles();
        self.drawFloaters();
        self.drawPlayerLight();
        rl.EndMode2D();
    }

    fn drawTiles(self: *Game) void {
        const z = &self.zone;
        var y: i32 = 0;
        const h: i32 = @intCast(z.h);
        const w: i32 = @intCast(z.w);
        while (y < h) : (y += 1) {
            var x: i32 = 0;
            while (x < w) : (x += 1) {
                const tile = z.tileAt(x, y);
                if (tile == .void) continue;
                const center_w = Vec2{ .x = @as(f32, @floatFromInt(x)) + 0.5, .y = @as(f32, @floatFromInt(y)) + 0.5 };
                const screen = self.worldScreen(center_w, 0);
                if (screen.x < -90 or screen.x > core.VIRTUAL_W + 90 or screen.y < -80 or screen.y > core.VIRTUAL_H + 130) continue;

                const center = iso.worldToIso(center_w, 0);
                const top = Vec2{ .x = center.x, .y = center.y - core.ISO_Y };
                const right = Vec2{ .x = center.x + core.ISO_X, .y = center.y };
                const bottom = Vec2{ .x = center.x, .y = center.y + core.ISO_Y };
                const left = Vec2{ .x = center.x - core.ISO_X, .y = center.y };
                const base = tileBaseColor(tile);
                const hv = core.hash2(x, y, 0x9E3779B9);
                const vary = 0.92 + @as(f32, @floatFromInt(hv & 255)) / 255.0 * 0.16;
                var color = core.shadeColor(base, vary);
                if (tile == .water) {
                    const wave = 0.10 + 0.08 * @sin(self.time * 1.8 + @as(f32, @floatFromInt(x)) * 0.6 + @as(f32, @floatFromInt(y)) * 0.35);
                    color = core.mixColor(color, core.rgba(142, 190, 204, 255), wave);
                }

                if (z.tileAt(x + 1, y) == .void) {
                    const drop = 18.0;
                    iso.drawQuad(right, bottom, .{ .x = bottom.x, .y = bottom.y + drop }, .{ .x = right.x, .y = right.y + drop }, core.shadeColor(color, 0.56));
                }
                if (z.tileAt(x, y + 1) == .void) {
                    const drop = 18.0;
                    iso.drawQuad(bottom, left, .{ .x = left.x, .y = left.y + drop }, .{ .x = bottom.x, .y = bottom.y + drop }, core.shadeColor(color, 0.44));
                }

                iso.drawQuad(top, right, bottom, left, color);
                iso.drawQuadLines(top, right, bottom, left, core.alpha(core.shadeColor(color, 0.82), 90));
                self.drawTileDetail(tile, center, top, right, bottom, left, hv);
            }
        }
    }

    fn drawTileDetail(self: *Game, tile: core.Tile, center: Vec2, top: Vec2, right: Vec2, bottom: Vec2, left: Vec2, hv: u32) void {
        const ink = core.rgba(18, 18, 20, 50);
        const light = core.alpha(core.WHITE, 22);
        switch (tile) {
            .grass, .grass_dark => {
                if ((hv & 7) == 0) {
                    const p = Vec2.lerp(center, top, 0.28);
                    const sway = @sin(self.time * 1.4 + @as(f32, @floatFromInt(hv & 63))) * 2.0;
                    rl.DrawLineEx(iso.toRl(p), .{ .x = p.x + sway, .y = p.y - 6 }, 1.1, core.rgba(136, 160, 92, 130));
                    rl.DrawLineEx(.{ .x = p.x + 4, .y = p.y + 2 }, .{ .x = p.x + 5 + sway, .y = p.y - 4 }, 1.0, core.rgba(112, 142, 78, 110));
                }
            },
            .path, .dirt, .sand => {
                if ((hv & 3) == 0) {
                    const p = Vec2.lerp(center, top, @as(f32, @floatFromInt((hv >> 8) & 31)) / 80.0);
                    rl.DrawCircleV(iso.toRl(p), 1.2, core.alpha(core.shadeColor(tileBaseColor(tile), 0.7), 80));
                }
            },
            .stone, .cobble, .marble => {
                rl.DrawLineEx(iso.toRl(left), iso.toRl(right), 1.0, ink);
                rl.DrawLineEx(iso.toRl(top), iso.toRl(bottom), 1.0, core.alpha(ink, 28));
                if ((hv & 15) == 0) {
                    const p = Vec2.lerp(center, right, 0.2);
                    rl.DrawLineEx(iso.toRl(p), .{ .x = p.x + 9, .y = p.y + 3 }, 1.0, core.alpha(ink, 70));
                }
                if (tile == .marble) rl.DrawLineEx(iso.toRl(top), iso.toRl(center), 1.0, light);
            },
            .wood => {
                rl.DrawLineEx(iso.toRl(left), iso.toRl(right), 1.2, core.rgba(52, 35, 22, 90));
                if ((hv & 7) == 0) {
                    rl.DrawCircleV(iso.toRl(Vec2.lerp(center, left, 0.5)), 1.2, core.rgba(30, 22, 18, 110));
                }
            },
            .water => {
                const t = self.time * 1.3;
                const a = Vec2{ .x = center.x - 18 + @sin(t + @as(f32, @floatFromInt(hv & 15))) * 5, .y = center.y - 3 };
                const b = Vec2{ .x = center.x + 12 + @cos(t * 0.8 + @as(f32, @floatFromInt(hv & 31))) * 4, .y = center.y + 2 };
                rl.DrawLineEx(iso.toRl(a), iso.toRl(b), 1.2, core.rgba(190, 225, 230, 80));
            },
            .carpet => {
                const i = 0.72;
                const a = Vec2.lerp(top, center, 1.0 - i);
                const b = Vec2.lerp(right, center, 1.0 - i);
                const c = Vec2.lerp(bottom, center, 1.0 - i);
                const d = Vec2.lerp(left, center, 1.0 - i);
                iso.drawQuadLines(a, b, c, d, core.rgba(212, 176, 104, 120));
            },
            .blood => {
                rl.DrawCircleV(iso.toRl(center), 5.0, core.rgba(42, 8, 12, 100));
                rl.DrawCircleV(iso.toRl(Vec2.lerp(center, right, 0.3)), 2.6, core.rgba(64, 12, 18, 90));
            },
            .hedge => {
                rl.DrawEllipse(@intFromFloat(center.x), @intFromFloat(center.y), 26, 12, core.rgba(36, 62, 34, 60));
            },
            .void => {},
        }
    }

    fn drawFlatProps(self: *Game) void {
        var i: usize = 0;
        const count: usize = self.zone.prop_count;
        while (i < count) : (i += 1) {
            const p = &self.zone.props[i];
            if (!p.active) continue;
            if (!p.flat and p.kind != .carpet_rug and p.kind != .flowerbed and p.kind != .bridge and p.kind != .blood_rune) continue;
            props.drawFlatProp(self.art, p.*, self.time);
        }
    }

    fn drawTelegraphs(self: *Game) void {
        var i: usize = 0;
        const count: usize = self.zone.enemy_count;
        while (i < count) : (i += 1) {
            const e = &self.zone.enemies[i];
            if (!e.active or e.state == .dead or e.state == .dormant) continue;
            if (e.state != .windup and e.state != .special) continue;
            const t = core.clamp(e.telegraph, 0, 1);
            const radius: f32 = if (e.boss) 2.6 else 1.35;
            const color = core.mixColor(core.rgba(224, 176, 86, 255), core.rgba(220, 48, 42, 255), t);
            const center = iso.worldToIso(e.pos, 0);
            iso.drawEllipse(center.x, center.y, radius * core.TILE_W * 0.5, radius * core.TILE_H * 0.5, core.alpha(color, @intFromFloat(18.0 + t * 32.0)));
            draw.ringWorld(e.pos, 0.02, radius, 2.0 + t * 1.5, core.alpha(color, @intFromFloat(70.0 + t * 120.0)));
            if (e.state == .special) {
                const p = self.worldScreen(e.pos, 1.7);
                rl.DrawCircleV(.{ .x = p.x, .y = p.y }, 4.0 + t * 2.0, core.alpha(core.rgba(245, 208, 120, 255), 180));
            }
        }
    }

    fn drawSortedWorld(self: *Game) void {
        var items: [core.MAX_PROPS + core.MAX_NPCS + core.MAX_ENEMIES + 1]RenderItem = undefined;
        var n: usize = 0;
        var i: usize = 0;
        const pc: usize = self.zone.prop_count;
        while (i < pc) : (i += 1) {
            const p = &self.zone.props[i];
            if (!p.active or p.flat) continue;
            items[n] = .{ .depth = p.pos.x + p.pos.y, .kind = .prop, .index = @intCast(i) };
            n += 1;
        }
        i = 0;
        const nc: usize = self.zone.npc_count;
        while (i < nc) : (i += 1) {
            const npc = &self.zone.npcs[i];
            if (!npc.active) continue;
            items[n] = .{ .depth = npc.pos.x + npc.pos.y + 0.01, .kind = .npc, .index = @intCast(i) };
            n += 1;
        }
        i = 0;
        const ec: usize = self.zone.enemy_count;
        while (i < ec) : (i += 1) {
            const e = &self.zone.enemies[i];
            if (!e.active) continue;
            items[n] = .{ .depth = e.pos.x + e.pos.y, .kind = .enemy, .index = @intCast(i) };
            n += 1;
        }
        items[n] = .{ .depth = self.player.pos.x + self.player.pos.y + 0.02, .kind = .player, .index = 0 };
        n += 1;
        std.sort.insertion(RenderItem, items[0..n], {}, renderLessThan);

        i = 0;
        while (i < n) : (i += 1) {
            const it = items[i];
            switch (it.kind) {
                .prop => {
                    const p = &self.zone.props[it.index];
                    props.drawProp(self.art, p.*, self.time);
                },
                .npc => self.drawNpc(&self.zone.npcs[it.index]),
                .enemy => self.drawEnemy(&self.zone.enemies[it.index]),
                .player => self.drawPlayerWorld(),
            }
        }
    }

    fn drawNpc(self: *Game, npc: *core.Npc) void {
        const base = iso.worldToIso(npc.pos, 0);
        const moving = npc.following and npc.pos.distSq(self.player.pos) > 2.0;
        chars.drawCharacter(npc.char, base, 1.0, npc.facing, npc.anim_t, moving, 0, 0, false, 0, 255);
        if (npc.name.len > 0 and self.player.pos.distSq(npc.pos) < 20.0) {
            const p = self.worldScreen(npc.pos, 1.85);
            gfx.drawTextCenteredShadow(gfx.getFont(.serif_small), npc.name, p.x, p.y, 16, 0.5, core.rgba(235, 220, 180, 230), core.rgba(0, 0, 0, 190), 1.5);
        }
    }

    fn drawEnemy(self: *Game, e: *core.Enemy) void {
        const base = iso.worldToIso(e.pos, 0);
        const moving = e.state == .chase or e.state == .recover;
        const attack: f32 = if (e.state == .attack) 1.0 else 0.0;
        chars.drawCharacter(
            core.charForEnemy(e.kind),
            base,
            e.scale,
            e.facing,
            e.anim_t,
            moving,
            attack,
            e.hit_flash,
            e.state == .dead,
            e.death_timer,
            255,
        );
        if (e.state != .dead and e.hp < e.max_hp and !e.boss) {
            const p = self.worldScreen(e.pos, 1.55 + e.scale * 0.3);
            const w: f32 = 38.0;
            const r = Rect{ .x = p.x - w * 0.5, .y = p.y, .w = w, .h = 5.0 };
            rl.DrawRectangleRec(.{ .x = r.x, .y = r.y, .width = r.w, .height = r.h }, core.rgba(10, 8, 9, 190));
            const frac = core.clamp(e.hp / e.max_hp, 0, 1);
            rl.DrawRectangleRec(.{ .x = r.x + 1, .y = r.y + 1, .width = (r.w - 2) * frac, .height = r.h - 2 }, core.rgba(184, 58, 54, 235));
        }
        if (e.state == .dead) return;
        if (e.boss and e.telegraph > 0.01 and e.state == .special) {
            const p = self.worldScreen(e.pos, 2.3 * e.scale);
            gfx.drawTextCentered(gfx.getFont(.serif_big), "!", p.x, p.y, 30, 1, core.rgba(245, 210, 130, 230));
        }
    }

    fn drawPlayerWorld(self: *Game) void {
        const p = &self.player;
        const base = iso.worldToIso(p.pos, 0);
        var alpha: u8 = 255;
        if (p.invuln > 0 and !p.dead) {
            const phase = @mod(self.time, 0.16);
            if (phase < 0.07) alpha = 110;
        }
        if (p.dead) {
            chars.drawCharacter(.eliab, base, 1.0, p.facing, p.anim_t, false, 0, p.hurt_flash, true, self.death_timer, 255);
            return;
        }
        if (p.pray_timer > 0 or p.resolve > 0) {
            draw.glowAdditive(self.art, .{ .x = base.x, .y = base.y - 12 }, 70, core.alpha(core.rgba(255, 222, 150, 255), if (p.pray_timer > 0) 70 else 32));
        }
        const facing = if (p.attack_anim > 0) p.aim else p.facing;
        chars.drawCharacter(.eliab, base, 1.0, facing, p.anim_t, p.moving, p.attack_anim, p.hurt_flash, false, 0, alpha);
        if (p.attack_anim > 0) self.drawSlashArc(base);
        if (p.combo == 3 and p.attack_anim > 0) {
            draw.ringWorld(p.pos, 0.15, 1.4, 2.0, core.alpha(core.rgba(255, 224, 150, 255), @intFromFloat((1.0 - p.attack_anim) * 110.0)));
        }
    }

    fn drawSlashArc(self: *Game, base: Vec2) void {
        const t = core.clamp(self.player.attack_anim, 0, 1);
        const center = Vec2{ .x = base.x, .y = base.y - 21 };
        const a0 = self.player.swing_angle - 1.15;
        const a1 = self.player.swing_angle + 1.15;
        const radius = 30.0 + t * 22.0;
        var k: usize = 0;
        while (k < 9) : (k += 1) {
            const t0 = @as(f32, @floatFromInt(k)) / 9.0;
            const t1 = @as(f32, @floatFromInt(k + 1)) / 9.0;
            const p0 = Vec2{ .x = center.x + @cos(core.lerp(a0, a1, t0)) * radius, .y = center.y + @sin(core.lerp(a0, a1, t0)) * radius * 0.55 };
            const p1 = Vec2{ .x = center.x + @cos(core.lerp(a0, a1, t1)) * radius, .y = center.y + @sin(core.lerp(a0, a1, t1)) * radius * 0.55 };
            rl.DrawLineEx(iso.toRl(p0), iso.toRl(p1), 3.5, core.alpha(core.rgba(255, 238, 188, 255), @intFromFloat((1.0 - t) * 190.0)));
            rl.DrawLineEx(iso.toRl(p0), iso.toRl(p1), 1.2, core.alpha(core.WHITE, @intFromFloat((1.0 - t) * 220.0)));
        }
    }

    fn drawPlayerLight(self: *Game) void {
        const p = self.player;
        if (p.dead) return;
        const base = iso.worldToIso(p.pos, 0);
        const dark = self.zone.night or self.zone.fog > 0.18 or self.zone.id == .sanctum or self.zone.id == .manor;
        if (dark) {
            draw.glowAdditive(self.art, .{ .x = base.x, .y = base.y - 10 }, 120, core.alpha(self.zone.glow_color, 30));
        }
    }

    fn drawInteractMarkers(self: *Game) void {
        var i: usize = 0;
        const count: usize = self.zone.interact_count;
        while (i < count) : (i += 1) {
            const it = &self.zone.interactables[i];
            if (!it.active or it.used or it.kind == .none) continue;
            const selected = if (self.prompt_idx) |pi| pi == i else false;
            const bob = @sin(self.time * 2.2 + @as(f32, @floatFromInt(i))) * 0.10;
            const p = iso.worldToIso(it.pos, 1.45 + bob);
            const size: f32 = if (selected) 8.0 else 5.5;
            const color = if (selected) core.rgba(255, 224, 146, 245) else core.rgba(214, 186, 120, 185);
            iso.drawQuad(.{ .x = p.x, .y = p.y - size }, .{ .x = p.x + size * 0.7, .y = p.y }, .{ .x = p.x, .y = p.y + size }, .{ .x = p.x - size * 0.7, .y = p.y }, color);
            if (selected) {
                draw.ringWorld(it.pos, 0.03, it.radius, 1.6, core.rgba(226, 196, 128, 100));
                const label = if (it.label.len > 0) it.label else interactLabel(it.kind);
                const lp = self.worldScreen(it.pos, 2.0);
                gfx.drawTextCenteredShadow(gfx.getFont(.serif_small), label, lp.x, lp.y, 16, 0.4, core.rgba(245, 232, 202, 235), core.rgba(0, 0, 0, 200), 1.5);
            }
        }
    }

    fn drawProjectiles(self: *Game) void {
        var i: usize = 0;
        while (i < core.MAX_PROJECTILES) : (i += 1) {
            const p = &self.projectiles[i];
            if (!p.active) continue;
            const base = iso.worldToIso(p.pos, p.z);
            const alpha: u8 = if (p.max_life > 0) @intFromFloat(core.clamp(p.life / p.max_life, 0, 1) * 255.0) else 255;
            switch (p.kind) {
                .arrow => {
                    const dir = iso.worldToIso(p.pos.add(p.vel.normalized().mul(0.45)), p.z).sub(base);
                    const tip = base.add(dir);
                    const tail = base.sub(dir.mul(0.5));
                    rl.DrawLineEx(iso.toRl(tail), iso.toRl(tip), 2.0, core.alpha(core.rgba(222, 206, 172, 255), alpha));
                    rl.DrawCircleV(iso.toRl(tip), 2.2, core.alpha(core.rgba(235, 226, 200, 255), alpha));
                    const side = (Vec2{ .x = -dir.y, .y = dir.x }).normalized().mul(3.0);
                    rl.DrawLineEx(iso.toRl(tip), iso.toRl(tip.sub(dir.mul(0.18)).add(side)), 1.2, core.alpha(core.rgba(190, 168, 130, 255), alpha));
                    rl.DrawLineEx(iso.toRl(tip), iso.toRl(tip.sub(dir.mul(0.18)).sub(side)), 1.2, core.alpha(core.rgba(190, 168, 130, 255), alpha));
                },
                .blood_orb => {
                    draw.glowAdditive(self.art, base, 26, core.alpha(core.rgba(210, 48, 62, 255), @intFromFloat(@as(f32, @floatFromInt(alpha)) * 0.45)));
                    rl.DrawCircleV(iso.toRl(base), 6.0, core.alpha(core.rgba(150, 24, 38, 255), alpha));
                    rl.DrawCircleV(iso.toRl(base), 3.2, core.alpha(core.rgba(240, 110, 106, 255), alpha));
                    rl.DrawCircleV(iso.toRl(base), 1.2, core.alpha(core.rgba(255, 225, 210, 255), alpha));
                },
                .shockwave => {
                    const a: u8 = @intFromFloat(core.clamp(p.life / p.max_life, 0, 1) * 160.0);
                    draw.ringWorld(p.pos, 0.03, p.radius, 4.0, core.rgba(214, 74, 64, a));
                    draw.ringWorld(p.pos, 0.04, p.radius * 0.78, 2.0, core.rgba(255, 186, 120, @intFromFloat(@as(f32, @floatFromInt(a)) * 0.7)));
                },
                .holy => {
                    draw.glowAdditive(self.art, base, 30, core.alpha(core.rgba(255, 226, 150, 255), alpha));
                    rl.DrawCircleV(iso.toRl(base), 5.0, core.alpha(core.rgba(255, 242, 204, 255), alpha));
                },
                .slash_wave => {
                    rl.DrawLineEx(iso.toRl(base.sub(.{ .x = 12, .y = 0 })), iso.toRl(base.add(.{ .x = 12, .y = 0 })), 3.0, core.alpha(core.rgba(255, 230, 176, 255), alpha));
                },
            }
        }
    }

    fn drawParticles(self: *Game) void {
        var i: usize = 0;
        while (i < core.MAX_PARTICLES) : (i += 1) {
            const p = &self.particles[i];
            if (!p.active) continue;
            const base = iso.worldToIso(p.pos, p.z);
            const frac = if (p.max_life > 0) core.clamp(p.life / p.max_life, 0, 1) else 1;
            const color = core.alpha(p.color, @intFromFloat(@as(f32, @floatFromInt(p.color.a)) * frac));
            switch (p.kind) {
                .ring => {
                    const t = 1.0 - frac;
                    const r = 8.0 + t * 48.0 * p.size;
                    rl.DrawEllipseLines(@intFromFloat(base.x), @intFromFloat(base.y), r, r * 0.45, color);
                    rl.DrawEllipseLines(@intFromFloat(base.x), @intFromFloat(base.y), r * 0.65, r * 0.30, core.alpha(color, color.a / 2));
                },
                .slash => {
                    const dir = iso.worldToIso(p.pos.add(p.vel.normalized().mul(0.5)), p.z).sub(base).normalized();
                    const tip = base.add(dir.mul(24.0 * p.size));
                    rl.DrawLineEx(iso.toRl(base), iso.toRl(tip), 2.0, color);
                },
                .holy, .ember, .mote, .spark => {
                    draw.glowAdditive(self.art, base, 10.0 * p.size, core.alpha(p.color, @intFromFloat(@as(f32, @floatFromInt(p.color.a)) * frac * 0.7)));
                    rl.DrawCircleV(iso.toRl(base), 1.8 * p.size, color);
                },
                .blood => {
                    rl.DrawCircleV(iso.toRl(base), 2.4 * p.size, color);
                },
                .dust, .smoke => {
                    rl.DrawCircleV(iso.toRl(base), (2.5 + (1.0 - frac) * 4.0) * p.size, color);
                },
                .leaf => {
                    rl.DrawCircleV(iso.toRl(base), 2.6 * p.size, color);
                },
            }
        }
    }

    fn drawFloaters(self: *Game) void {
        var i: usize = 0;
        while (i < core.MAX_FLOATERS) : (i += 1) {
            const f = &self.floaters[i];
            if (!f.active) continue;
            const base = iso.worldToIso(f.pos, f.z);
            const alpha: u8 = @intFromFloat(core.clamp(f.life / f.max_life, 0, 1) * 255.0);
            const text = f.buf[0..f.len];
            const big = f.kind == .crit;
            const font = if (f.kind == .text or f.kind == .xp) gfx.getFont(.sans) else gfx.getFont(.sans_big);
            const size: f32 = if (big) 32 else if (f.kind == .text or f.kind == .xp) 17 else 24;
            const color = core.alpha(f.color, alpha);
            const w = gfx.measure(font, text, size, 0.5).x;
            gfx.drawTextShadow(font, text, base.x - w * 0.5, base.y - size * 0.5, size, 0.5, color, core.rgba(0, 0, 0, alpha), 1.6);
        }
    }

    fn drawPickups(self: *Game) void {
        var i: usize = 0;
        const count: usize = self.zone.pickup_count;
        while (i < count) : (i += 1) {
            const p = &self.zone.pickups[i];
            if (!p.active) continue;
            const z = 0.30 + @sin(p.bob) * 0.06;
            const base = iso.worldToIso(p.pos, z);
            const blink: u8 = if (p.life < 5.0) @intFromFloat(120.0 + @sin(self.time * 12.0) * 100.0) else 220;
            switch (p.kind) {
                .coin => {
                    draw.glowAdditive(self.art, base, 16, core.alpha(core.rgba(255, 206, 92, 255), 50));
                    rl.DrawCircleV(iso.toRl(base), 6.0, core.rgba(160, 112, 34, blink));
                    rl.DrawCircleV(iso.toRl(base), 4.5, core.rgba(238, 190, 74, blink));
                    rl.DrawCircleV(iso.toRl(base), 2.0, core.rgba(255, 236, 166, blink));
                },
                .potion => {
                    draw.glowAdditive(self.art, base, 18, core.alpha(core.rgba(210, 70, 62, 255), 40));
                    rl.DrawRectangleRec(.{ .x = base.x - 3, .y = base.y - 8, .width = 6, .height = 5 }, core.rgba(210, 206, 186, blink));
                    rl.DrawCircleV(iso.toRl(.{ .x = base.x, .y = base.y + 1 }), 5.0, core.rgba(152, 38, 44, blink));
                    rl.DrawCircleV(iso.toRl(.{ .x = base.x - 1.5, .y = base.y - 0.5 }), 1.8, core.rgba(235, 120, 110, blink));
                },
                .health => {
                    draw.glowAdditive(self.art, base, 20, core.alpha(core.rgba(200, 60, 56, 255), 50));
                    rl.DrawRectangleRec(.{ .x = base.x - 6, .y = base.y - 2, .width = 12, .height = 4 }, core.rgba(220, 74, 68, blink));
                    rl.DrawRectangleRec(.{ .x = base.x - 2, .y = base.y - 6, .width = 4, .height = 12 }, core.rgba(220, 74, 68, blink));
                },
            }
        }
    }

    fn drawAtmosphere(self: *Game) void {
        const z = &self.zone;
        if (z.ambient_alpha > 0) {
            rl.DrawRectangle(0, 0, @intFromFloat(core.VIRTUAL_W), @intFromFloat(core.VIRTUAL_H), core.alpha(z.ambient, z.ambient_alpha));
        }
        if (z.night) {
            rl.DrawRectangle(0, 0, @intFromFloat(core.VIRTUAL_W), @intFromFloat(core.VIRTUAL_H), core.rgba(16, 22, 48, 44));
            var i: usize = 0;
            while (i < 34) : (i += 1) {
                const h = core.hash2(@intCast(i), 3, 0x51ED);
                const x = @as(f32, @floatFromInt(h & 1023)) / 1023.0 * core.VIRTUAL_W;
                const y = 40.0 + @as(f32, @floatFromInt((h >> 10) & 255)) / 255.0 * 300.0;
                const tw = 0.4 + 0.6 * @abs(@sin(self.time * 1.5 + @as(f32, @floatFromInt(i))));
                rl.DrawCircleV(.{ .x = x, .y = y }, 1.1, core.rgba(235, 230, 190, @intFromFloat(tw * 120.0)));
            }
        }
        if (z.fog > 0.01) {
            const a: u8 = @intFromFloat(core.clamp(z.fog, 0, 1) * 120.0);
            gfx.gradientV(0, 0, core.VIRTUAL_W, 150, core.alpha(z.ambient, a), core.alpha(z.ambient, 0), 18);
            gfx.gradientV(0, core.VIRTUAL_H - 180, core.VIRTUAL_W, 180, core.alpha(z.ambient, 0), core.alpha(z.ambient, a), 18);
        }
        self.drawWeather();
        gfx.vignette(self.art, 145);
        if (!self.player.dead and self.player.hp / self.player.max_hp < 0.28 and self.mode == .playing) {
            const pulse = 0.5 + 0.5 * @sin(self.time * 4.0);
            rl.DrawRectangle(0, 0, @intFromFloat(core.VIRTUAL_W), @intFromFloat(core.VIRTUAL_H), core.rgba(120, 10, 16, @intFromFloat(pulse * 20.0)));
        }
    }

    fn drawWeather(self: *Game) void {
        const intensity = core.clamp(self.zone.weather, 0, 1);
        if (intensity <= 0.01) return;
        const count: usize = @intFromFloat(30.0 + intensity * 130.0);
        const style = self.zone.id;
        var i: usize = 0;
        while (i < count) : (i += 1) {
            const h1 = core.hash2(@intCast(i), 11, 0x1F35);
            const h2 = core.hash2(@intCast(i), 23, 0x7C91);
            const x0 = @as(f32, @floatFromInt(h1 & 4095)) / 4095.0 * core.VIRTUAL_W;
            const speed = 40.0 + @as(f32, @floatFromInt(h2 & 255)) / 255.0 * 110.0;
            const phase = @as(f32, @floatFromInt((h2 >> 8) & 255)) / 255.0 * 900.0;
            var y = phase + self.time * speed;
            y = y - @floor(y / 780.0) * 780.0 - 30.0;
            const drift = @sin(self.time * 0.7 + @as(f32, @floatFromInt(i))) * 12.0;
            switch (style) {
                .keep => {
                    rl.DrawLineEx(.{ .x = x0 + drift, .y = y }, .{ .x = x0 + drift - 5, .y = y + 16 }, 1.3, core.rgba(174, 194, 210, 65));
                },
                .ashwood => {
                    const yy = y - @floor(y / 760.0) * 760.0;
                    const c = if ((h1 & 3) == 0) core.rgba(176, 142, 74, 130) else core.rgba(96, 126, 74, 130);
                    rl.DrawCircleV(.{ .x = x0 + drift + @sin(self.time + @as(f32, @floatFromInt(i))) * 18.0, .y = yy }, 2.0, c);
                },
                .sanctum => {
                    const yy = core.VIRTUAL_H - (@mod(phase + self.time * speed * 0.7, 760.0));
                    draw.glowAdditive(self.art, .{ .x = x0 + drift, .y = yy }, 9, core.rgba(210, 56, 52, 40));
                    rl.DrawCircleV(.{ .x = x0 + drift, .y = yy }, 1.4, core.rgba(235, 100, 80, 130));
                },
                .manor => {
                    rl.DrawCircleV(.{ .x = x0 + drift, .y = y }, 1.2, core.rgba(190, 174, 166, 70));
                },
                else => {
                    const tw = 0.4 + 0.6 * @abs(@sin(self.time * 2.0 + @as(f32, @floatFromInt(i))));
                    rl.DrawCircleV(.{ .x = x0 + drift * 0.4, .y = y }, 1.0, core.rgba(236, 220, 168, @intFromFloat(tw * 70.0)));
                },
            }
        }
    }

    fn drawTransition(self: *Game) void {
        if (!self.transition.active) return;
        const a: u8 = @intFromFloat(core.clamp(if (self.transition.out) self.transition.t else 1.0 - self.transition.t, 0, 1) * 255.0);
        rl.DrawRectangle(0, 0, @intFromFloat(core.VIRTUAL_W), @intFromFloat(core.VIRTUAL_H), core.rgba(4, 5, 9, a));
    }

    fn drawDim(self: *Game, alpha: u8) void {
        _ = self;
        rl.DrawRectangle(0, 0, @intFromFloat(core.VIRTUAL_W), @intFromFloat(core.VIRTUAL_H), core.rgba(4, 5, 9, alpha));
    }

    fn drawHUD(self: *Game) void {
        self.drawBossBar();
        self.drawBanners();
        self.drawToasts();
        self.drawPrompt();
        self.drawHudPanels();
        self.drawWhisper();
    }

    fn drawHudPanels(self: *Game) void {
        const p = &self.player;
        const gold = core.rgba(208, 178, 110, 255);
        const panel_fill = core.rgba(10, 12, 18, 215);
        const panel_border = core.rgba(186, 158, 100, 80);

        const pr = Rect{ .x = 24, .y = 20, .w = 330, .h = 124 };
        gfx.panel(pr, panel_fill, panel_border);

        rl.DrawCircleV(.{ .x = 58, .y = 66 }, 24, core.rgba(30, 28, 24, 255));
        rl.DrawCircleLines(@intFromFloat(58), @intFromFloat(66), 24, core.rgba(204, 174, 108, 210));
        gfx.drawTextCentered(gfx.getFont(.sans_big), "LV", 58, 44, 10, 1, core.rgba(198, 182, 148, 210));
        var lv_buf: [12]u8 = undefined;
        const lv_text = std.fmt.bufPrint(&lv_buf, "{d}", .{p.level}) catch "1";
        gfx.drawTextCentered(gfx.getFont(.sans_big), lv_text, 58, 58, 22, 1, core.rgba(245, 232, 198, 255));

        gfx.drawText(gfx.getFont(.sans_big), "ELIAB", 92, 28, 19, 2.0, gold);
        var sub_buf: [64]u8 = undefined;
        const sub = std.fmt.bufPrint(&sub_buf, "Son of Misq · Level {d}", .{p.level}) catch "Son of Misq";
        gfx.drawText(gfx.getFont(.sans), sub, 92, 50, 12, 0.4, core.rgba(190, 178, 152, 210));

        const hp_r = Rect{ .x = 92, .y = 70, .w = 238, .h = 13 };
        gfx.bar(hp_r, p.hp, p.max_hp, core.rgba(166, 48, 46, 255), core.rgba(42, 18, 20, 255), core.rgba(204, 168, 104, 120));
        var hp_buf: [32]u8 = undefined;
        const hp_text = std.fmt.bufPrint(&hp_buf, "{d}/{d}", .{ @as(i32, @intFromFloat(@max(0, p.hp))), @as(i32, @intFromFloat(p.max_hp)) }) catch "";
        gfx.drawTextRight(gfx.getFont(.sans), hp_text, 324, 68, 11, 0.2, core.rgba(240, 226, 202, 235));

        const faith_label_x: f32 = 92;
        gfx.drawText(gfx.getFont(.sans), "FAITH", faith_label_x, 91, 10, 1.2, core.rgba(208, 190, 150, 190));
        var f: i32 = 0;
        while (f < p.max_faith) : (f += 1) {
            const cx = 132 + @as(f32, @floatFromInt(f)) * 17.0;
            const filled = f < p.faith;
            const col = if (filled) core.rgba(238, 208, 126, 255) else core.rgba(58, 54, 46, 255);
            iso.drawQuad(.{ .x = cx, .y = 91 }, .{ .x = cx + 6, .y = 97 }, .{ .x = cx, .y = 103 }, .{ .x = cx - 6, .y = 97 }, col);
            if (filled) rl.DrawCircleV(.{ .x = cx, .y = 97 }, 1.6, core.rgba(255, 244, 200, 255));
        }
        gfx.bar(.{ .x = 92, .y = 111, .w = 238, .h = 5 }, @floatFromInt(p.xp), @floatFromInt(p.xp_next), core.rgba(96, 134, 182, 255), core.rgba(22, 28, 38, 255), core.rgba(120, 132, 150, 90));

        // Coins, draughts, and scripture.
        gfx.panel(.{ .x = 24, .y = 152, .w = 102, .h = 30 }, core.rgba(10, 12, 18, 190), core.rgba(170, 144, 88, 60));
        rl.DrawCircleV(.{ .x = 42, .y = 167 }, 7, core.rgba(166, 118, 38, 255));
        rl.DrawCircleV(.{ .x = 42, .y = 167 }, 5, core.rgba(236, 190, 76, 255));
        var coin_buf: [16]u8 = undefined;
        const coin_text = std.fmt.bufPrint(&coin_buf, "{d}", .{p.coins}) catch "0";
        gfx.drawText(gfx.getFont(.sans), coin_text, 56, 156, 16, 0.4, core.rgba(244, 228, 188, 245));

        gfx.panel(.{ .x = 134, .y = 152, .w = 118, .h = 30 }, core.rgba(10, 12, 18, 190), core.rgba(170, 144, 88, 60));
        rl.DrawRectangleRec(.{ .x = 146, .y = 157, .width = 7, .height = 5 }, core.rgba(202, 196, 176, 235));
        rl.DrawCircleV(.{ .x = 149.5, .y = 168 }, 6, core.rgba(144, 38, 42, 245));
        rl.DrawCircleV(.{ .x = 148, .y = 167 }, 2, core.rgba(230, 120, 108, 230));
        var pot_buf: [20]u8 = undefined;
        const pot_text = std.fmt.bufPrint(&pot_buf, "x{d}", .{p.potions}) catch "x0";
        gfx.drawText(gfx.getFont(.sans), pot_text, 162, 156, 16, 0.4, core.rgba(236, 218, 198, 245));

        gfx.panel(.{ .x = 260, .y = 152, .w = 94, .h = 30 }, core.rgba(10, 12, 18, 190), core.rgba(170, 144, 88, 60));
        var verse_buf: [24]u8 = undefined;
        const verse_text = std.fmt.bufPrint(&verse_buf, "{d}/{d}", .{ self.progress.verseCount(), core.VERSE_COUNT }) catch "";
        gfx.drawText(gfx.getFont(.sans), "VRS", 272, 156, 12, 0.8, core.rgba(196, 178, 140, 200));
        gfx.drawTextRight(gfx.getFont(.sans), verse_text, 344, 156, 15, 0.3, core.rgba(238, 220, 178, 240));

        // Objective panel.
        const orr = Rect{ .x = 886, .y = 20, .w = 370, .h = 112 };
        gfx.panel(orr, panel_fill, panel_border);
        gfx.drawText(gfx.getFont(.sans), self.zone.chapter, 906, 30, 12, 1.4, core.rgba(202, 174, 112, 235));
        gfx.drawText(gfx.getFont(.serif_big), self.zone.name, 906, 44, 20, 0.3, core.rgba(242, 230, 204, 250));
        rl.DrawLineEx(.{ .x = 906, .y = 72 }, .{ .x = 1236, .y = 72 }, 1.0, core.rgba(188, 160, 100, 80));
        gfx.drawText(gfx.getFont(.sans), "OBJECTIVE", 906, 80, 10, 1.8, core.rgba(208, 184, 128, 210));
        var obj_buf: [180]u8 = undefined;
        const objective = if (self.progress.stage == .prologue_work and self.progress.chores < 3)
            (std.fmt.bufPrint(&obj_buf, "{s} ({d}/3)", .{ objectiveFor(&self.progress), self.progress.chores }) catch objectiveFor(&self.progress))
        else
            objectiveFor(&self.progress);
        gfx.drawWrapped(gfx.getFont(.serif_small), objective, 906, 96, 15, 0.2, 326, 18, core.rgba(222, 210, 184, 235), 2, false, 0);

        // Bottom hints.
        const hint = "WASD Move    LMB Strike    SPACE Dodge    Q Pray    E Draught    F Interact";
        gfx.drawTextShadow(gfx.getFont(.sans), hint, 24, 690, 13, 0.2, core.rgba(208, 196, 170, 170), core.rgba(0, 0, 0, 190), 1.2);
        gfx.drawTextRight(gfx.getFont(.sans), "TAB Journal    ESC Pause", 1256, 690, 13, 0.2, core.rgba(208, 196, 170, 170));
    }

    fn bossEnemy(self: *Game) ?*core.Enemy {
        if (self.boss_idx) |idx| {
            if (idx < self.zone.enemy_count) {
                const e = &self.zone.enemies[idx];
                if (e.active and e.boss and e.state != .dead) return e;
            }
        }
        var i: usize = 0;
        const count: usize = self.zone.enemy_count;
        while (i < count) : (i += 1) {
            const e = &self.zone.enemies[i];
            if (e.active and e.boss and e.state != .dead) return e;
        }
        return null;
    }

    fn drawBossBar(self: *Game) void {
        const e = self.bossEnemy() orelse return;
        const r = Rect{ .x = 392, .y = 18, .w = 496, .h = 58 };
        gfx.panel(r, core.rgba(14, 10, 12, 226), core.rgba(176, 74, 68, 160));
        gfx.drawTextCentered(gfx.getFont(.serif_big), core.enemyName(e.kind), 640, 24, 20, 0.5, core.rgba(244, 222, 202, 250));
        const frac = core.clamp(e.hp / e.max_hp, 0, 1);
        gfx.bar(.{ .x = 414, .y = 52, .w = 452, .h = 12 }, e.hp, e.max_hp, core.rgba(178, 42, 42, 255), core.rgba(36, 12, 14, 255), core.rgba(210, 158, 108, 140));
        if (e.kind == .morvane and e.phase > 1) {
            var ph_buf: [16]u8 = undefined;
            const ph = std.fmt.bufPrint(&ph_buf, "PHASE {d}", .{e.phase}) catch "";
            gfx.drawText(gfx.getFont(.sans), ph, 414, 32, 10, 1.0, core.rgba(232, 160, 130, 210));
        }
        _ = frac;
    }

    fn drawBanners(self: *Game) void {
        if (self.zone_banner_t > 0) {
            const t = self.zone_banner_t;
            var a: f32 = 1.0;
            if (t > 3.3) a = core.clamp(4.2 - t, 0, 1);
            if (t < 0.9) a = core.clamp(t / 0.9, 0, 1);
            const alpha: u8 = @intFromFloat(a * 255.0);
            gfx.drawTextCenteredShadow(gfx.getFont(.sans), self.zone.chapter, 640, 130, 14, 3.0, core.alpha(core.rgba(212, 184, 122, 255), alpha), core.rgba(0, 0, 0, alpha), 2);
            gfx.drawTextCenteredShadow(gfx.getFont(.serif_big), self.zone.name, 640, 152, 42, 1.0, core.alpha(core.rgba(245, 232, 202, 255), alpha), core.rgba(0, 0, 0, alpha), 2.5);
            rl.DrawLineEx(.{ .x = 420, .y = 204 }, .{ .x = 860, .y = 204 }, 1.0, core.alpha(core.rgba(206, 176, 112, 255), alpha));
        }
        if (self.boss_banner_t > 0) {
            const t = self.boss_banner_t;
            var a: f32 = 1.0;
            if (t > 2.3) a = core.clamp(2.8 - t, 0, 1);
            if (t < 0.6) a = core.clamp(t / 0.6, 0, 1);
            const alpha: u8 = @intFromFloat(a * 255.0);
            gfx.drawTextCenteredShadow(gfx.getFont(.sans), "A FOE RISES", 640, 230, 13, 4.0, core.alpha(core.rgba(214, 100, 90, 255), alpha), core.rgba(0, 0, 0, alpha), 2);
            gfx.drawTextCenteredShadow(gfx.getFont(.serif_big), self.boss_banner_name, 640, 252, 38, 0.8, core.alpha(core.rgba(248, 222, 198, 255), alpha), core.rgba(0, 0, 0, alpha), 2.5);
            rl.DrawLineEx(.{ .x = 470, .y = 300 }, .{ .x = 810, .y = 300 }, 1.0, core.alpha(core.rgba(196, 82, 74, 255), alpha));
        }
    }

    fn drawToasts(self: *Game) void {
        if (self.toast_t <= 0 or self.toast_len == 0) return;
        if (self.mode != .playing and self.mode != .dialogue and self.mode != .pause) return;
        const t = self.toast_t;
        var a: f32 = 1.0;
        if (t > 3.2) a = core.clamp((3.6 - t) / 0.4, 0, 1);
        if (t < 0.45) a = core.clamp(t / 0.45, 0, 1);
        const text = self.toast_buf[0..self.toast_len];
        const tw = gfx.measure(gfx.getFont(.serif_small), text, 17, 0.3).x;
        const w = @min(tw + 48, 760);
        const r = Rect{ .x = 640 - w * 0.5, .y = 86, .w = w, .h = 34 };
        gfx.panel(r, core.rgba(12, 14, 20, @intFromFloat(220.0 * a)), core.rgba(196, 168, 106, @intFromFloat(130.0 * a)));
        gfx.drawTextCentered(gfx.getFont(.serif_small), text, 640, 94, 17, 0.3, core.rgba(238, 226, 198, @intFromFloat(240.0 * a)));
    }

    fn drawPrompt(self: *Game) void {
        if (self.mode != .playing) return;
        const idx = self.prompt_idx orelse return;
        if (idx >= self.zone.interact_count) return;
        const it = &self.zone.interactables[idx];
        const label = if (it.label.len > 0) it.label else interactLabel(it.kind);
        if (label.len == 0) return;
        const tw = gfx.measure(gfx.getFont(.serif_small), label, 18, 0.3).x;
        const w = @min(tw + 86, 560);
        const r = Rect{ .x = 640 - w * 0.5, .y = 608, .w = w, .h = 40 };
        gfx.panel(r, core.rgba(12, 14, 20, 225), core.rgba(210, 180, 112, 150));
        gfx.keyCap("F", r.x + 12, r.y + 9, self.art);
        gfx.drawText(gfx.getFont(.serif_small), label, r.x + 52, r.y + 10, 18, 0.3, core.rgba(242, 230, 204, 245));
    }

    fn drawWhisper(self: *Game) void {
        if (self.whisper_t <= 0 or self.whisper_len == 0) return;
        if (self.mode != .playing and self.mode != .pause) return;
        const t = self.whisper_t;
        var a: f32 = 1.0;
        if (t > 6.3) a = core.clamp((7.0 - t) / 0.7, 0, 1);
        if (t < 0.8) a = core.clamp(t / 0.8, 0, 1);
        const text = self.whisper_buf[0..self.whisper_len];
        const font = gfx.getFont(.serif_small);
        const h = gfx.wrappedHeight(font, text, 19, 0.3, 720, 26) + 34;
        const r = Rect{ .x = 250, .y = 560 - h, .w = 780, .h = h };
        gfx.panelOrnate(r, core.rgba(16, 16, 18, @intFromFloat(196.0 * a)), core.rgba(204, 176, 112, @intFromFloat(150.0 * a)));
        gfx.drawTextCentered(gfx.getFont(.sans), "A STILL SMALL VOICE", 640, r.y + 8, 10, 3.0, core.rgba(212, 184, 122, @intFromFloat(210.0 * a)));
        gfx.drawWrapped(font, text, 290, r.y + 24, 19, 0.3, 700, 26, core.rgba(238, 226, 198, @intFromFloat(235.0 * a)), 0, true, 640);
    }

    fn drawDialogue(self: *Game) void {
        if (self.line_idx >= self.lines.len) return;
        const line = self.lines[self.line_idx];
        if (self.dialogue_backdrop == .world) self.drawDim(112);
        rl.DrawRectangle(0, 0, @intFromFloat(core.VIRTUAL_W), 40, core.rgba(4, 5, 9, 160));
        rl.DrawRectangle(0, 676, @intFromFloat(core.VIRTUAL_W), 44, core.rgba(4, 5, 9, 160));

        const speaker_name = if (line.kind == .narration) "" else story.speakerName(line.speaker);
        const show_portrait = line.kind == .say and speaker_name.len > 0 and line.speaker != .voice and line.speaker != .narrator;
        const box = Rect{ .x = 140, .y = 486, .w = 1000, .h = 210 };
        gfx.panelOrnate(box, core.rgba(13, 15, 21, 244), core.rgba(202, 174, 112, 190));

        var text_x: f32 = 188;
        var text_w: f32 = 904;
        if (show_portrait) {
            const pr = Rect{ .x = 158, .y = 502, .w = 150, .h = 178 };
            chars.drawPortrait(story.speakerChar(line.speaker), pr, self.time, 255);
            rl.DrawRectangleLinesEx(.{ .x = pr.x, .y = pr.y, .width = pr.w, .height = pr.h }, 1.5, core.rgba(196, 168, 106, 180));
            text_x = 336;
            text_w = 756;
        }

        const speaker_color = story.speakerColor(line.speaker);
        if (speaker_name.len > 0) {
            gfx.drawText(gfx.getFont(.sans_big), speaker_name, text_x, 504, 19, 1.0, speaker_color);
            rl.DrawLineEx(.{ .x = text_x, .y = 534 }, .{ .x = text_x + text_w, .y = 534 }, 1.0, core.alpha(speaker_color, 90));
        } else {
            rl.DrawLineEx(.{ .x = text_x, .y = 534 }, .{ .x = text_x + text_w, .y = 534 }, 1.0, core.rgba(196, 168, 106, 80));
        }

        const reveal: usize = @min(line.text.len, @as(usize, @intFromFloat(self.line_reveal)));
        const shown = line.text[0..reveal];
        const text_color = switch (line.kind) {
            .narration => core.rgba(216, 206, 184, 250),
            .thought => core.rgba(226, 194, 132, 250),
            .say => core.rgba(240, 234, 220, 252),
            .verse => core.rgba(240, 226, 190, 252),
        };
        const centered = line.kind == .narration or line.kind == .thought;
        gfx.drawWrapped(
            gfx.getFont(.serif_body),
            shown,
            if (centered) 190 else text_x,
            550,
            23,
            0.3,
            if (centered) 900 else text_w,
            32,
            text_color,
            0,
            centered,
            640,
        );

        var count_buf: [32]u8 = undefined;
        const count = std.fmt.bufPrint(&count_buf, "{d} / {d}", .{ self.line_idx + 1, self.lines.len }) catch "";
        gfx.drawText(gfx.getFont(.sans), count, 166, 660, 11, 0.6, core.rgba(184, 170, 142, 170));

        if (self.line_done) {
            const pulse = 0.55 + 0.45 * @sin(self.time * 3.4);
            gfx.keyCap("SPACE", 1004, 656, self.art);
            rl.DrawTriangle(
                .{ .x = 1070, .y = 663 },
                .{ .x = 1080, .y = 667 },
                .{ .x = 1070, .y = 671 },
                core.rgba(232, 208, 150, @intFromFloat(150.0 + pulse * 100.0)),
            );
        }
    }

    fn drawVerse(self: *Game) void {
        const v = story.verseData(self.verse_id);
        rl.DrawRectangle(0, 0, @intFromFloat(core.VIRTUAL_W), @intFromFloat(core.VIRTUAL_H), core.rgba(3, 4, 7, 205));
        draw.glowAdditive(self.art, .{ .x = 640, .y = 330 }, 520, core.rgba(222, 182, 96, 26));

        var i: usize = 0;
        while (i < 28) : (i += 1) {
            const h = core.hash2(@intCast(i), 7, 0x51A7);
            const x = @as(f32, @floatFromInt(h & 1023)) / 1023.0 * core.VIRTUAL_W;
            var y = @as(f32, @floatFromInt((h >> 10) & 511)) / 511.0 * core.VIRTUAL_H;
            y = y - self.time * (3.0 + @as(f32, @floatFromInt(h & 15))) * 0.4;
            y = y - @floor(y / 720.0) * 720.0;
            const tw = 0.3 + 0.7 * @abs(@sin(self.time * 1.2 + @as(f32, @floatFromInt(i))));
            rl.DrawCircleV(.{ .x = x, .y = y }, 1.2, core.rgba(246, 218, 142, @intFromFloat(tw * 90.0)));
        }

        const panel = Rect{ .x = 170, .y = 86, .w = 940, .h = 548 };
        gfx.panelOrnate(panel, core.rgba(21, 19, 16, 247), core.rgba(216, 186, 116, 220));
        rl.DrawLineEx(.{ .x = 212, .y = 126 }, .{ .x = 1068, .y = 126 }, 1.0, core.rgba(198, 166, 100, 80));
        rl.DrawLineEx(.{ .x = 212, .y = 594 }, .{ .x = 1068, .y = 594 }, 1.0, core.rgba(198, 166, 100, 80));

        // Small cross.
        rl.DrawCircleLines(640, 116, 17, core.rgba(214, 180, 108, 190));
        rl.DrawLineEx(.{ .x = 640, .y = 104 }, .{ .x = 640, .y = 130 }, 2.0, core.rgba(238, 210, 146, 230));
        rl.DrawLineEx(.{ .x = 631, .y = 112 }, .{ .x = 649, .y = 112 }, 2.0, core.rgba(238, 210, 146, 230));

        gfx.drawTextCentered(gfx.getFont(.sans), "HOLY SCRIPTURE", 640, 148, 12, 4.0, core.rgba(206, 178, 116, 230));
        gfx.drawTextCenteredShadow(gfx.getFont(.serif_big), v.reference, 640, 172, 34, 0.6, core.rgba(246, 230, 194, 255), core.rgba(0, 0, 0, 200), 2.0);
        gfx.drawTextCentered(gfx.getFont(.serif_small), v.label, 640, 218, 17, 0.4, core.rgba(206, 188, 152, 220));
        rl.DrawLineEx(.{ .x = 340, .y = 252 }, .{ .x = 940, .y = 252 }, 1.0, core.rgba(198, 166, 100, 90));

        var size: f32 = 26;
        var line_h: f32 = 38;
        if (v.text.len > 380) {
            size = 22;
            line_h = 31;
        } else if (v.text.len > 280) {
            size = 24;
            line_h = 34;
        }
        gfx.drawWrapped(gfx.getFont(.serif_body), v.text, 250, 274, size, 0.35, 780, line_h, core.rgba(242, 232, 212, 250), 0, true, 640);

        const pulse = 0.55 + 0.45 * @sin(self.time * 3.0);
        gfx.drawTextCentered(gfx.getFont(.sans), "PRESS SPACE TO CONTINUE", 640, 610, 12, 2.2, core.rgba(214, 190, 138, @intFromFloat(130.0 + pulse * 90.0)));
        gfx.drawTextRight(gfx.getFont(.sans), "KJV", 1052, 610, 12, 1.0, core.rgba(190, 168, 128, 180));
    }

    fn drawBlackBackdrop(self: *Game) void {
        gfx.gradientV(0, 0, core.VIRTUAL_W, core.VIRTUAL_H, core.rgba(7, 9, 16, 255), core.rgba(2, 3, 6, 255), 32);
        draw.glowAdditive(self.art, .{ .x = 640, .y = 300 }, 360, core.rgba(120, 142, 178, 22));
        rl.DrawLineEx(.{ .x = 640, .y = 80 }, .{ .x = 640, .y = 560 }, 1.0, core.rgba(190, 178, 148, 24));
    }

    fn drawCourtBackdrop(self: *Game) void {
        gfx.gradientV(0, 0, core.VIRTUAL_W, core.VIRTUAL_H, core.rgba(29, 22, 24, 255), core.rgba(7, 6, 9, 255), 32);
        // Floor.
        rl.DrawRectangleRec(.{ .x = 0, .y = 430, .width = core.VIRTUAL_W, .height = 290 }, core.rgba(34, 28, 30, 255));
        var i: i32 = 0;
        while (i < 9) : (i += 1) {
            const x = 640.0 + @as(f32, @floatFromInt(i - 4)) * 90.0;
            rl.DrawLineEx(.{ .x = x, .y = 720 }, .{ .x = 640, .y = 430 }, 1.0, core.rgba(168, 138, 94, 30));
        }
        // Columns and banners.
        const cols = [_]f32{ 96, 236, 1044, 1184 };
        for (cols) |x| {
            rl.DrawRectangleRec(.{ .x = x - 26, .y = 70, .width = 52, .height = 380 }, core.rgba(42, 36, 38, 255));
            rl.DrawRectangleRec(.{ .x = x - 34, .y = 62, .width = 68, .height = 20 }, core.rgba(64, 54, 48, 255));
            rl.DrawRectangleRec(.{ .x = x - 34, .y = 440, .width = 68, .height = 18 }, core.rgba(50, 42, 40, 255));
            rl.DrawLineEx(.{ .x = x - 18, .y = 90 }, .{ .x = x - 18, .y = 430 }, 1.0, core.rgba(120, 98, 74, 50));
        }
        rl.DrawRectangleRec(.{ .x = 400, .y = 64, .width = 80, .height = 250 }, core.rgba(78, 22, 26, 235));
        rl.DrawRectangleRec(.{ .x = 800, .y = 64, .width = 80, .height = 250 }, core.rgba(78, 22, 26, 235));
        rl.DrawTriangle(.{ .x = 400, .y = 314 }, .{ .x = 480, .y = 314 }, .{ .x = 440, .y = 360 }, core.rgba(78, 22, 26, 235));
        rl.DrawTriangle(.{ .x = 800, .y = 314 }, .{ .x = 880, .y = 314 }, .{ .x = 840, .y = 360 }, core.rgba(78, 22, 26, 235));
        rl.DrawCircleV(.{ .x = 440, .y = 160 }, 18, core.rgba(196, 158, 88, 130));
        rl.DrawCircleV(.{ .x = 840, .y = 160 }, 18, core.rgba(196, 158, 88, 130));
        // Throne silhouette.
        rl.DrawRectangleRec(.{ .x = 566, .y = 250, .width = 148, .height = 200 }, core.rgba(20, 16, 18, 255));
        rl.DrawTriangle(.{ .x = 566, .y = 250 }, .{ .x = 640, .y = 184 }, .{ .x = 714, .y = 250 }, core.rgba(20, 16, 18, 255));
        rl.DrawRectangleRec(.{ .x = 584, .y = 284, .width = 112, .height = 30 }, core.rgba(86, 54, 44, 200));
        rl.DrawRectangleRec(.{ .x = 584, .y = 330, .width = 112, .height = 120 }, core.rgba(56, 34, 30, 220));
        draw.glowAdditive(self.art, .{ .x = 640, .y = 300 }, 260, core.rgba(180, 112, 60, 18));
        gfx.vignette(self.art, 170);
    }

    fn drawDawnBackdrop(self: *Game) void {
        gfx.gradientV(0, 0, core.VIRTUAL_W, 460, core.rgba(32, 48, 88, 255), core.rgba(232, 176, 126, 255), 40);
        draw.glowAdditive(self.art, .{ .x = 640, .y = 410 }, 300, core.rgba(255, 218, 150, 60));
        rl.DrawCircleV(.{ .x = 640, .y = 408 }, 54, core.rgba(255, 236, 190, 235));
        rl.DrawCircleV(.{ .x = 640, .y = 408 }, 42, core.rgba(255, 248, 222, 255));
        // Hills.
        var x: f32 = -40;
        while (x < 1320) : (x += 90) {
            const h = 70.0 + @sin(x * 0.013) * 36.0;
            rl.DrawTriangle(.{ .x = x, .y = 470 }, .{ .x = x + 90, .y = 470 }, .{ .x = x + 45, .y = 470 - h }, core.rgba(40, 46, 58, 255));
        }
        rl.DrawRectangleRec(.{ .x = 0, .y = 468, .width = core.VIRTUAL_W, .height = 252 }, core.rgba(31, 34, 40, 255));
        gfx.gradientV(0, 468, core.VIRTUAL_W, 252, core.rgba(52, 46, 42, 255), core.rgba(15, 15, 18, 255), 24);
        // Birds.
        var i: usize = 0;
        while (i < 5) : (i += 1) {
            const bx = 760.0 + @as(f32, @floatFromInt(i)) * 54.0 + @sin(self.time * 0.3 + @as(f32, @floatFromInt(i))) * 10.0;
            const by = 210.0 + @as(f32, @floatFromInt(i % 3)) * 26.0;
            rl.DrawLineEx(.{ .x = bx - 7, .y = by }, .{ .x = bx, .y = by - 4 }, 1.2, core.rgba(36, 40, 50, 190));
            rl.DrawLineEx(.{ .x = bx, .y = by - 4 }, .{ .x = bx + 7, .y = by }, 1.2, core.rgba(36, 40, 50, 190));
        }
        gfx.vignette(self.art, 120);
    }

    fn drawTitleArt(self: *Game, show_chars: bool) void {
        gfx.gradientV(0, 0, core.VIRTUAL_W, core.VIRTUAL_H, core.rgba(8, 11, 23, 255), core.rgba(30, 24, 28, 255), 48);
        var i: usize = 0;
        while (i < 110) : (i += 1) {
            const h = core.hash2(@intCast(i), 19, 0x7A31);
            const x = @as(f32, @floatFromInt(h & 2047)) / 2047.0 * core.VIRTUAL_W;
            const y = @as(f32, @floatFromInt((h >> 11) & 511)) / 511.0 * 360.0;
            const tw = 0.25 + 0.75 * @abs(@sin(self.time * 1.1 + @as(f32, @floatFromInt(i)) * 0.7));
            rl.DrawCircleV(.{ .x = x, .y = y }, 0.8 + @as(f32, @floatFromInt(h & 3)) * 0.25, core.rgba(238, 232, 208, @intFromFloat(tw * 160.0)));
        }
        draw.glowAdditive(self.art, .{ .x = 980, .y = 150 }, 190, core.rgba(196, 214, 238, 34));
        rl.DrawCircleV(.{ .x = 980, .y = 150 }, 48, core.rgba(236, 238, 226, 245));
        rl.DrawCircleV(.{ .x = 966, .y = 142 }, 42, core.rgba(248, 248, 238, 255));
        rl.DrawCircleV(.{ .x = 956, .y = 154 }, 7, core.rgba(206, 208, 198, 100));
        rl.DrawCircleV(.{ .x = 990, .y = 166 }, 5, core.rgba(206, 208, 198, 80));

        // Distant mountains.
        var x: f32 = -100;
        while (x < 1380) : (x += 120) {
            const hh = 90.0 + @sin(x * 0.011 + 1.7) * 50.0;
            rl.DrawTriangle(.{ .x = x, .y = 456 }, .{ .x = x + 120, .y = 456 }, .{ .x = x + 58, .y = 456 - hh }, core.rgba(20, 24, 36, 255));
        }
        x = -100;
        while (x < 1380) : (x += 86) {
            const hh = 48.0 + @sin(x * 0.02 + 3.0) * 26.0;
            rl.DrawTriangle(.{ .x = x, .y = 468 }, .{ .x = x + 86, .y = 468 }, .{ .x = x + 40, .y = 468 - hh }, core.rgba(16, 18, 27, 255));
        }

        // Manor silhouette.
        const mx: f32 = 770;
        const my: f32 = 292;
        rl.DrawRectangleRec(.{ .x = mx, .y = my, .width = 430, .height = 180 }, core.rgba(12, 13, 19, 255));
        rl.DrawRectangleRec(.{ .x = mx + 40, .y = my - 58, .width = 52, .height = 238 }, core.rgba(12, 13, 19, 255));
        rl.DrawRectangleRec(.{ .x = mx + 336, .y = my - 74, .width = 58, .height = 254 }, core.rgba(12, 13, 19, 255));
        rl.DrawTriangle(.{ .x = mx + 26, .y = my - 58 }, .{ .x = mx + 66, .y = my - 104 }, .{ .x = mx + 106, .y = my - 58 }, core.rgba(10, 11, 16, 255));
        rl.DrawTriangle(.{ .x = mx + 318, .y = my - 74 }, .{ .x = mx + 365, .y = my - 132 }, .{ .x = mx + 412, .y = my - 74 }, core.rgba(10, 11, 16, 255));
        rl.DrawTriangle(.{ .x = mx + 150, .y = my }, .{ .x = mx + 280, .y = my }, .{ .x = mx + 215, .y = my - 54 }, core.rgba(10, 11, 16, 255));
        // Lit windows.
        var w: usize = 0;
        while (w < 14) : (w += 1) {
            const wx = mx + 30 + @as(f32, @floatFromInt(w % 7)) * 54.0;
            const wy = my + 34 + @as(f32, @floatFromInt(w / 7)) * 52.0;
            const lit = (core.hash2(@intCast(w), 5, 0x3A1) & 3) != 0;
            if (!lit) continue;
            rl.DrawRectangleRec(.{ .x = wx, .y = wy, .width = 12, .height = 18 }, core.rgba(226, 172, 86, 200));
            draw.glowAdditive(self.art, .{ .x = wx + 6, .y = wy + 9 }, 26, core.rgba(230, 168, 74, 30));
        }

        // Ground and path.
        gfx.gradientV(0, 452, core.VIRTUAL_W, 268, core.rgba(27, 26, 28, 255), core.rgba(8, 9, 12, 255), 32);
        rl.DrawTriangle(.{ .x = 640, .y = 472 }, .{ .x = 590, .y = 720 }, .{ .x = 760, .y = 720 }, core.rgba(55, 48, 42, 160));
        rl.DrawTriangle(.{ .x = 640, .y = 472 }, .{ .x = 760, .y = 720 }, .{ .x = 860, .y = 720 }, core.rgba(48, 42, 38, 140));

        // Rising embers.
        i = 0;
        while (i < 38) : (i += 1) {
            const h = core.hash2(@intCast(i), 31, 0x6D2B);
            const bx = 180.0 + @as(f32, @floatFromInt(h & 1023)) / 1023.0 * 900.0;
            var by = 660.0 - @mod(self.time * (10.0 + @as(f32, @floatFromInt(h & 15))) + @as(f32, @floatFromInt((h >> 10) & 255)) * 2.2, 620.0);
            by = by - 20.0;
            const tw = 0.3 + 0.7 * @abs(@sin(self.time * 1.7 + @as(f32, @floatFromInt(i))));
            rl.DrawCircleV(.{ .x = bx + @sin(self.time * 0.8 + @as(f32, @floatFromInt(i))) * 14.0, .y = by }, 1.0, core.rgba(236, 178, 92, @intFromFloat(tw * 100.0)));
        }

        if (show_chars) {
            const bob = @sin(self.time * 1.6) * 2.0;
            draw.glowAdditive(self.art, .{ .x = 360, .y = 560 }, 150, core.rgba(210, 166, 88, 22));
            chars.drawCharacter(.eliab, .{ .x = 352, .y = 620 + bob }, 5.2, .{ .x = 1, .y = 0.15 }, self.time * 1.1, false, 0, 0, false, 0, 255);
            chars.drawCharacter(.amara, .{ .x = 535, .y = 646 - bob }, 4.4, .{ .x = 1, .y = 0.1 }, self.time * 0.9 + 2.0, false, 0, 0, false, 0, 255);
        }
        gfx.vignette(self.art, 175);
    }

    fn drawTitle(self: *Game) void {
        self.drawTitleArt(true);
        const gold = core.rgba(222, 190, 118, 255);
        const cream = core.rgba(244, 236, 216, 255);
        gfx.drawTextShadow(gfx.getFont(.serif_title), "FALLEN", 82, 76, 94, 2.0, gold, core.rgba(0, 0, 0, 220), 5);
        gfx.drawTextShadow(gfx.getFont(.serif_title), "MISQ", 82, 166, 94, 5.0, cream, core.rgba(0, 0, 0, 220), 5);
        rl.DrawLineEx(.{ .x = 90, .y = 272 }, .{ .x = 456, .y = 272 }, 1.5, core.rgba(206, 176, 112, 190));
        gfx.drawText(gfx.getFont(.sans_big), "THE SONG OF ELIAB", 92, 286, 18, 5.0, core.rgba(222, 206, 174, 235));
        gfx.drawText(gfx.getFont(.serif_small), "A 2.5D action RPG of faith, chains, and dawn.", 92, 318, 17, 0.3, core.rgba(198, 188, 168, 210));

        const menu_panel = Rect{ .x = 760, .y = 320, .w = 450, .h = 282 };
        gfx.panel(menu_panel, core.rgba(10, 12, 18, 196), core.rgba(196, 166, 104, 100));
        const count = self.titleItemCount();
        var i: usize = 0;
        while (i < count) : (i += 1) {
            const r = titleItemRect(i);
            self.drawMenuRow(self.titleItemLabel(i), r, i == self.title_sel, true);
        }
        gfx.drawTextCentered(gfx.getFont(.sans), "UP / DOWN  ·  ENTER TO CHOOSE", 985, 574, 10, 1.4, core.rgba(198, 182, 150, 150));

        // Save summary.
        if (self.save_valid) {
            var f: SaveFile = undefined;
            if (self.readSave(&f)) {
                var time_buf: [16]u8 = undefined;
                const time_text = formatClock(&time_buf, f.data.progress.play_time);
                var save_buf: [96]u8 = undefined;
                const save_text = std.fmt.bufPrint(&save_buf, "{s}  ·  {s}", .{ stageName(f.data.progress.stage), time_text }) catch "";
                gfx.drawText(gfx.getFont(.sans), "CONTINUE YOUR JOURNEY", 790, 610, 10, 1.8, core.rgba(204, 178, 116, 190));
                gfx.drawText(gfx.getFont(.serif_small), save_text, 790, 626, 14, 0.2, core.rgba(220, 210, 186, 220));
            }
        } else {
            gfx.drawText(gfx.getFont(.serif_small), "No journey has been recorded yet.", 790, 620, 14, 0.2, core.rgba(188, 178, 158, 180));
        }

        gfx.drawText(gfx.getFont(.sans), "KJV Scripture  ·  Procedural music  ·  Three acts", 24, 694, 11, 0.8, core.rgba(182, 170, 146, 150));
        gfx.drawTextRight(gfx.getFont(.sans), "v1.0", 1256, 694, 11, 0.6, core.rgba(182, 170, 146, 130));
    }

    fn drawMenuRow(self: *Game, label: []const u8, r: Rect, selected: bool, enabled: bool) void {
        _ = self;
        const fill = if (selected) core.rgba(208, 174, 104, 238) else core.rgba(12, 14, 20, 206);
        const border = if (selected) core.rgba(246, 220, 158, 255) else core.rgba(178, 152, 96, 80);
        gfx.panel(r, fill, border);
        if (selected) {
            rl.DrawTriangle(.{ .x = r.x - 17, .y = r.y + 12 }, .{ .x = r.x - 17, .y = r.y + 34 }, .{ .x = r.x - 5, .y = r.y + 23 }, core.rgba(238, 208, 142, 230));
        }
        const color = if (selected) core.rgba(26, 22, 15, 255) else if (enabled) core.rgba(232, 222, 200, 235) else core.rgba(120, 112, 100, 180);
        gfx.drawText(gfx.getFont(.serif_big), label, r.x + 24, r.y + 9, 21, 0.5, color);
        if (selected) {
            gfx.drawTextRight(gfx.getFont(.sans), "ENTER", r.x + r.w - 18, r.y + 16, 10, 1.2, core.rgba(60, 48, 26, 180));
        }
    }

    fn drawControls(self: *Game) void {
        const panel = Rect{ .x = 200, .y = 58, .w = 880, .h = 604 };
        gfx.panelOrnate(panel, core.rgba(13, 15, 21, 244), core.rgba(206, 176, 110, 190));
        gfx.drawTextCenteredShadow(gfx.getFont(.serif_big), "PILGRIM'S CONTROLS", 640, 82, 34, 1.0, core.rgba(242, 228, 198, 255), core.rgba(0, 0, 0, 190), 2);
        gfx.drawTextCentered(gfx.getFont(.serif_small), "The road is walked with hands and heart.", 640, 126, 17, 0.3, core.rgba(202, 188, 158, 220));
        rl.DrawLineEx(.{ .x = 300, .y = 156 }, .{ .x = 980, .y = 156 }, 1.0, core.rgba(196, 166, 100, 90));

        const left = [_][2][]const u8{
            .{ "W A S D", "Walk the isometric road" },
            .{ "MOUSE", "Aim the sword" },
            .{ "LMB", "Strike · three-hit combo" },
            .{ "SPACE", "Dodge roll · brief ward" },
        };
        const right = [_][2][]const u8{
            .{ "Q", "Pray · mend body, gain resolve" },
            .{ "E", "Drink a healing draught" },
            .{ "F", "Speak, search, rest, enter" },
            .{ "TAB", "Open the pilgrim's journal" },
            .{ "ESC", "Pause the journey" },
        };
        var i: usize = 0;
        while (i < left.len) : (i += 1) {
            const y = 180.0 + @as(f32, @floatFromInt(i)) * 54.0;
            gfx.keyCap(left[i][0], 266, y, self.art);
            gfx.drawText(gfx.getFont(.serif_small), left[i][1], 360, y + 1, 18, 0.2, core.rgba(230, 220, 200, 235));
        }
        i = 0;
        while (i < right.len) : (i += 1) {
            const y = 180.0 + @as(f32, @floatFromInt(i)) * 54.0;
            gfx.keyCap(right[i][0], 680, y, self.art);
            gfx.drawText(gfx.getFont(.serif_small), right[i][1], 774, y + 1, 18, 0.2, core.rgba(230, 220, 200, 235));
        }

        const note = Rect{ .x = 250, .y = 462, .w = 780, .h = 126 };
        gfx.panel(note, core.rgba(20, 20, 22, 210), core.rgba(188, 158, 96, 80));
        gfx.drawText(gfx.getFont(.sans), "THE PRAYER", 270, 476, 11, 2.4, core.rgba(210, 182, 118, 220));
        gfx.drawWrapped(
            gfx.getFont(.serif_small),
            "Faith is restored at campfires. Prayer mends the body and steels the resolve. Scripture is found at shrines and in the quiet places of the world. The LORD is my light and my salvation; whom shall I fear?",
            270,
            496,
            17,
            0.2,
            740,
            23,
            core.rgba(226, 216, 194, 230),
            0,
            false,
            0,
        );
        gfx.drawTextCentered(gfx.getFont(.sans), "PRESS ESC OR ENTER TO RETURN", 640, 616, 11, 2.0, core.rgba(208, 184, 132, 190));
    }

    fn drawPause(self: *Game) void {
        self.drawDim(170);
        const panel = Rect{ .x = 424, .y = 78, .w = 432, .h = 564 };
        gfx.panelOrnate(panel, core.rgba(13, 15, 21, 246), core.rgba(206, 176, 110, 190));
        gfx.drawTextCenteredShadow(gfx.getFont(.serif_big), "PAUSED", 640, 100, 36, 2.0, core.rgba(242, 228, 198, 255), core.rgba(0, 0, 0, 200), 2);
        gfx.drawTextCentered(gfx.getFont(.sans), self.zone.chapter, 640, 146, 11, 1.8, core.rgba(202, 174, 112, 210));

        var stat_buf: [96]u8 = undefined;
        const stat = std.fmt.bufPrint(&stat_buf, "Level {d}   ·   {d} coin   ·   {d} verses", .{ self.player.level, self.player.coins, self.progress.verseCount() }) catch "";
        gfx.drawTextCentered(gfx.getFont(.serif_small), stat, 640, 174, 15, 0.2, core.rgba(218, 206, 180, 225));
        rl.DrawLineEx(.{ .x = 466, .y = 200 }, .{ .x = 814, .y = 200 }, 1.0, core.rgba(194, 164, 100, 80));

        const labels = [_][]const u8{ "Resume", "Journal", "Controls", "Save Journey", "Return to Title" };
        var i: usize = 0;
        while (i < labels.len) : (i += 1) {
            const r = Rect{ .x = 466, .y = 222 + @as(f32, @floatFromInt(i)) * 52.0, .w = 348, .h = 42 };
            self.drawMenuRow(labels[i], r, i == self.pause_sel, true);
        }
        gfx.drawWrapped(gfx.getFont(.serif_small), objectiveFor(&self.progress), 470, 508, 14, 0.2, 340, 19, core.rgba(204, 192, 168, 210), 2, true, 640);
        gfx.drawTextCentered(gfx.getFont(.sans), "ESC TO RESUME", 640, 606, 10, 2.0, core.rgba(198, 176, 128, 160));
    }

    fn milestoneText(i: usize) []const u8 {
        return switch (i) {
            0 => "Escaped the hold of Kael Vane",
            1 => "Crossed the Ashwood with Anselm",
            2 => "Cleared the north road",
            3 => "Defied the master in his keep",
            4 => "Reached the gilded city of Lorn",
            5 => "Found Lys and the servant gate",
            6 => "Rescued Princess Amara",
            7 => "Defeated Darius Morvane",
            8 => "Broke the Pale Crown",
            9 => "Walked east with Amara",
            else => "",
        };
    }

    fn milestoneDone(self: *Game, i: usize) bool {
        return switch (i) {
            0 => self.progress.guards_dead or @intFromEnum(self.progress.stage) >= @intFromEnum(core.Stage.act1_ashwood),
            1 => self.progress.anselm_met,
            2 => self.progress.captain_dead,
            3 => self.progress.vane_defeated,
            4 => self.progress.capital_arrived,
            5 => self.progress.lys_met,
            6 => self.progress.amara_rescued,
            7 => self.progress.darius_defeated,
            8 => self.progress.morvane_defeated,
            9 => self.progress.ending_seen,
            else => false,
        };
    }

    fn drawJournal(self: *Game) void {
        self.drawDim(184);
        const panel = Rect{ .x = 56, .y = 34, .w = 1168, .h = 650 };
        gfx.panelOrnate(panel, core.rgba(13, 15, 21, 246), core.rgba(206, 176, 110, 190));
        gfx.drawTextShadow(gfx.getFont(.serif_big), "THE PILGRIM'S RECORD", 84, 48, 28, 1.0, core.rgba(242, 228, 198, 255), core.rgba(0, 0, 0, 190), 2);

        const tab0 = Rect{ .x = 84, .y = 96, .w = 180, .h = 34 };
        const tab1 = Rect{ .x = 274, .y = 96, .w = 180, .h = 34 };
        gfx.panel(tab0, if (self.journal_tab == 0) core.rgba(202, 168, 100, 235) else core.rgba(18, 20, 26, 210), core.rgba(188, 158, 96, 100));
        gfx.panel(tab1, if (self.journal_tab == 1) core.rgba(202, 168, 100, 235) else core.rgba(18, 20, 26, 210), core.rgba(188, 158, 96, 100));
        gfx.drawTextCentered(gfx.getFont(.serif_small), "JOURNEY", tab0.center().x, tab0.y + 6, 17, 0.8, if (self.journal_tab == 0) core.rgba(28, 22, 14, 255) else core.rgba(226, 214, 190, 220));
        var vc_buf: [24]u8 = undefined;
        const vc = std.fmt.bufPrint(&vc_buf, "SCRIPTURE {d}/{d}", .{ self.progress.verseCount(), core.VERSE_COUNT }) catch "SCRIPTURE";
        gfx.drawTextCentered(gfx.getFont(.serif_small), vc, tab1.center().x, tab1.y + 6, 15, 0.4, if (self.journal_tab == 1) core.rgba(28, 22, 14, 255) else core.rgba(226, 214, 190, 220));

        if (self.journal_tab == 0) {
            const lp = Rect{ .x = 84, .y = 148, .w = 470, .h = 474 };
            gfx.panel(lp, core.rgba(18, 20, 26, 200), core.rgba(170, 146, 94, 70));
            gfx.drawText(gfx.getFont(.sans), "CURRENT OBJECTIVE", 106, 166, 11, 2.0, core.rgba(208, 180, 118, 220));
            gfx.drawWrapped(gfx.getFont(.serif_body), objectiveFor(&self.progress), 106, 190, 21, 0.3, 426, 29, core.rgba(240, 228, 204, 245), 0, false, 0);
            rl.DrawLineEx(.{ .x = 106, .y = 284 }, .{ .x = 532, .y = 284 }, 1.0, core.rgba(188, 158, 96, 70));

            var time_buf: [16]u8 = undefined;
            const time_text = formatClock(&time_buf, self.progress.play_time);
            const rows = [_][2][]const u8{
                .{ "Chapter", stageName(self.progress.stage) },
                .{ "Level", "" },
                .{ "Health", "" },
                .{ "Faith", "" },
                .{ "Kills", "" },
                .{ "Deaths", "" },
                .{ "Verses found", "" },
                .{ "Shrines", "" },
                .{ "Gifts received", "" },
                .{ "Play time", time_text },
            };
            var i: usize = 0;
            while (i < rows.len) : (i += 1) {
                const y = 304.0 + @as(f32, @floatFromInt(i)) * 27.0;
                gfx.drawText(gfx.getFont(.sans), rows[i][0], 106, y, 13, 0.2, core.rgba(194, 182, 158, 200));
                var val_buf: [48]u8 = undefined;
                const val: []const u8 = switch (i) {
                    1 => std.fmt.bufPrint(&val_buf, "{d}  ({d} xp)", .{ self.player.level, self.player.xp }) catch "",
                    2 => std.fmt.bufPrint(&val_buf, "{d} / {d}", .{ @as(i32, @intFromFloat(self.player.hp)), @as(i32, @intFromFloat(self.player.max_hp)) }) catch "",
                    3 => std.fmt.bufPrint(&val_buf, "{d} / {d}", .{ self.player.faith, self.player.max_faith }) catch "",
                    4 => std.fmt.bufPrint(&val_buf, "{d}", .{self.progress.kills}) catch "",
                    5 => std.fmt.bufPrint(&val_buf, "{d}", .{self.progress.deaths}) catch "",
                    6 => std.fmt.bufPrint(&val_buf, "{d} / {d}", .{ self.progress.verseCount(), core.VERSE_COUNT }) catch "",
                    7 => std.fmt.bufPrint(&val_buf, "{d}", .{self.progress.shrines_found}) catch "",
                    8 => std.fmt.bufPrint(&val_buf, "{d}", .{self.progress.upgrade_count}) catch "",
                    else => rows[i][1],
                };
                gfx.drawTextRight(gfx.getFont(.sans), val, 532, y, 13, 0.2, core.rgba(226, 214, 188, 230));
            }

            const rp = Rect{ .x = 580, .y = 148, .w = 616, .h = 474 };
            gfx.panel(rp, core.rgba(18, 20, 26, 200), core.rgba(170, 146, 94, 70));
            gfx.drawText(gfx.getFont(.sans), "THE ROAD SO FAR", 602, 166, 11, 2.0, core.rgba(208, 180, 118, 220));
            i = 0;
            while (i < 10) : (i += 1) {
                const y = 198.0 + @as(f32, @floatFromInt(i)) * 40.0;
                const done = self.milestoneDone(i);
                const col = if (done) core.rgba(222, 190, 120, 255) else core.rgba(92, 88, 80, 255);
                rl.DrawCircleV(.{ .x = 612, .y = y + 8 }, 7, core.rgba(24, 24, 26, 255));
                rl.DrawCircleLines(@intFromFloat(612), @intFromFloat(y + 8), 7, col);
                if (done) {
                    rl.DrawLineEx(.{ .x = 607, .y = y + 8 }, .{ .x = 611, .y = y + 12 }, 1.8, col);
                    rl.DrawLineEx(.{ .x = 611, .y = y + 12 }, .{ .x = 618, .y = y + 3 }, 1.8, col);
                }
                gfx.drawText(gfx.getFont(.serif_small), milestoneText(i), 632, y, 17, 0.2, if (done) core.rgba(234, 224, 202, 240) else core.rgba(124, 118, 108, 190));
                if (i < 9) rl.DrawLineEx(.{ .x = 632, .y = y + 27 }, .{ .x = 1168, .y = y + 27 }, 1.0, core.rgba(80, 76, 68, 50));
            }
        } else {
            const lp = Rect{ .x = 84, .y = 148, .w = 520, .h = 474 };
            gfx.panel(lp, core.rgba(18, 20, 26, 200), core.rgba(170, 146, 94, 70));
            gfx.drawText(gfx.getFont(.sans), "WORDS FOUND ALONG THE ROAD", 104, 164, 11, 1.6, core.rgba(208, 180, 118, 220));
            rl.DrawLineEx(.{ .x = 104, .y = 186 }, .{ .x = 584, .y = 186 }, 1.0, core.rgba(188, 158, 96, 70));

            const visible: usize = 12;
            var row: usize = 0;
            while (row < visible) : (row += 1) {
                const idx = self.journal_scroll + row;
                if (idx >= core.VERSE_COUNT) break;
                const vid: core.VerseId = @enumFromInt(idx);
                const unlocked = self.progress.hasVerse(vid);
                const selected = idx == self.journal_sel;
                const r = Rect{ .x = 100, .y = 196 + @as(f32, @floatFromInt(row)) * 30.0, .w = 488, .h = 27 };
                if (selected) gfx.panel(r, core.rgba(192, 158, 92, 60), core.rgba(206, 176, 110, 130));
                const text = if (unlocked) story.verseData(vid).reference else "—  sealed  —";
                gfx.drawText(gfx.getFont(.serif_small), text, 114, r.y + 4, 16, 0.3, if (unlocked) core.rgba(232, 220, 196, 235) else core.rgba(110, 106, 98, 190));
                if (selected) {
                    rl.DrawTriangle(.{ .x = 578, .y = r.y + 9 }, .{ .x = 584, .y = r.y + 13 }, .{ .x = 578, .y = r.y + 17 }, core.rgba(230, 202, 140, 220));
                }
            }
            var page_buf: [24]u8 = undefined;
            const page = std.fmt.bufPrint(&page_buf, "{d} / {d}", .{ self.journal_sel + 1, core.VERSE_COUNT }) catch "";
            gfx.drawTextRight(gfx.getFont(.sans), page, 584, 594, 12, 0.5, core.rgba(186, 172, 144, 190));

            const rp = Rect{ .x = 628, .y = 148, .w = 568, .h = 474 };
            gfx.panel(rp, core.rgba(22, 21, 19, 220), core.rgba(196, 166, 104, 100));
            const vid: core.VerseId = @enumFromInt(self.journal_sel);
            if (self.progress.hasVerse(vid)) {
                const v = story.verseData(vid);
                gfx.drawTextCentered(gfx.getFont(.sans), "HOLY SCRIPTURE", 912, 166, 10, 3.0, core.rgba(204, 174, 112, 210));
                gfx.drawTextCentered(gfx.getFont(.serif_big), v.reference, 912, 186, 26, 0.5, core.rgba(244, 230, 198, 250));
                gfx.drawTextCentered(gfx.getFont(.serif_small), v.label, 912, 224, 15, 0.3, core.rgba(200, 184, 150, 215));
                rl.DrawLineEx(.{ .x = 680, .y = 252 }, .{ .x = 1144, .y = 252 }, 1.0, core.rgba(196, 166, 100, 80));
                var size: f32 = 19;
                var lh: f32 = 26;
                if (v.text.len > 360) {
                    size = 17;
                    lh = 23;
                }
                gfx.drawWrapped(gfx.getFont(.serif_body), v.text, 662, 270, size, 0.2, 500, lh, core.rgba(236, 226, 206, 245), 0, false, 0);
                gfx.drawTextRight(gfx.getFont(.sans), "KJV", 1168, 590, 10, 0.8, core.rgba(186, 164, 124, 160));
            } else {
                rl.DrawCircleLines(912, 300, 28, core.rgba(122, 112, 92, 180));
                rl.DrawRectangleRec(.{ .x = 902, .y = 296, .width = 20, .height = 16 }, core.rgba(122, 112, 92, 180));
                rl.DrawLineEx(.{ .x = 906, .y = 296 }, .{ .x = 906, .y = 288 }, 2.0, core.rgba(122, 112, 92, 180));
                rl.DrawLineEx(.{ .x = 918, .y = 296 }, .{ .x = 918, .y = 288 }, 2.0, core.rgba(122, 112, 92, 180));
                rl.DrawLineEx(.{ .x = 906, .y = 288 }, .{ .x = 918, .y = 288 }, 2.0, core.rgba(122, 112, 92, 180));
                gfx.drawTextCentered(gfx.getFont(.serif_small), "This word has not yet been found.", 912, 348, 18, 0.3, core.rgba(170, 160, 140, 210));
                gfx.drawWrapped(gfx.getFont(.serif_small), "Search the road, the shrines, and the quiet places. Scripture is a lamp, not a prize.", 690, 386, 15, 0.2, 444, 22, core.rgba(142, 134, 120, 200), 0, true, 912);
            }
        }

        gfx.drawTextCentered(gfx.getFont(.sans), "LEFT / RIGHT  TABS     UP / DOWN  SELECT     TAB  CLOSE", 640, 646, 10, 1.6, core.rgba(198, 176, 128, 170));
    }

    fn drawUpgrade(self: *Game) void {
        self.drawDim(190);
        draw.glowAdditive(self.art, .{ .x = 640, .y = 320 }, 500, core.rgba(228, 188, 104, 20));
        gfx.drawTextCenteredShadow(gfx.getFont(.serif_big), "A GIFT FROM THE SHEPHERD", 640, 66, 34, 1.0, core.rgba(246, 230, 196, 255), core.rgba(0, 0, 0, 200), 2.5);
        var lv_buf: [48]u8 = undefined;
        const lv = std.fmt.bufPrint(&lv_buf, "Level {d}  ·  Choose one", .{self.player.level}) catch "";
        gfx.drawTextCentered(gfx.getFont(.serif_small), lv, 640, 114, 17, 0.4, core.rgba(210, 194, 160, 220));
        rl.DrawLineEx(.{ .x = 430, .y = 146 }, .{ .x = 850, .y = 146 }, 1.0, core.rgba(204, 172, 104, 100));

        var i: usize = 0;
        while (i < 3) : (i += 1) {
            const u = self.upgrade_cards[i];
            const selected = i == self.upgrade_sel;
            const lift: f32 = if (selected) 12.0 else 0.0;
            const r = Rect{ .x = 150 + @as(f32, @floatFromInt(i)) * 340.0, .y = 190 - lift, .w = 300, .h = 382 };
            const uc = upgradeColor(u);
            const fill = core.mixColor(core.rgba(16, 17, 22, 255), uc, if (selected) 0.22 else 0.12);
            const border = if (selected) uc else core.alpha(uc, 110);
            gfx.panelOrnate(r, fill, border);
            if (selected) {
                draw.glowAdditive(self.art, .{ .x = r.center().x, .y = r.y + 90 }, 120, core.alpha(uc, 30));
            }
            rl.DrawCircleV(.{ .x = r.center().x, .y = r.y + 86 }, 44, core.rgba(12, 13, 18, 220));
            rl.DrawCircleLines(@intFromFloat(r.center().x), @intFromFloat(r.y + 86), 44, core.alpha(uc, 180));
            drawUpgradeIcon(u, .{ .x = r.center().x, .y = r.y + 86 }, 1.0, uc);
            rl.DrawCircleV(.{ .x = r.x + r.w - 24, .y = r.y + 24 }, 15, core.rgba(10, 11, 16, 230));
            rl.DrawCircleLines(@intFromFloat(r.x + r.w - 24), @intFromFloat(r.y + 24), 15, core.alpha(uc, 180));
            var num_buf: [4]u8 = undefined;
            const num = std.fmt.bufPrint(&num_buf, "{d}", .{i + 1}) catch "";
            gfx.drawTextCentered(gfx.getFont(.sans_big), num, r.x + r.w - 24, r.y + 15, 16, 0, core.rgba(236, 226, 202, 235));
            gfx.drawTextCentered(gfx.getFont(.serif_big), upgradeName(u), r.center().x, r.y + 150, 23, 0.4, core.rgba(244, 232, 206, 250));
            rl.DrawLineEx(.{ .x = r.x + 40, .y = r.y + 186 }, .{ .x = r.x + r.w - 40, .y = r.y + 186 }, 1.0, core.alpha(uc, 90));
            gfx.drawWrapped(gfx.getFont(.serif_small), upgradeDesc(u), r.x + 30, r.y + 204, 17, 0.2, r.w - 60, 24, core.rgba(218, 208, 186, 235), 0, true, r.center().x);
            if (selected) {
                gfx.drawTextCentered(gfx.getFont(.sans), "PRESS ENTER TO RECEIVE", r.center().x, r.y + 340, 10, 1.4, core.alpha(uc, 210));
            }
        }

        if (self.pending_levels > 1) {
            var p_buf: [48]u8 = undefined;
            const pt = std.fmt.bufPrint(&p_buf, "{d} gifts remain after this one", .{self.pending_levels - 1}) catch "";
            gfx.drawTextCentered(gfx.getFont(.serif_small), pt, 640, 604, 15, 0.3, core.rgba(206, 190, 154, 200));
        }
        gfx.drawTextCentered(gfx.getFont(.sans), "1  2  3  OR  LEFT / RIGHT  ·  ENTER TO CHOOSE", 640, 642, 11, 1.6, core.rgba(206, 184, 136, 180));
    }

    fn drawShop(self: *Game) void {
        self.drawDim(172);
        const panel = Rect{ .x = 220, .y = 88, .w = 840, .h = 544 };
        gfx.panelOrnate(panel, core.rgba(13, 15, 21, 246), core.rgba(206, 176, 110, 190));
        gfx.drawTextShadow(gfx.getFont(.serif_big), "THE PEDDLER", 252, 106, 30, 1.0, core.rgba(242, 228, 198, 255), core.rgba(0, 0, 0, 190), 2);
        gfx.drawText(gfx.getFont(.serif_small), "Wares for the road, and no questions asked.", 254, 146, 16, 0.2, core.rgba(198, 186, 160, 220));
        var coin_buf: [24]u8 = undefined;
        const coin = std.fmt.bufPrint(&coin_buf, "{d} coin", .{self.player.coins}) catch "";
        rl.DrawCircleV(.{ .x = 984, .y = 118 }, 8, core.rgba(166, 118, 38, 255));
        rl.DrawCircleV(.{ .x = 984, .y = 118 }, 5.5, core.rgba(236, 190, 76, 255));
        gfx.drawText(gfx.getFont(.sans_big), coin, 998, 106, 17, 0.3, core.rgba(242, 224, 180, 245));
        rl.DrawLineEx(.{ .x = 252, .y = 174 }, .{ .x = 1028, .y = 174 }, 1.0, core.rgba(194, 164, 100, 80));

        var i: usize = 0;
        while (i < shop_items.len) : (i += 1) {
            const item = shop_items[i];
            const selected = i == @as(usize, self.shop_sel) % shop_items.len;
            const r = Rect{ .x = 252, .y = 188 + @as(f32, @floatFromInt(i)) * 54.0, .w = 776, .h = 46 };
            if (selected) {
                gfx.panel(r, core.rgba(198, 164, 98, 54), core.rgba(216, 184, 116, 140));
            } else {
                rl.DrawLineEx(.{ .x = r.x, .y = r.y + r.h - 1 }, .{ .x = r.x + r.w, .y = r.y + r.h - 1 }, 1.0, core.rgba(90, 84, 72, 70));
            }
            gfx.drawText(gfx.getFont(.serif_small), item.name, r.x + 16, r.y + 8, 18, 0.3, core.rgba(236, 224, 200, 245));
            var price_buf: [16]u8 = undefined;
            const price = std.fmt.bufPrint(&price_buf, "{d}", .{item.price}) catch "";
            const can = self.player.coins >= item.price;
            gfx.drawTextRight(gfx.getFont(.sans_big), price, r.x + r.w - 20, r.y + 10, 17, 0.2, if (can) core.rgba(238, 206, 130, 245) else core.rgba(190, 96, 88, 220));
            rl.DrawCircleV(.{ .x = r.x + r.w - 46, .y = r.y + 23 }, 5, if (can) core.rgba(226, 182, 74, 220) else core.rgba(100, 80, 62, 180));
        }

        const sel_item = shop_items[@as(usize, self.shop_sel) % shop_items.len];
        const desc = Rect{ .x = 252, .y = 470, .w = 776, .h = 74 };
        gfx.panel(desc, core.rgba(20, 20, 22, 210), core.rgba(180, 152, 94, 70));
        gfx.drawText(gfx.getFont(.sans), "THE PEDDLER SAYS", 270, 482, 10, 2.0, core.rgba(204, 176, 116, 210));
        gfx.drawText(gfx.getFont(.serif_small), sel_item.desc, 270, 502, 17, 0.2, core.rgba(226, 216, 194, 235));
        gfx.drawTextCentered(gfx.getFont(.sans), "ENTER  BUY     ESC  LEAVE", 640, 592, 10, 1.8, core.rgba(198, 176, 128, 180));
    }

    fn drawDead(self: *Game) void {
        gfx.gradientV(0, 0, core.VIRTUAL_W, core.VIRTUAL_H, core.rgba(30, 8, 12, 255), core.rgba(4, 3, 5, 255), 40);
        rl.DrawRectangle(0, 0, @intFromFloat(core.VIRTUAL_W), @intFromFloat(core.VIRTUAL_H), core.rgba(80, 6, 10, 40));
        gfx.vignette(self.art, 220);
        gfx.drawTextCenteredShadow(gfx.getFont(.serif_title), "FALLEN", 640, 74, 94, 4.0, core.rgba(172, 44, 42, 255), core.rgba(0, 0, 0, 230), 4);
        gfx.drawTextCentered(gfx.getFont(.serif_small), "The road is not ended.", 640, 188, 20, 0.5, core.rgba(208, 190, 168, 230));
        rl.DrawLineEx(.{ .x = 470, .y = 222 }, .{ .x = 810, .y = 222 }, 1.0, core.rgba(176, 80, 72, 100));

        const v = story.verseData(.psalm34_18);
        const vp = Rect{ .x = 260, .y = 242, .w = 760, .h = 196 };
        gfx.panelOrnate(vp, core.rgba(18, 14, 16, 235), core.rgba(196, 152, 108, 150));
        gfx.drawTextCentered(gfx.getFont(.sans), "HOLY SCRIPTURE", 640, 258, 10, 3.0, core.rgba(206, 172, 112, 210));
        gfx.drawTextCentered(gfx.getFont(.serif_big), v.reference, 640, 276, 24, 0.5, core.rgba(242, 226, 196, 250));
        gfx.drawWrapped(gfx.getFont(.serif_body), v.text, 320, 316, 20, 0.3, 640, 28, core.rgba(232, 220, 198, 240), 0, true, 640);

        const labels = [_][]const u8{ "Rise at the last campfire", "Return to title" };
        var i: usize = 0;
        while (i < 2) : (i += 1) {
            const r = Rect{ .x = 440, .y = 470 + @as(f32, @floatFromInt(i)) * 54.0, .w = 400, .h = 42 };
            self.drawMenuRow(labels[i], r, i == self.dead_sel, true);
        }
        gfx.drawTextCentered(gfx.getFont(.serif_small), self.zone.name, 640, 596, 15, 0.3, core.rgba(190, 168, 140, 200));
        gfx.drawTextCentered(gfx.getFont(.sans), "ENTER TO CHOOSE", 640, 646, 10, 2.0, core.rgba(196, 164, 130, 170));
    }

    fn drawEpilogue(self: *Game) void {
        self.drawDawnBackdrop();
        const fade = core.clamp(self.epilogue_t * 0.8, 0, 1);
        const alpha: u8 = @intFromFloat(fade * 255.0);
        gfx.drawTextCenteredShadow(gfx.getFont(.serif_big), "THE ROAD EAST", 640, 54, 40, 2.0, core.alpha(core.rgba(246, 232, 202, 255), alpha), core.rgba(0, 0, 0, alpha), 2.5);
        gfx.drawTextCentered(gfx.getFont(.sans), "EPILOGUE", 640, 106, 11, 4.0, core.alpha(core.rgba(214, 186, 124, 255), alpha));

        const para = "They did not ride to a palace. They rode north, toward the ruins of Misq, with a stolen horse, a bag of bread, and the Word hidden in Eliab's coat.";
        gfx.drawWrapped(gfx.getFont(.serif_body), para, 270, 138, 21, 0.3, 740, 30, core.alpha(core.rgba(238, 228, 208, 255), alpha), 0, true, 640);

        var stat_buf: [160]u8 = undefined;
        var time_buf: [16]u8 = undefined;
        const time_text = formatClock(&time_buf, self.progress.play_time);
        const stats = std.fmt.bufPrint(&stat_buf, "{d} kills  ·  {d} deaths  ·  {d}/{d} verses  ·  {s}", .{ self.progress.kills, self.progress.deaths, self.progress.verseCount(), core.VERSE_COUNT, time_text }) catch "";
        gfx.drawTextCentered(gfx.getFont(.sans), stats, 640, 244, 13, 0.5, core.alpha(core.rgba(218, 206, 184, 230), alpha));

        const walk = @min(self.epilogue_t * 16.0, 140.0);
        const bob = @sin(self.epilogue_t * 6.0) * 1.5;
        chars.drawCharacter(.eliab, .{ .x = 420 + walk, .y = 610 + bob }, 3.4, .{ .x = 1, .y = 0 }, self.epilogue_t * 7.0, true, 0, 0, false, 0, alpha);
        chars.drawCharacter(.amara, .{ .x = 520 + walk, .y = 618 - bob }, 3.1, .{ .x = 1, .y = 0 }, self.epilogue_t * 7.0 + 1.4, true, 0, 0, false, 0, alpha);

        if (self.epilogue_t > 1.0) {
            const pulse = 0.55 + 0.45 * @sin(self.time * 3.0);
            gfx.drawTextCentered(gfx.getFont(.sans), "PRESS ENTER FOR A WORD OF WHAT COMES NEXT", 640, 680, 11, 1.6, core.rgba(218, 198, 156, @intFromFloat(130.0 + pulse * 90.0)));
        }
    }

    fn drawSeason2(self: *Game) void {
        gfx.gradientV(0, 0, core.VIRTUAL_W, core.VIRTUAL_H, core.rgba(34, 10, 14, 255), core.rgba(3, 3, 5, 255), 44);
        draw.glowAdditive(self.art, .{ .x = 640, .y = 230 }, 330, core.rgba(190, 42, 48, 50));
        rl.DrawCircleV(.{ .x = 640, .y = 230 }, 86, core.rgba(120, 24, 30, 220));
        rl.DrawCircleV(.{ .x = 640, .y = 230 }, 74, core.rgba(168, 38, 44, 220));
        rl.DrawCircleV(.{ .x = 640, .y = 230 }, 58, core.rgba(84, 18, 24, 220));
        // Cracked crown silhouette.
        rl.DrawRectangleRec(.{ .x = 584, .y = 318, .width = 112, .height = 16 }, core.rgba(18, 12, 14, 255));
        rl.DrawTriangle(.{ .x = 584, .y = 318 }, .{ .x = 596, .y = 278 }, .{ .x = 612, .y = 318 }, core.rgba(18, 12, 14, 255));
        rl.DrawTriangle(.{ .x = 612, .y = 318 }, .{ .x = 640, .y = 262 }, .{ .x = 668, .y = 318 }, core.rgba(18, 12, 14, 255));
        rl.DrawTriangle(.{ .x = 668, .y = 318 }, .{ .x = 684, .y = 278 }, .{ .x = 696, .y = 318 }, core.rgba(18, 12, 14, 255));
        rl.DrawLineEx(.{ .x = 622, .y = 274 }, .{ .x = 632, .y = 296 }, 1.6, core.rgba(232, 142, 120, 220));
        rl.DrawLineEx(.{ .x = 632, .y = 296 }, .{ .x = 626, .y = 314 }, 1.6, core.rgba(232, 142, 120, 220));
        rl.DrawLineEx(.{ .x = 660, .y = 282 }, .{ .x = 652, .y = 302 }, 1.4, core.rgba(232, 142, 120, 200));

        var i: usize = 0;
        while (i < 46) : (i += 1) {
            const h = core.hash2(@intCast(i), 41, 0x2D19);
            const x = @as(f32, @floatFromInt(h & 1023)) / 1023.0 * core.VIRTUAL_W;
            const y = 640.0 - @mod(self.time * (8.0 + @as(f32, @floatFromInt(h & 15))) + @as(f32, @floatFromInt((h >> 10) & 255)) * 2.0, 560.0);
            const tw = 0.3 + 0.7 * @abs(@sin(self.time * 1.5 + @as(f32, @floatFromInt(i))));
            rl.DrawCircleV(.{ .x = x + @sin(self.time + @as(f32, @floatFromInt(i))) * 10.0, .y = y }, 1.0, core.rgba(214, 104, 82, @intFromFloat(tw * 110.0)));
        }

        gfx.drawTextCentered(gfx.getFont(.serif_small), "FALLEN-MISQ", 640, 52, 18, 4.0, core.rgba(212, 184, 126, 230));
        gfx.drawTextCenteredShadow(gfx.getFont(.serif_title), "SEASON II", 640, 76, 68, 3.0, core.rgba(244, 232, 210, 255), core.rgba(0, 0, 0, 230), 3);
        gfx.drawTextCentered(gfx.getFont(.serif_big), "THE CROWN OF ASH", 640, 164, 24, 2.0, core.rgba(204, 92, 84, 235));
        rl.DrawLineEx(.{ .x = 430, .y = 206 }, .{ .x = 850, .y = 206 }, 1.0, core.rgba(180, 92, 82, 100));

        const lines = [_][]const u8{
            "The Pale Crown is broken. The throne of Lorn is not.",
            "A fallen kingdom stirs beneath the ash.",
            "And the song of Eliab has only begun.",
        };
        i = 0;
        while (i < lines.len) : (i += 1) {
            const delay = 0.4 + @as(f32, @floatFromInt(i)) * 0.55;
            const a = core.clamp((self.season2_t - delay) * 1.6, 0, 1);
            const y = 350.0 + @as(f32, @floatFromInt(i)) * 42.0;
            gfx.drawTextCentered(gfx.getFont(.serif_body), lines[i], 640, y, 21, 0.4, core.rgba(232, 220, 200, @intFromFloat(a * 235.0)));
        }

        if (self.season2_t > 2.4) {
            const pulse = 0.55 + 0.45 * @sin(self.time * 3.0);
            gfx.drawTextCentered(gfx.getFont(.sans), "PRESS ENTER TO RETURN TO TITLE", 640, 660, 11, 2.0, core.rgba(206, 184, 136, @intFromFloat(120.0 + pulse * 90.0)));
        }
        gfx.drawTextCentered(gfx.getFont(.sans), "A FALLEN-MISQ STORY", 640, 622, 9, 3.0, core.rgba(168, 130, 104, 150));
        gfx.vignette(self.art, 190);
    }
};
