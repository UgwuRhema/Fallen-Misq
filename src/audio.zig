const std = @import("std");
const core = @import("core.zig");
const rl = @import("rl.zig").c;

pub const MUSIC_COUNT = @typeInfo(core.MusicTrack).@"enum".fields.len;
pub const SFX_COUNT = @typeInfo(core.Sfx).@"enum".fields.len;

const SAMPLE_RATE: u32 = 44100;
const MUSIC_RATE: u32 = 22050;

const Chord = struct {
    root: i32,
    minor: bool,
};

const TrackDef = struct {
    bpm: f32,
    base: i32,
    chords: []const Chord,
    melody: []const i8,
    drums: bool,
    arp: bool,
    pad_gain: f32,
    lead_gain: f32,
    echo: f32,
    seed: u64,
};

const minor_triad = [_]i32{ 0, 3, 7, 12 };
const major_triad = [_]i32{ 0, 4, 7, 12 };

const title_def = TrackDef{
    .bpm = 66,
    .base = 57,
    .chords = &.{ .{ .root = 0, .minor = true }, .{ .root = -4, .minor = false }, .{ .root = 3, .minor = false }, .{ .root = -2, .minor = false } },
    .melody = &.{ 0, -1, 2, -1, 4, -1, 2, -1, 0, -1, -2, -1, 0, -1, -1, -1 },
    .drums = false,
    .arp = true,
    .pad_gain = 0.42,
    .lead_gain = 0.22,
    .echo = 0.30,
    .seed = 11,
};
const estate_def = TrackDef{
    .bpm = 72,
    .base = 50,
    .chords = &.{ .{ .root = 0, .minor = true }, .{ .root = -3, .minor = false }, .{ .root = 2, .minor = false }, .{ .root = -2, .minor = false } },
    .melody = &.{ 0, -1, 3, -1, 2, -1, 0, -1, -2, -1, 0, -1, -1, -1, 0, -1 },
    .drums = false,
    .arp = true,
    .pad_gain = 0.38,
    .lead_gain = 0.18,
    .echo = 0.28,
    .seed = 22,
};
const ashwood_def = TrackDef{
    .bpm = 88,
    .base = 52,
    .chords = &.{ .{ .root = 0, .minor = true }, .{ .root = 3, .minor = false }, .{ .root = -2, .minor = false }, .{ .root = 5, .minor = false } },
    .melody = &.{ 0, -1, 2, 4, -1, 3, 2, -1, 0, -1, 4, -1, 3, 2, -1, -1 },
    .drums = true,
    .arp = true,
    .pad_gain = 0.30,
    .lead_gain = 0.24,
    .echo = 0.24,
    .seed = 33,
};
const keep_def = TrackDef{
    .bpm = 76,
    .base = 48,
    .chords = &.{ .{ .root = 0, .minor = true }, .{ .root = -4, .minor = false }, .{ .root = 3, .minor = false }, .{ .root = -2, .minor = false } },
    .melody = &.{ 0, -1, -1, 3, -1, 2, -1, 1, 0, -1, -1, -2, -1, 0, -1, -1 },
    .drums = true,
    .arp = false,
    .pad_gain = 0.36,
    .lead_gain = 0.18,
    .echo = 0.34,
    .seed = 44,
};
const capital_def = TrackDef{
    .bpm = 92,
    .base = 55,
    .chords = &.{ .{ .root = 0, .minor = false }, .{ .root = 5, .minor = false }, .{ .root = -3, .minor = true }, .{ .root = -5, .minor = false } },
    .melody = &.{ 0, -1, 2, 4, -1, 5, 4, -1, 2, -1, 0, -1, 4, -1, 2, -1 },
    .drums = true,
    .arp = true,
    .pad_gain = 0.30,
    .lead_gain = 0.24,
    .echo = 0.22,
    .seed = 55,
};
const manor_def = TrackDef{
    .bpm = 68,
    .base = 54,
    .chords = &.{ .{ .root = 0, .minor = true }, .{ .root = -4, .minor = false }, .{ .root = -7, .minor = false }, .{ .root = 2, .minor = false } },
    .melody = &.{ 0, -1, 1, -1, 3, -1, 1, -1, -2, -1, 0, -1, -1, -1, -2, -1 },
    .drums = false,
    .arp = false,
    .pad_gain = 0.40,
    .lead_gain = 0.15,
    .echo = 0.40,
    .seed = 66,
};
const sanctum_def = TrackDef{
    .bpm = 80,
    .base = 46,
    .chords = &.{ .{ .root = 0, .minor = true }, .{ .root = 1, .minor = false }, .{ .root = -2, .minor = false }, .{ .root = -1, .minor = true } },
    .melody = &.{ 0, -1, -1, 2, -1, -1, 3, -1, 2, -1, 0, -1, -2, -1, -1, -1 },
    .drums = true,
    .arp = false,
    .pad_gain = 0.42,
    .lead_gain = 0.16,
    .echo = 0.38,
    .seed = 77,
};
const boss_def = TrackDef{
    .bpm = 126,
    .base = 52,
    .chords = &.{ .{ .root = 0, .minor = true }, .{ .root = 5, .minor = false }, .{ .root = 3, .minor = false }, .{ .root = -2, .minor = false } },
    .melody = &.{ 0, -1, 0, 2, 4, -1, 3, 2, 0, -1, 0, 4, 5, -1, 3, -1 },
    .drums = true,
    .arp = true,
    .pad_gain = 0.28,
    .lead_gain = 0.26,
    .echo = 0.20,
    .seed = 88,
};
const ending_def = TrackDef{
    .bpm = 84,
    .base = 55,
    .chords = &.{ .{ .root = 0, .minor = false }, .{ .root = -5, .minor = false }, .{ .root = -3, .minor = true }, .{ .root = -7, .minor = false } },
    .melody = &.{ 0, -1, 2, 4, -1, 5, -1, 4, 2, -1, 0, -1, 4, -1, 2, -1 },
    .drums = false,
    .arp = true,
    .pad_gain = 0.34,
    .lead_gain = 0.22,
    .echo = 0.28,
    .seed = 99,
};

