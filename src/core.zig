const rl = @import("rl.zig").c;

pub const VIRTUAL_W: f32 = 1280;
pub const VIRTUAL_H: f32 = 720;
pub const TILE_W: f32 = 64;
pub const TILE_H: f32 = 32;
pub const ISO_X: f32 = TILE_W * 0.5;
pub const ISO_Y: f32 = TILE_H * 0.5;

pub const MAX_W: usize = 56;
pub const MAX_H: usize = 44;
pub const MAX_TILES: usize = MAX_W * MAX_H;
pub const MAX_PROPS: usize = 280;
pub const MAX_ENEMIES: usize = 32;
pub const MAX_NPCS: usize = 16;
pub const MAX_INTERACT: usize = 32;
pub const MAX_TRIGGERS: usize = 16;
pub const MAX_PICKUPS: usize = 40;
pub const MAX_PROJECTILES: usize = 96;
pub const MAX_PARTICLES: usize = 360;
pub const MAX_FLOATERS: usize = 48;

pub const Vec2 = struct {
    x: f32 = 0,
    y: f32 = 0,

    pub fn add(a: Vec2, b: Vec2) Vec2 {
        return .{ .x = a.x + b.x, .y = a.y + b.y };
    }
    pub fn sub(a: Vec2, b: Vec2) Vec2 {
        return .{ .x = a.x - b.x, .y = a.y - b.y };
    }
    pub fn mul(a: Vec2, s: f32) Vec2 {
        return .{ .x = a.x * s, .y = a.y * s };
    }
    pub fn length(a: Vec2) f32 {
        return @sqrt(a.x * a.x + a.y * a.y);
    }
    pub fn lengthSq(a: Vec2) f32 {
        return a.x * a.x + a.y * a.y;
    }
    pub fn normalized(a: Vec2) Vec2 {
        const l = a.length();
        if (l < 0.0001) return .{};
        return .{ .x = a.x / l, .y = a.y / l };
    }
    pub fn dist(a: Vec2, b: Vec2) f32 {
        return a.sub(b).length();
    }
    pub fn distSq(a: Vec2, b: Vec2) f32 {
        return a.sub(b).lengthSq();
    }
    pub fn dot(a: Vec2, b: Vec2) f32 {
        return a.x * b.x + a.y * b.y;
    }
    pub fn perp(a: Vec2) Vec2 {
        return .{ .x = -a.y, .y = a.x };
    }
    pub fn lerp(a: Vec2, b: Vec2, t: f32) Vec2 {
        return .{ .x = a.x + (b.x - a.x) * t, .y = a.y + (b.y - a.y) * t };
    }
};

pub fn v(x: f32, y: f32) Vec2 {
    return .{ .x = x, .y = y };
}

pub const Rect = struct {
    x: f32 = 0,
    y: f32 = 0,
    w: f32 = 0,
    h: f32 = 0,

    pub fn contains(r: Rect, p: Vec2) bool {
        return p.x >= r.x and p.x <= r.x + r.w and p.y >= r.y and p.y <= r.y + r.h;
    }
    pub fn center(r: Rect) Vec2 {
        return .{ .x = r.x + r.w * 0.5, .y = r.y + r.h * 0.5 };
    }
    pub fn expanded(r: Rect, amount: f32) Rect {
        return .{ .x = r.x - amount, .y = r.y - amount, .w = r.w + amount * 2, .h = r.h + amount * 2 };
    }
    pub fn overlaps(a: Rect, b: Rect) bool {
        return a.x < b.x + b.w and a.x + a.w > b.x and a.y < b.y + b.h and a.y + a.h > b.y;
    }
};