fn trackDef(track: core.MusicTrack) TrackDef {
    return switch (track) {
        .title => title_def,
        .estate => estate_def,
        .ashwood => ashwood_def,
        .keep => keep_def,
        .capital => capital_def,
        .manor => manor_def,
        .sanctum => sanctum_def,
        .boss => boss_def,
        .ending => ending_def,
        .none => title_def,
    };
}

fn midiFreq(n: f32) f32 {
    return 440.0 * std.math.pow(f32, 2.0, (n - 69.0) / 12.0);
}

fn tri(phase: f32) f32 {
    const p = phase - @floor(phase);
    return 4.0 * @abs(p - 0.5) - 1.0;
}

fn sine(phase: f32) f32 {
    return @sin(phase * std.math.tau);
}

fn softClip(x: f32) f32 {
    return x / (1.0 + @abs(x) * 0.35);
}

fn addNote(buf: []f32, start: usize, dur_samples: usize, freq: f32, gain: f32, kind: u8) void {
    if (freq <= 0 or start >= buf.len) return;
    const end = @min(buf.len, start + dur_samples);
    const rate: f32 = MUSIC_RATE;
    var i = start;
    while (i < end) : (i += 1) {
        const t = @as(f32, @floatFromInt(i - start)) / rate;
        const total = @as(f32, @floatFromInt(dur_samples)) / rate;
        const attack = @min(t / 0.018, 1.0);
        const release = @min((total - t) / 0.08, 1.0);
        const env = attack * @max(release, 0);
        const phase = freq * t;
        const s = switch (kind) {
            0 => sine(phase),
            1 => tri(phase),
            2 => sine(phase) * 0.6 + tri(phase) * 0.4,
            else => sine(phase) * 0.5 + sine(phase * 2.003) * 0.25,
        };
        buf[i] += s * gain * env;
    }
}