pub fn clamp(x: f32, lo: f32, hi: f32) f32 {
    return if (x < lo) lo else if (x > hi) hi else x;
}
pub fn clampInt(x: i32, lo: i32, hi: i32) i32 {
    return if (x < lo) lo else if (x > hi) hi else x;
}
pub fn lerp(a: f32, b: f32, t: f32) f32 {
    return a + (b - a) * t;
}
pub fn approach(current: f32, target: f32, amount: f32) f32 {
    if (current < target) return @min(current + amount, target);
    return @max(current - amount, target);
}
pub fn smoothstep(t: f32) f32 {
    const x = clamp(t, 0, 1);
    return x * x * (3 - 2 * x);
}
pub fn easeOut(t: f32) f32 {
    const x = clamp(t, 0, 1);
    return 1 - (1 - x) * (1 - x);
}
pub fn angleLerp(a: f32, b: f32, t: f32) f32 {
    var d = b - a;
    while (d > std.math.pi) d -= std.math.tau;
    while (d < -std.math.pi) d += std.math.tau;
    return a + d * t;
}
pub fn angleDiff(a: f32, b: f32) f32 {
    var d = b - a;
    while (d > std.math.pi) d -= std.math.tau;
    while (d < -std.math.pi) d += std.math.tau;
    return d;
}

const std = @import("std");

pub const Color = rl.Color;
pub const WHITE = Color{ .r = 255, .g = 255, .b = 255, .a = 255 };
pub const BLACK = Color{ .r = 0, .g = 0, .b = 0, .a = 255 };
pub const CLEAR = Color{ .r = 0, .g = 0, .b = 0, .a = 0 };

pub fn rgba(r: u8, g: u8, b: u8, a: u8) Color {
    return .{ .r = r, .g = g, .b = b, .a = a };
}
pub fn alpha(c: Color, a: u8) Color {
    return .{ .r = c.r, .g = c.g, .b = c.b, .a = a };
}
pub fn mixColor(a: Color, b: Color, t: f32) Color {
    const f = clamp(t, 0, 1);
    return .{
        .r = @intFromFloat(@as(f32, @floatFromInt(a.r)) + (@as(f32, @floatFromInt(b.r)) - @as(f32, @floatFromInt(a.r))) * f),
        .g = @intFromFloat(@as(f32, @floatFromInt(a.g)) + (@as(f32, @floatFromInt(b.g)) - @as(f32, @floatFromInt(a.g))) * f),
        .b = @intFromFloat(@as(f32, @floatFromInt(a.b)) + (@as(f32, @floatFromInt(b.b)) - @as(f32, @floatFromInt(a.b))) * f),
        .a = @intFromFloat(@as(f32, @floatFromInt(a.a)) + (@as(f32, @floatFromInt(b.a)) - @as(f32, @floatFromInt(a.a))) * f),
    };
}
pub fn shadeColor(c: Color, f: f32) Color {
    return .{
        .r = @intFromFloat(clamp(@as(f32, @floatFromInt(c.r)) * f, 0, 255)),
        .g = @intFromFloat(clamp(@as(f32, @floatFromInt(c.g)) * f, 0, 255)),
        .b = @intFromFloat(clamp(@as(f32, @floatFromInt(c.b)) * f, 0, 255)),
        .a = c.a,
    };
}

pub const Rng = struct {
    state: u64,

    pub fn init(seed: u64) Rng {
        var s = seed;
        if (s == 0) s = 0x9e3779b97f4a7c15;
        return .{ .state = s };
    }
    pub fn next(self: *Rng) u32 {
        var x = self.state;
        x ^= x >> 12;
        x ^= x << 25;
        x ^= x >> 27;
        self.state = x;
        return @truncate((x *% 2685821657736338717) >> 32);
    }
    pub fn float(self: *Rng) f32 {
        return @as(f32, @floatFromInt(self.next() & 0x00ffffff)) / 16777215.0;
    }
    pub fn range(self: *Rng, lo: f32, hi: f32) f32 {
        return lo + (hi - lo) * self.float();
    }
    pub fn int(self: *Rng, n: u32) u32 {
        if (n == 0) return 0;
        return self.next() % n;
    }
    pub fn chance(self: *Rng, p: f32) bool {
        return self.float() < p;
    }
};

pub fn hash2(x: i32, y: i32, seed: u32) u32 {
    var h: u32 = @as(u32, @bitCast(x)) *% 374761393 +% @as(u32, @bitCast(y)) *% 668265263 +% seed *% 2246822519;
    h = (h ^ (h >> 13)) *% 1274126177;
    return h ^ (h >> 16);
}

pub const ZoneId = enum(u8) {
    estate,
    ashwood,
    keep,
    capital,
    manor,
    sanctum,
};

pub const Stage = enum(u8) {
    prologue_wake,
    prologue_work,
    prologue_bed,
    prologue_night,
    act1_ashwood,
    act1_bandits,
    act1_keep,
    act1_vane,
    act2_capital,
    act2_manor,
    act2_rescue,
    act2_escape,
    act3_sanctum,
    ending,
    complete,
};

pub const VerseId = enum(u8) {
    psalm23,
    psalm27_1,
    psalm46_1,
    psalm46_10,
    psalm119_105,
    psalm34_18,
    isaiah41_10,
    isaiah53_5,
    philippians4_13,
    romans8_28,
    romans12_19,
    ephesians6_11,
    timothy1_7,
    proverbs3_5,
    matthew5_44,
    john15_13,
    exodus14_14,
    galatians5_1,
    joshua1_9,
    corinthians13,
    micah6_8,
    ruth1_16,
    hebrews13_5,
    psalm30_5,
    isaiah40_31,
    kings19_12,
    psalm56_3,
    psalm118_6,
    lamentations3_22,
    ecclesiastes3_1,
};
pub const VERSE_COUNT = @typeInfo(VerseId).@"enum".fields.len;

pub const SceneId = enum(u8) {
    intro,
    mara_gift,
    grim_tasks,
    night_arrest,
    estate_escape,
    anselm_meet,
    bandit_cleared,
    keep_approach,
    vane_intro,
    vane_defeat,
    capital_arrive,
    capital_rumor,
    lys_meet,
    manor_enter,
    amara_meet,
    darius_intro,
    darius_defeat,
    crypt_descent,
    morvane_intro,
    morvane_defeat,
    king_refusal,
    ending,
};

pub const Speaker = enum(u8) {
    narrator,
    eliab,
    vane,
    mara,
    grim,
    anselm,
    amara,
    aldric,
    morvane,
    darius,
    lys,
    guard,
    voice,
    crier,
    beggar,
};

pub const CharId = enum(u8) {
    eliab,
    vane,
    mara,
    grim,
    anselm,
    amara,
    aldric,
    morvane,
    darius,
    lys,
    guard,
    hound,
    archer,
    cultist,
    brute,
    wraith,
    bandit,
    captain,
    assassin,
    crier,
    beggar,
    priest,
    citizen,
};

pub const MusicTrack = enum(u8) {
    none,
    title,
    estate,
    ashwood,
    keep,
    capital,
    manor,
    sanctum,
    boss,
    ending,
};

pub const Sfx = enum(u8) {
    swing,
    hit,
    hurt,
    die,
    pickup,
    coin,
    heal,
    pray,
    level,
    ui,
    door,
    boss_roar,
    arrow,
    explosion,
    footstep,
    verse,
    block,
    dash,
};

pub const Tile = enum(u8) {
    grass,
    grass_dark,
    dirt,
    path,
    stone,
    cobble,
    marble,
    carpet,
    water,
    wood,
    blood,
    void,
    sand,
    hedge,
};