fn addNoise(buf: []f32, start: usize, dur_samples: usize, gain: f32, rng: *core.Rng, low: bool) void {
    if (start >= buf.len) return;
    const end = @min(buf.len, start + dur_samples);
    const rate: f32 = MUSIC_RATE;
    var last: f32 = 0;
    var i = start;
    while (i < end) : (i += 1) {
        const t = @as(f32, @floatFromInt(i - start)) / rate;
        const total = @as(f32, @floatFromInt(dur_samples)) / rate;
        const env = @max(1.0 - t / total, 0);
        const n = rng.float() * 2.0 - 1.0;
        if (low) {
            last = last * 0.92 + n * 0.08;
            buf[i] += last * gain * env;
        } else {
            buf[i] += n * gain * env;
        }
    }
}

fn synthTrack(allocator: std.mem.Allocator, track: core.MusicTrack) ![]u8 {
    const def = trackDef(track);
    const beat = 60.0 / def.bpm;
    const bar = beat * 4.0;
    const bars: usize = 8;
    const total_sec = bar * @as(f32, @floatFromInt(bars));
    const n: usize = @intFromFloat(total_sec * @as(f32, @floatFromInt(MUSIC_RATE)));
    const buf = try allocator.alloc(f32, n);
    defer allocator.free(buf);
    @memset(buf, 0);

    var rng = core.Rng.init(def.seed);

    // Pads, bass and harmony.
    var bar_index: usize = 0;
    while (bar_index < bars) : (bar_index += 1) {
        const chord = def.chords[bar_index % def.chords.len];
        const chord_notes = if (chord.minor) &minor_triad else &major_triad;
        const bar_start: usize = @intFromFloat(@as(f32, @floatFromInt(bar_index)) * bar * @as(f32, @floatFromInt(MUSIC_RATE)));
        const bar_len: usize = @intFromFloat(bar * @as(f32, @floatFromInt(MUSIC_RATE)));

        var tone: usize = 0;
        while (tone < 4) : (tone += 1) {
            const note = def.base + chord.root + chord_notes[tone] + 12;
            const freq = midiFreq(@floatFromInt(note));
            addNote(buf, bar_start, bar_len, freq, def.pad_gain * 0.16, 2);
            addNote(buf, bar_start + 17, bar_len, freq * 1.003, def.pad_gain * 0.09, 0);
        }

        // Bass: root on beats 1 and 3.
        var b: usize = 0;
        while (b < 2) : (b += 1) {
            const bs: usize = bar_start + @as(usize, @intFromFloat(@as(f32, @floatFromInt(b)) * 2.0 * beat * @as(f32, @floatFromInt(MUSIC_RATE))));
            const blen: usize = @intFromFloat(beat * 1.35 * @as(f32, @floatFromInt(MUSIC_RATE)));
            const freq = midiFreq(@floatFromInt(def.base + chord.root - 12));
            addNote(buf, bs, blen, freq, 0.20, 2);
        }

        if (def.arp) {
            var step: usize = 0;
            while (step < 8) : (step += 1) {
                const ss: usize = bar_start + @as(usize, @intFromFloat(@as(f32, @floatFromInt(step)) * 0.5 * beat * @as(f32, @floatFromInt(MUSIC_RATE))));
                const note = def.base + chord.root + chord_notes[step % 4] + 24;
                const freq = midiFreq(@floatFromInt(note));
                addNote(buf, ss, @intFromFloat(beat * 0.42 * @as(f32, @floatFromInt(MUSIC_RATE))), freq, 0.065, 1);
            }
        }

        // Melody, one bar of sixteenths, transposed to the chord.
        var step: usize = 0;
        while (step < 16) : (step += 1) {
            const m = def.melody[step];
            if (m < 0) continue;
            const ss: usize = bar_start + @as(usize, @intFromFloat(@as(f32, @floatFromInt(step)) * 0.25 * beat * @as(f32, @floatFromInt(MUSIC_RATE))));
            const note = def.base + chord.root + @as(i32, m) + 24;
            const freq = midiFreq(@floatFromInt(note));
            addNote(buf, ss, @intFromFloat(beat * 0.72 * @as(f32, @floatFromInt(MUSIC_RATE))), freq, def.lead_gain * 0.34, 3);
        }

        if (def.drums) {
            // Kick on 1 and 3, snare on 2 and 4, hats on eighths.
            var beat_i: usize = 0;
            while (beat_i < 4) : (beat_i += 1) {
                const bs: usize = bar_start + @as(usize, @intFromFloat(@as(f32, @floatFromInt(beat_i)) * beat * @as(f32, @floatFromInt(MUSIC_RATE))));
                if (beat_i == 0 or beat_i == 2) {
                    const klen: usize = @intFromFloat(0.16 * @as(f32, @floatFromInt(MUSIC_RATE)));
                    addNoise(buf, bs, klen, 0.14, &rng, true);
                    addNote(buf, bs, klen, 52.0, 0.20, 0);
                } else {
                    const slen: usize = @intFromFloat(0.12 * @as(f32, @floatFromInt(MUSIC_RATE)));
                    addNoise(buf, bs, slen, 0.075, &rng, false);
                }
                const hlen: usize = @intFromFloat(0.035 * @as(f32, @floatFromInt(MUSIC_RATE)));
                addNoise(buf, bs, hlen, 0.032, &rng, false);
                addNoise(buf, bs + @as(usize, @intFromFloat(beat * 0.5 * @as(f32, @floatFromInt(MUSIC_RATE)))), hlen, 0.024, &rng, false);
            }
        }
    }

    // Echo.
    if (def.echo > 0) {
        const delay: usize = @intFromFloat(0.31 * @as(f32, @floatFromInt(MUSIC_RATE)));
        var i = delay;
        while (i < n) : (i += 1) {
            buf[i] += buf[i - delay] * def.echo * 0.34;
        }
    }

    // Normalize and fade the loop edges.
    var peak: f32 = 0.0001;
    for (buf) |s| peak = @max(peak, @abs(s));
    const scale = 0.66 / peak;
    const fade: usize = @intFromFloat(0.035 * @as(f32, @floatFromInt(MUSIC_RATE)));
    for (buf, 0..) |*s, i| {
        var v = s.* * scale;
        if (i < fade) v *= @as(f32, @floatFromInt(i)) / @as(f32, @floatFromInt(fade));
        if (i + fade >= n) v *= @as(f32, @floatFromInt(n - i)) / @as(f32, @floatFromInt(fade));
        s.* = softClip(v);
    }
    return try wavFromSamples(allocator, buf, MUSIC_RATE);
}