pub const PropKind = enum(u8) {
    manor,
    hut,
    stable,
    wall,
    fence,
    tree,
    pine,
    rock,
    barrel,
    crate,
    well,
    campfire,
    tent,
    brazier,
    statue,
    altar,
    pillar,
    hedge,
    fountain,
    stall,
    table,
    bed,
    woodpile,
    cart,
    gate,
    stairs,
    ruin_wall,
    gravestone,
    shrub,
    banner,
    throne,
    blood_rune,
    door,
    chest,
    torch,
    flowerbed,
    bridge,
    cathedral,
    house,
    tower,
    crypt_door,
    candle,
    pew,
    coffin,
    tree_stump,
    mushrooms,
    hay,
    fence_gate,
    carpet_rug,
    window,
    bones,
    brazier_bowl,
};

pub const EnemyKind = enum(u8) {
    guard,
    hound,
    archer,
    cultist,
    brute,
    wraith,
    bandit,
    captain,
    vane,
    darius,
    morvane,
    assassin,
};

pub const EnemyState = enum(u8) {
    dormant,
    idle,
    chase,
    windup,
    attack,
    recover,
    hurt,
    dead,
    special,
};

pub const EnemyStats = struct {
    hp: f32,
    damage: f32,
    speed: f32,
    radius: f32,
    xp: i32,
    coins: i32,
    scale: f32,
    boss: bool,
    ranged: bool,
    aggro: f32,
};

pub fn enemyStats(kind: EnemyKind) EnemyStats {
    return switch (kind) {
        .guard => .{ .hp = 72, .damage = 12, .speed = 2.45, .radius = 0.30, .xp = 18, .coins = 7, .scale = 1.0, .boss = false, .ranged = false, .aggro = 7.0 },
        .hound => .{ .hp = 38, .damage = 8, .speed = 3.75, .radius = 0.26, .xp = 10, .coins = 3, .scale = 0.82, .boss = false, .ranged = false, .aggro = 7.5 },
        .archer => .{ .hp = 52, .damage = 10, .speed = 2.05, .radius = 0.28, .xp = 20, .coins = 8, .scale = 0.98, .boss = false, .ranged = true, .aggro = 9.0 },
        .cultist => .{ .hp = 62, .damage = 14, .speed = 2.15, .radius = 0.30, .xp = 22, .coins = 9, .scale = 1.0, .boss = false, .ranged = true, .aggro = 8.0 },
        .brute => .{ .hp = 165, .damage = 22, .speed = 1.70, .radius = 0.42, .xp = 42, .coins = 18, .scale = 1.28, .boss = false, .ranged = false, .aggro = 6.5 },
        .wraith => .{ .hp = 84, .damage = 16, .speed = 3.0, .radius = 0.28, .xp = 30, .coins = 12, .scale = 1.05, .boss = false, .ranged = false, .aggro = 8.0 },
        .bandit => .{ .hp = 66, .damage = 11, .speed = 2.75, .radius = 0.30, .xp = 16, .coins = 6, .scale = 1.0, .boss = false, .ranged = false, .aggro = 7.0 },
        .captain => .{ .hp = 300, .damage = 19, .speed = 2.35, .radius = 0.40, .xp = 95, .coins = 40, .scale = 1.30, .boss = true, .ranged = false, .aggro = 10.0 },
        .vane => .{ .hp = 640, .damage = 18, .speed = 2.65, .radius = 0.42, .xp = 240, .coins = 80, .scale = 1.35, .boss = true, .ranged = false, .aggro = 12.0 },
        .darius => .{ .hp = 500, .damage = 20, .speed = 2.55, .radius = 0.40, .xp = 200, .coins = 60, .scale = 1.30, .boss = true, .ranged = true, .aggro = 12.0 },
        .morvane => .{ .hp = 1180, .damage = 22, .speed = 2.20, .radius = 0.45, .xp = 520, .coins = 140, .scale = 1.42, .boss = true, .ranged = true, .aggro = 14.0 },
        .assassin => .{ .hp = 90, .damage = 15, .speed = 3.45, .radius = 0.30, .xp = 28, .coins = 12, .scale = 1.0, .boss = false, .ranged = false, .aggro = 9.0 },
    };
}

pub fn enemyName(kind: EnemyKind) []const u8 {
    return switch (kind) {
        .guard => "Vane Guard",
        .hound => "Ash Hound",
        .archer => "Watch Archer",
        .cultist => "Blood Cultist",
        .brute => "Manor Brute",
        .wraith => "Hollow Wraith",
        .bandit => "Road Bandit",
        .captain => "Rook, Bandit Captain",
        .vane => "Kael Vane, the Master",
        .darius => "Darius Morvane",
        .morvane => "Lord Morvane",
        .assassin => "Morvane Assassin",
    };
}

pub fn charForEnemy(kind: EnemyKind) CharId {
    return switch (kind) {
        .guard => .guard,
        .hound => .hound,
        .archer => .archer,
        .cultist => .cultist,
        .brute => .brute,
        .wraith => .wraith,
        .bandit => .bandit,
        .captain => .captain,
        .vane => .vane,
        .darius => .darius,
        .morvane => .morvane,
        .assassin => .assassin,
    };
}

pub const InteractKind = enum(u8) {
    none,
    talk_mara,
    talk_grim,
    chore_well,
    chore_wood,
    chore_stable,
    bed,
    gate_estate,
    campfire,
    talk_anselm,
    gate_keep,
    talk_lys,
    merchant,
    shrine,
    talk_crier,
    beggar,
    cathedral,
    manor_gate,
    talk_amara,
    crypt_stairs,
    chest,
    talk_priest,
    sign,
};

pub const Player = struct {
    pos: Vec2 = .{ .x = 7, .y = 11 },
    vel: Vec2 = .{},
    aim: Vec2 = .{ .x = 1, .y = 0 },
    facing: Vec2 = .{ .x = 1, .y = 0 },
    hp: f32 = 100,
    max_hp: f32 = 100,
    faith: i32 = 3,
    max_faith: i32 = 3,
    level: u8 = 1,
    xp: i32 = 0,
    xp_next: i32 = 60,
    coins: i32 = 0,
    potions: i32 = 1,
    speed: f32 = 4.55,
    damage: f32 = 18,
    attack_cd: f32 = 0,
    attack_anim: f32 = 0,
    attack_serial: u16 = 0,
    swing_angle: f32 = 0,
    swing_dir: f32 = 1,
    dodge_timer: f32 = 0,
    dodge_cd: f32 = 0,
    invuln: f32 = 0,
    hurt_flash: f32 = 0,
    pray_timer: f32 = 0,
    pray_cd: f32 = 0,
    resolve: f32 = 0,
    combo: u8 = 0,
    combo_timer: f32 = 0,
    anim_t: f32 = 0,
    moving: bool = false,
    dead: bool = false,
    heal_pool: f32 = 0,
    potion_cd: f32 = 0,
    companion_ward: f32 = 0,
};

pub const Enemy = struct {
    active: bool = false,
    kind: EnemyKind = .guard,
    pos: Vec2 = .{},
    home: Vec2 = .{},
    vel: Vec2 = .{},
    hp: f32 = 1,
    max_hp: f32 = 1,
    damage: f32 = 1,
    speed: f32 = 1,
    radius: f32 = 0.3,
    state: EnemyState = .idle,
    timer: f32 = 0,
    state_time: f32 = 0,
    cooldown: f32 = 0,
    facing: Vec2 = .{ .x = 1, .y = 0 },
    level: u8 = 1,
    xp: i32 = 0,
    coins: i32 = 0,
    boss: bool = false,
    aggro: bool = false,
    aggro_range: f32 = 7,
    hit_flash: f32 = 0,
    death_timer: f32 = 0,
    anim_t: f32 = 0,
    telegraph: f32 = 0,
    phase: u8 = 1,
    barks: u8 = 0,
    last_hit: u16 = 0,
    attack_serial: u16 = 0,
    special: u8 = 0,
    scale: f32 = 1,
    active_boss: bool = false,
    ranged: bool = false,
    spawn_id: u8 = 0,
    stuck: f32 = 0,
};