fn wavFromSamples(allocator: std.mem.Allocator, samples: []const f32, sample_rate: u32) ![]u8 {
    const data_len = samples.len * 2;
    const total = 44 + data_len;
    const out = try allocator.alloc(u8, total);
    writeU32(out, 0, 0x46464952); // RIFF
    writeU32(out, 4, @intCast(36 + data_len));
    writeU32(out, 8, 0x45564157); // WAVE
    writeU32(out, 12, 0x20746d66); // fmt
    writeU32(out, 16, 16);
    writeU16(out, 20, 1);
    writeU16(out, 22, 1);
    writeU32(out, 24, sample_rate);
    writeU32(out, 28, sample_rate * 2);
    writeU16(out, 32, 2);
    writeU16(out, 34, 16);
    writeU32(out, 36, 0x61746164); // data
    writeU32(out, 40, @intCast(data_len));
    var i: usize = 0;
    while (i < samples.len) : (i += 1) {
        const v = core.clamp(samples[i], -1, 1);
        const s: i16 = @intFromFloat(v * 32767.0);
        out[44 + i * 2] = @truncate(@as(u16, @bitCast(s)));
        out[44 + i * 2 + 1] = @truncate(@as(u16, @bitCast(s)) >> 8);
    }
    return out;
}

fn writeU32(buf: []u8, off: usize, v: u32) void {
    buf[off] = @truncate(v);
    buf[off + 1] = @truncate(v >> 8);
    buf[off + 2] = @truncate(v >> 16);
    buf[off + 3] = @truncate(v >> 24);
}
fn writeU16(buf: []u8, off: usize, v: u16) void {
    buf[off] = @truncate(v);
    buf[off + 1] = @truncate(v >> 8);
}

fn makeSfx(allocator: std.mem.Allocator, kind: core.Sfx) ![]u8 {
    var dur: f32 = 0.2;
    switch (kind) {
        .swing, .dash => dur = 0.18,
        .hit, .block => dur = 0.12,
        .hurt => dur = 0.28,
        .die => dur = 0.65,
        .pickup, .coin => dur = 0.22,
        .heal, .pray, .verse, .level => dur = 0.9,
        .ui => dur = 0.06,
        .door => dur = 0.55,
        .boss_roar => dur = 1.2,
        .arrow => dur = 0.16,
        .explosion => dur = 0.55,
        .footstep => dur = 0.08,
    }
    const n: usize = @intFromFloat(dur * @as(f32, @floatFromInt(SAMPLE_RATE)));
    const buf = try allocator.alloc(f32, n);
    defer allocator.free(buf);
    @memset(buf, 0);
    var rng = core.Rng.init(0xabc123 + @as(u64, @intFromEnum(kind)) * 991);
    var i: usize = 0;
    while (i < n) : (i += 1) {
        const t = @as(f32, @floatFromInt(i)) / @as(f32, @floatFromInt(SAMPLE_RATE));
        const norm = t / dur;
        const env = @max(1.0 - norm, 0);
        var s: f32 = 0;
        switch (kind) {
            .swing, .dash => {
                const sweep = 180.0 + 900.0 * (1.0 - norm) * (1.0 - norm);
                s = sine(t * sweep) * env * env * 0.16 + (rng.float() * 2 - 1) * env * 0.08;
            },
            .hit => {
                s = sine(t * (80.0 + 40.0 * (1.0 - norm))) * env * 0.5 + (rng.float() * 2 - 1) * env * 0.18;
            },
            .block => {
                s = sine(t * 1800.0) * env * 0.25 + (rng.float() * 2 - 1) * env * 0.12;
            },
            .hurt => {
                s = sine(t * (260.0 - 120.0 * norm)) * env * 0.32 + tri(t * 130.0) * env * 0.10;
            },
            .die => {
                s = sine(t * (180.0 - 120.0 * norm)) * env * 0.34 + (rng.float() * 2 - 1) * env * 0.06;
            },
            .pickup => {
                const f: f32 = if (norm < 0.5) 660.0 else 880.0;
                s = sine(t * f) * env * 0.25;
            },
            .coin => {
                s = sine(t * 1320.0) * env * 0.20 + sine(t * 1760.0) * env * 0.10;
            },
            .heal, .pray, .verse, .level => {
                const base: f32 = switch (kind) {
                    .heal => 392.0,
                    .pray => 261.63,
                    .verse => 523.25,
                    .level => 523.25,
                    else => 440.0,
                };
                const arp: f32 = if (kind == .level) (1.0 + @floor(norm * 4.0) * 0.18) else 1.0;
                s = sine(t * base * arp) * env * 0.16 + sine(t * base * 1.5 * arp) * env * 0.10 + sine(t * base * 2.0 * arp) * env * 0.06;
            },
            .ui => {
                s = sine(t * 880.0) * env * 0.18;
            },
            .door => {
                s = (rng.float() * 2 - 1) * env * 0.16 + sine(t * (90.0 + 40.0 * norm)) * env * 0.18;
            },
            .boss_roar => {
                s = sine(t * (70.0 - 20.0 * norm)) * env * 0.42 + (rng.float() * 2 - 1) * env * 0.20 + sine(t * 110.0) * env * 0.18;
            },
            .arrow => {
                s = (rng.float() * 2 - 1) * env * 0.16 + sine(t * (900.0 - 500.0 * norm)) * env * 0.12;
            },
            .explosion => {
                const low = rng.float() * 2 - 1;
                s = low * env * 0.36 + sine(t * (60.0 - 30.0 * norm)) * env * 0.30;
            },
            .footstep => {
                s = (rng.float() * 2 - 1) * env * 0.08 + sine(t * 120.0) * env * 0.10;
            },
        }
        buf[i] = softClip(s);
    }
    return try wavFromSamples(allocator, buf, SAMPLE_RATE);
}