pub const Npc = struct {
    active: bool = false,
    char: CharId = .citizen,
    speaker: Speaker = .narrator,
    name: []const u8 = "",
    pos: Vec2 = .{},
    facing: Vec2 = .{ .x = 1, .y = 0 },
    anim_t: f32 = 0,
    following: bool = false,
    bob: f32 = 0,
    radius: f32 = 0.3,
    palette_seed: u32 = 0,
};

pub const Interactable = struct {
    active: bool = false,
    kind: InteractKind = .none,
    pos: Vec2 = .{},
    radius: f32 = 1.1,
    data: u8 = 0,
    used: bool = false,
    label: []const u8 = "",
};

pub const Trigger = struct {
    active: bool = false,
    rect: Rect = .{},
    scene: SceneId = .intro,
    once: bool = true,
    fired: bool = false,
    delay: f32 = 0,
};

pub const Pickup = struct {
    active: bool = false,
    pos: Vec2 = .{},
    kind: PickupKind = .coin,
    value: i32 = 1,
    bob: f32 = 0,
    life: f32 = 30,
};

pub const PickupKind = enum(u8) {
    coin,
    potion,
    health,
};

pub const ProjectileKind = enum(u8) {
    arrow,
    blood_orb,
    shockwave,
    holy,
    slash_wave,
};

pub const Projectile = struct {
    active: bool = false,
    pos: Vec2 = .{},
    vel: Vec2 = .{},
    radius: f32 = 0.15,
    damage: f32 = 10,
    life: f32 = 3,
    max_life: f32 = 3,
    hostile: bool = true,
    kind: ProjectileKind = .arrow,
    rot: f32 = 0,
    grow: f32 = 0,
    hit_player: bool = false,
    z: f32 = 0.6,
    wobble: f32 = 0,
};

pub const ParticleKind = enum(u8) {
    spark,
    dust,
    ember,
    leaf,
    mote,
    ring,
    blood,
    holy,
    smoke,
    slash,
};

pub const Particle = struct {
    active: bool = false,
    pos: Vec2 = .{},
    z: f32 = 0,
    vel: Vec2 = .{},
    vz: f32 = 0,
    life: f32 = 0,
    max_life: f32 = 1,
    size: f32 = 2,
    color: Color = WHITE,
    kind: ParticleKind = .dust,
    gravity: f32 = 0,
    drag: f32 = 0,
    rot: f32 = 0,
};

pub const FloaterKind = enum(u8) {
    damage,
    heal,
    xp,
    text,
    crit,
};

pub const Floater = struct {
    active: bool = false,
    pos: Vec2 = .{},
    z: f32 = 0,
    value: i32 = 0,
    kind: FloaterKind = .damage,
    color: Color = WHITE,
    life: f32 = 0,
    max_life: f32 = 1,
    buf: [40]u8 = [_]u8{0} ** 40,
    len: u8 = 0,
};

pub const Prop = struct {
    active: bool = false,
    kind: PropKind = .tree,
    pos: Vec2 = .{},
    half: Vec2 = .{ .x = 0.5, .y = 0.5 },
    height: f32 = 1.2,
    solid: bool = false,
    circle: bool = false,
    flat: bool = false,
    tint: Color = WHITE,
    seed: u32 = 0,
    glow: f32 = 0,
    layer: u8 = 0,
    variant: u8 = 0,
};

pub const NpcDef = struct {
    char: CharId,
    speaker: Speaker,
    name: []const u8,
    pos: Vec2,
    facing: Vec2 = .{ .x = 0, .y = 1 },
};