pub const Audio = struct {
    ready: bool = false,
    allocator: std.mem.Allocator,
    sfx: [SFX_COUNT]rl.Sound = undefined,
    music: [MUSIC_COUNT]?rl.Sound = [_]?rl.Sound{null} ** MUSIC_COUNT,
    current: core.MusicTrack = .none,
    music_volume: f32 = 0.34,
    target_volume: f32 = 0.34,
    sfx_volume: f32 = 0.70,
    ducked: bool = false,

    pub fn init(allocator: std.mem.Allocator) Audio {
        var a = Audio{ .allocator = allocator };
        for (&a.sfx) |*s| s.* = std.mem.zeroes(rl.Sound);
        rl.InitAudioDevice();
        if (!rl.IsAudioDeviceReady()) {
            std.debug.print("audio device unavailable; continuing silently\n", .{});
            return a;
        }
        a.ready = true;
        var i: usize = 0;
        while (i < SFX_COUNT) : (i += 1) {
            const kind: core.Sfx = @enumFromInt(i);
            const wav = makeSfx(allocator, kind) catch continue;
            defer allocator.free(wav);
            const wave = rl.LoadWaveFromMemory(".wav", wav.ptr, @intCast(wav.len));
            if (wave.data == null) continue;
            a.sfx[i] = rl.LoadSoundFromWave(wave);
            rl.UnloadWave(wave);
            rl.SetSoundVolume(a.sfx[i], a.sfx_volume);
        }
        i = 1;
        while (i < MUSIC_COUNT) : (i += 1) {
            const track: core.MusicTrack = @enumFromInt(i);
            const wav = synthTrack(allocator, track) catch |err| {
                std.debug.print("music {s} failed: {}\n", .{ @tagName(track), err });
                continue;
            };
            defer allocator.free(wav);
            const wave = rl.LoadWaveFromMemory(".wav", wav.ptr, @intCast(wav.len));
            if (wave.data == null) continue;
            const snd = rl.LoadSoundFromWave(wave);
            rl.UnloadWave(wave);
            rl.SetSoundVolume(snd, a.music_volume);
            a.music[i] = snd;
        }
        return a;
    }

    pub fn deinit(self: *Audio) void {
        if (!self.ready) return;
        var i: usize = 0;
        while (i < SFX_COUNT) : (i += 1) {
            rl.UnloadSound(self.sfx[i]);
        }
        i = 0;
        while (i < MUSIC_COUNT) : (i += 1) {
            if (self.music[i]) |snd| rl.UnloadSound(snd);
        }
        rl.CloseAudioDevice();
    }

    pub fn playSfx(self: *Audio, kind: core.Sfx) void {
        if (!self.ready) return;
        rl.PlaySound(self.sfx[@intFromEnum(kind)]);
    }

    pub fn playSfxPitch(self: *Audio, kind: core.Sfx, pitch: f32, volume: f32) void {
        if (!self.ready) return;
        const idx = @intFromEnum(kind);
        rl.SetSoundPitch(self.sfx[idx], pitch);
        rl.SetSoundVolume(self.sfx[idx], volume);
        rl.PlaySound(self.sfx[idx]);
        rl.SetSoundPitch(self.sfx[idx], 1.0);
        rl.SetSoundVolume(self.sfx[idx], self.sfx_volume);
    }

    pub fn setMusic(self: *Audio, track: core.MusicTrack) void {
        if (!self.ready or track == self.current) return;
        if (self.current != .none) {
            if (self.music[@intFromEnum(self.current)]) |snd| rl.StopSound(snd);
        }
        self.current = track;
        if (track == .none) return;
        if (self.music[@intFromEnum(track)]) |snd| {
            rl.SetSoundVolume(snd, self.music_volume);
            rl.PlaySound(snd);
        }
    }

    pub fn setDucked(self: *Audio, ducked: bool) void {
        self.ducked = ducked;
        self.target_volume = if (ducked) 0.13 else 0.34;
    }

    pub fn update(self: *Audio, dt: f32) void {
        if (!self.ready) return;
        self.music_volume = core.approach(self.music_volume, self.target_volume, dt * 0.6);
        if (self.current != .none) {
            if (self.music[@intFromEnum(self.current)]) |snd| {
                rl.SetSoundVolume(snd, self.music_volume);
                if (!rl.IsSoundPlaying(snd)) rl.PlaySound(snd);
            }
        }
    }
};