pub const Progress = struct {
    stage: Stage = .prologue_wake,
    chores: u8 = 0,
    bible: bool = false,
    night: bool = false,
    guards_dead: bool = false,
    anselm_met: bool = false,
    captain_dead: bool = false,
    vane_defeated: bool = false,
    twist: bool = false,
    capital_arrived: bool = false,
    lys_met: bool = false,
    amara_rescued: bool = false,
    darius_defeated: bool = false,
    morvane_defeated: bool = false,
    ending_seen: bool = false,
    whisper_seen: bool = false,
    beggar_helped: bool = false,
    rumor_heard: bool = false,
    chest_ashwood: bool = false,
    chest_manor: bool = false,
    lifesteal: f32 = 0,
    xp_mult: f32 = 1,
    upgrade_count: u8 = 0,
    shrines_found: u8 = 0,
    verses: [VERSE_COUNT]bool = [_]bool{false} ** VERSE_COUNT,
    deaths: u16 = 0,
    play_time: f32 = 0,
    kills: u16 = 0,

    pub fn hasVerse(p: *const Progress, id: VerseId) bool {
        return p.verses[@intFromEnum(id)];
    }
    pub fn unlockVerse(p: *Progress, id: VerseId) bool {
        const i = @intFromEnum(id);
        if (p.verses[i]) return false;
        p.verses[i] = true;
        return true;
    }
    pub fn verseCount(p: *const Progress) u8 {
        var n: u8 = 0;
        for (p.verses) |b| {
            if (b) n += 1;
        }
        return n;
    }
};

pub const GameMode = enum(u8) {
    title,
    playing,
    dialogue,
    verse,
    pause,
    journal,
    upgrade,
    shop,
    dead,
    epilogue,
    season2,
    controls,
};

pub const Zone = struct {
    id: ZoneId = .estate,
    name: []const u8 = "",
    chapter: []const u8 = "",
    w: u16 = 32,
    h: u16 = 28,
    tiles: [MAX_TILES]Tile = [_]Tile{.grass} ** MAX_TILES,
    props: [MAX_PROPS]Prop = [_]Prop{.{}} ** MAX_PROPS,
    prop_count: u16 = 0,
    enemies: [MAX_ENEMIES]Enemy = [_]Enemy{.{}} ** MAX_ENEMIES,
    enemy_count: u16 = 0,
    npcs: [MAX_NPCS]Npc = [_]Npc{.{}} ** MAX_NPCS,
    npc_count: u8 = 0,
    interactables: [MAX_INTERACT]Interactable = [_]Interactable{.{}} ** MAX_INTERACT,
    interact_count: u8 = 0,
    triggers: [MAX_TRIGGERS]Trigger = [_]Trigger{.{}} ** MAX_TRIGGERS,
    trigger_count: u8 = 0,
    pickups: [MAX_PICKUPS]Pickup = [_]Pickup{.{}} ** MAX_PICKUPS,
    pickup_count: u8 = 0,
    ambient: Color = WHITE,
    ambient_alpha: u8 = 0,
    night: bool = false,
    music: MusicTrack = .none,
    spawn: Vec2 = .{ .x = 8, .y = 12 },
    weather: f32 = 0,
    fog: f32 = 0,
    glow_color: Color = .{ .r = 255, .g = 180, .b = 90, .a = 255 },
    boss_active: bool = false,

    pub fn tileAt(z: *const Zone, x: i32, y: i32) Tile {
        if (x < 0 or y < 0 or x >= z.w or y >= z.h) return .void;
        return z.tiles[@as(usize, @intCast(y)) * MAX_W + @as(usize, @intCast(x))];
    }
    pub fn setTile(z: *Zone, x: i32, y: i32, t: Tile) void {
        if (x < 0 or y < 0 or x >= z.w or y >= z.h) return;
        z.tiles[@as(usize, @intCast(y)) * MAX_W + @as(usize, @intCast(x))] = t;
    }
};

pub const SaveData = struct {
    valid: bool = false,
    stage: Stage = .prologue_wake,
    zone: ZoneId = .estate,
    checkpoint_zone: ZoneId = .estate,
    checkpoint_pos: Vec2 = .{},
    player: Player = .{},
    progress: Progress = .{},
};
