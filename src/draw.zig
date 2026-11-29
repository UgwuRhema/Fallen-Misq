const std = @import("std");
const core = @import("core.zig");
const iso = @import("iso.zig");
const rl = @import("rl.zig").c;

pub const FontKind = enum(u8) {
    serif_body,
    serif_small,
    serif_big,
    serif_title,
    sans,
    sans_big,
};

var g_fonts: [6]rl.Font = undefined;

pub fn getFont(kind: FontKind) rl.Font {
    return g_fonts[@intFromEnum(kind)];
}

pub const Art = struct {
    serif_body: rl.Font = undefined,
    serif_small: rl.Font = undefined,
    serif_big: rl.Font = undefined,
    serif_title: rl.Font = undefined,
    sans: rl.Font = undefined,
    sans_big: rl.Font = undefined,
    custom: [6]bool = [_]bool{false} ** 6,
    glow_tex: rl.Texture2D = undefined,
    vignette_tex: rl.Texture2D = undefined,

    pub fn init() Art {
        var a = Art{};
        a.serif_body = loadFont("/usr/share/fonts/dejavu/DejaVuSerif.ttf", 32, &a.custom[0]);
        a.serif_small = loadFont("/usr/share/fonts/dejavu/DejaVuSerif.ttf", 20, &a.custom[1]);
        a.serif_big = loadFont("/usr/share/fonts/dejavu/DejaVuSerif-Bold.ttf", 56, &a.custom[2]);
        a.serif_title = loadFont("/usr/share/fonts/dejavu/DejaVuSerif-Bold.ttf", 84, &a.custom[3]);
        a.sans = loadFont("/usr/share/fonts/dejavu/DejaVuSans.ttf", 24, &a.custom[4]);
        a.sans_big = loadFont("/usr/share/fonts/dejavu/DejaVuSans-Bold.ttf", 40, &a.custom[5]);
        g_fonts = [_]rl.Font{ a.serif_body, a.serif_small, a.serif_big, a.serif_title, a.sans, a.sans_big };
        a.glow_tex = makeGlowTexture();
        a.vignette_tex = makeVignetteTexture();
        return a;
    }

    pub fn deinit(self: *Art) void {
        const default_font = rl.GetFontDefault();
        const fonts = [_]rl.Font{ self.serif_body, self.serif_small, self.serif_big, self.serif_title, self.sans, self.sans_big };
        for (fonts, 0..) |f, i| {
            if (self.custom[i] and f.texture.id != default_font.texture.id) rl.UnloadFont(f);
        }
        rl.UnloadTexture(self.glow_tex);
        rl.UnloadTexture(self.vignette_tex);
    }

    pub fn font(self: *const Art, kind: FontKind) rl.Font {
        return switch (kind) {
            .serif_body => self.serif_body,
            .serif_small => self.serif_small,
            .serif_big => self.serif_big,
            .serif_title => self.serif_title,
            .sans => self.sans,
            .sans_big => self.sans_big,
        };
    }
};

fn loadFont(path: [:0]const u8, size: c_int, custom: *bool) rl.Font {
    // Load ASCII plus the typographic punctuation used by the story text.
    // Raylib's default glyph set is ASCII-only, which would render em dashes
    // and curly quotes as '?'.
    var codepoints: [160]c_int = undefined;
    var n: usize = 0;
    var cp: c_int = 32;
    while (cp < 127) : (cp += 1) {
        codepoints[n] = cp;
        n += 1;
    }
    const extras = [_]c_int{
        0x00a0, 0x00a7, 0x00b7, 0x00e9, 0x00e8, 0x00ea, 0x00f1,
        0x2011, 0x2013, 0x2014, 0x2018, 0x2019, 0x201a, 0x201c,
        0x201d, 0x201e, 0x2022, 0x2026, 0x2032, 0x2033, 0x20ac,
        0x2122, 0x2212, 0x2190, 0x2192, 0x2500, 0x25c6, 0x2665,
    };
    for (extras) |g| {
        codepoints[n] = g;
        n += 1;
    }
    const f = rl.LoadFontEx(path.ptr, size, &codepoints[0], @intCast(n));
    const default_font = rl.GetFontDefault();
    custom.* = f.texture.id != default_font.texture.id;
    if (custom.*) rl.SetTextureFilter(f.texture, rl.TEXTURE_FILTER_BILINEAR);
    return f;
}

fn makeGlowTexture() rl.Texture2D {
    const size = 256;
    const img = rl.GenImageColor(size, size, rl.BLANK);
    const data: [*]u8 = @ptrCast(img.data.?);
    var y: usize = 0;
    while (y < size) : (y += 1) {
        var x: usize = 0;
        while (x < size) : (x += 1) {
            const dx = (@as(f32, @floatFromInt(x)) - 128.0) / 128.0;
            const dy = (@as(f32, @floatFromInt(y)) - 128.0) / 128.0;
            const d = @min(@sqrt(dx * dx + dy * dy), 1.0);
            const alpha: u8 = @intFromFloat((1.0 - d) * (1.0 - d) * 255.0);
            const i = (y * size + x) * 4;
            data[i] = 255;
            data[i + 1] = 255;
            data[i + 2] = 255;
            data[i + 3] = alpha;
        }
    }
    const tex = rl.LoadTextureFromImage(img);
    rl.UnloadImage(img);
    rl.SetTextureFilter(tex, rl.TEXTURE_FILTER_BILINEAR);
    return tex;
}

fn makeVignetteTexture() rl.Texture2D {
    const size = 512;
    const img = rl.GenImageColor(size, size, rl.BLANK);
    const data: [*]u8 = @ptrCast(img.data.?);
    var y: usize = 0;
    while (y < size) : (y += 1) {
        var x: usize = 0;
        while (x < size) : (x += 1) {
            const dx = (@as(f32, @floatFromInt(x)) - 256.0) / 256.0;
            const dy = (@as(f32, @floatFromInt(y)) - 256.0) / 256.0;
            const d = @min(@sqrt(dx * dx + dy * dy) / 1.28, 1.0);
            const a = core.smoothstep((d - 0.48) / 0.52);
            const i = (y * size + x) * 4;
            data[i] = 0;
            data[i + 1] = 0;
            data[i + 2] = 0;
            data[i + 3] = @intFromFloat(a * 235.0);
        }
    }
    const tex = rl.LoadTextureFromImage(img);
    rl.UnloadImage(img);
    rl.SetTextureFilter(tex, rl.TEXTURE_FILTER_BILINEAR);
    return tex;
}

pub fn drawText(font: rl.Font, text: []const u8, x: f32, y: f32, size: f32, spacing: f32, color: core.Color) void {
    var buf: [2048]u8 = undefined;
    const n = @min(text.len, buf.len - 1);
    @memcpy(buf[0..n], text[0..n]);
    buf[n] = 0;
    const z: [:0]const u8 = buf[0..n :0];
    rl.DrawTextEx(font, z.ptr, .{ .x = x, .y = y }, size, spacing, color);
}

pub fn measure(font: rl.Font, text: []const u8, size: f32, spacing: f32) core.Vec2 {
    var buf: [2048]u8 = undefined;
    const n = @min(text.len, buf.len - 1);
    @memcpy(buf[0..n], text[0..n]);
    buf[n] = 0;
    const z: [:0]const u8 = buf[0..n :0];
    const m = rl.MeasureTextEx(font, z.ptr, size, spacing);
    return .{ .x = m.x, .y = m.y };
}

pub fn drawTextShadow(font: rl.Font, text: []const u8, x: f32, y: f32, size: f32, spacing: f32, color: core.Color, shadow: core.Color, offset: f32) void {
    drawText(font, text, x + offset, y + offset, size, spacing, shadow);
    drawText(font, text, x, y, size, spacing, color);
}

pub fn drawTextCentered(font: rl.Font, text: []const u8, center_x: f32, y: f32, size: f32, spacing: f32, color: core.Color) void {
    const w = measure(font, text, size, spacing).x;
    drawText(font, text, center_x - w * 0.5, y, size, spacing, color);
}

pub fn drawTextCenteredShadow(font: rl.Font, text: []const u8, center_x: f32, y: f32, size: f32, spacing: f32, color: core.Color, shadow: core.Color, offset: f32) void {
    const w = measure(font, text, size, spacing).x;
    drawTextShadow(font, text, center_x - w * 0.5, y, size, spacing, color, shadow, offset);
}

pub fn drawTextRight(font: rl.Font, text: []const u8, right_x: f32, y: f32, size: f32, spacing: f32, color: core.Color) void {
    const w = measure(font, text, size, spacing).x;
    drawText(font, text, right_x - w, y, size, spacing, color);
}

fn drawLineBuf(font: rl.Font, buf: []const u8, x: f32, y: f32, size: f32, spacing: f32, color: core.Color, center_x: f32, centered: bool) void {
    if (buf.len == 0) return;
    if (centered) {
        const w = measure(font, buf, size, spacing).x;
        drawText(font, buf, center_x - w * 0.5, y, size, spacing, color);
    } else {
        drawText(font, buf, x, y, size, spacing, color);
    }
}

pub fn drawWrapped(font: rl.Font, text: []const u8, x: f32, y: f32, size: f32, spacing: f32, max_w: f32, line_h: f32, color: core.Color, max_lines: usize, centered: bool, center_x: f32) void {
    var line: [1024]u8 = undefined;
    var line_len: usize = 0;
    var lines: usize = 0;
    var cy = y;
    var it = std.mem.tokenizeAny(u8, text, " \n\t");
    while (it.next()) |word| {
        const word_w = measure(font, word, size, spacing).x;
        var add_space = line_len > 0;
        if (line_len > 0) {
            const current_w = measure(font, line[0..line_len], size, spacing).x;
            const space_w = if (add_space) measure(font, " ", size, spacing).x else 0;
            if (current_w + space_w + word_w > max_w) {
                drawLineBuf(font, line[0..line_len], x, cy, size, spacing, color, center_x, centered);
                lines += 1;
                if (max_lines > 0 and lines >= max_lines) return;
                cy += line_h;
                line_len = 0;
                add_space = false;
            }
        }
        if (add_space and line_len + 1 < line.len) {
            line[line_len] = ' ';
            line_len += 1;
        }
        const copy_n = @min(word.len, line.len - line_len);
        @memcpy(line[line_len .. line_len + copy_n], word[0..copy_n]);
        line_len += copy_n;
    }
    if (line_len > 0) {
        drawLineBuf(font, line[0..line_len], x, cy, size, spacing, color, center_x, centered);
        lines += 1;
        cy += line_h;
    }
}

pub fn wrappedHeight(font: rl.Font, text: []const u8, size: f32, spacing: f32, max_w: f32, line_h: f32) f32 {
    var line_len: usize = 0;
    var lines: usize = 0;
    var it = std.mem.tokenizeAny(u8, text, " \n\t");
    while (it.next()) |word| {
        const word_w = measure(font, word, size, spacing).x;
        if (line_len > 0) {
            const current_w = measure(font, "x", size, spacing).x * @as(f32, @floatFromInt(line_len));
            if (current_w + word_w > max_w) {
                lines += 1;
                line_len = 0;
            }
        }
        line_len += word.len + 1;
    }
    if (line_len > 0) lines += 1;
    return @as(f32, @floatFromInt(lines)) * line_h;
}

pub fn rect(x: f32, y: f32, w: f32, h: f32) core.Rect {
    return .{ .x = x, .y = y, .w = w, .h = h };
}

pub fn panel(r: core.Rect, fill: core.Color, border: core.Color) void {
    const rec = rl.Rectangle{ .x = r.x + 5, .y = r.y + 6, .width = r.w, .height = r.h };
    rl.DrawRectangleRounded(rec, 0.08, 8, core.rgba(0, 0, 0, 120));
    const outer = rl.Rectangle{ .x = r.x, .y = r.y, .width = r.w, .height = r.h };
    rl.DrawRectangleRounded(outer, 0.08, 8, border);
    const inner = rl.Rectangle{ .x = r.x + 2, .y = r.y + 2, .width = r.w - 4, .height = r.h - 4 };
    rl.DrawRectangleRounded(inner, 0.08, 8, fill);
    const hi = rl.Rectangle{ .x = r.x + 8, .y = r.y + 8, .width = r.w - 16, .height = 1 };
    rl.DrawRectangleRec(hi, core.alpha(core.WHITE, 18));
}

pub fn panelOrnate(r: core.Rect, fill: core.Color, border: core.Color) void {
    panel(r, fill, border);
    const c = core.rgba(210, 176, 104, 180);
    const d: f32 = 18;
    const corners = [_]core.Vec2{ .{ .x = r.x + 8, .y = r.y + 8 }, .{ .x = r.x + r.w - 8, .y = r.y + 8 }, .{ .x = r.x + 8, .y = r.y + r.h - 8 }, .{ .x = r.x + r.w - 8, .y = r.y + r.h - 8 } };
    for (corners, 0..) |p, i| {
        const sx: f32 = if (i % 2 == 0) 1 else -1;
        const sy: f32 = if (i < 2) 1 else -1;
        rl.DrawLineEx(.{ .x = p.x, .y = p.y }, .{ .x = p.x + d * sx, .y = p.y }, 2, c);
        rl.DrawLineEx(.{ .x = p.x, .y = p.y }, .{ .x = p.x, .y = p.y + d * sy }, 2, c);
        rl.DrawCircleV(.{ .x = p.x, .y = p.y }, 2.5, c);
    }
}

pub fn bar(r: core.Rect, value: f32, max: f32, fill: core.Color, back: core.Color, border: core.Color) void {
    const rec = rl.Rectangle{ .x = r.x, .y = r.y, .width = r.w, .height = r.h };
    rl.DrawRectangleRounded(rec, 0.5, 6, border);
    const inner = rl.Rectangle{ .x = r.x + 2, .y = r.y + 2, .width = r.w - 4, .height = r.h - 4 };
    rl.DrawRectangleRounded(inner, 0.5, 6, back);
    if (max > 0) {
        const frac = core.clamp(value / max, 0, 1);
        if (frac > 0.001) {
            const f = rl.Rectangle{ .x = inner.x, .y = inner.y, .width = @max(inner.width * frac, 3), .height = inner.height };
            rl.DrawRectangleRounded(f, 0.5, 6, fill);
            const gloss = rl.Rectangle{ .x = inner.x + 3, .y = inner.y + 2, .width = @max(inner.width * frac - 6, 0), .height = @max(inner.height * 0.3, 1) };
            rl.DrawRectangleRounded(gloss, 0.5, 6, core.alpha(core.WHITE, 45));
        }
    }
}

pub fn glow(art: *const Art, center: core.Vec2, radius: f32, color: core.Color) void {
    const src = rl.Rectangle{ .x = 0, .y = 0, .width = @floatFromInt(art.glow_tex.width), .height = @floatFromInt(art.glow_tex.height) };
    const dst = rl.Rectangle{ .x = center.x - radius, .y = center.y - radius, .width = radius * 2, .height = radius * 2 };
    rl.DrawTexturePro(art.glow_tex, src, dst, .{ .x = 0, .y = 0 }, 0, color);
}

pub fn glowAdditive(art: *const Art, center: core.Vec2, radius: f32, color: core.Color) void {
    rl.BeginBlendMode(rl.BLEND_ADDITIVE);
    glow(art, center, radius, color);
    rl.EndBlendMode();
}

pub fn vignette(art: *const Art, alpha: u8) void {
    const src = rl.Rectangle{ .x = 0, .y = 0, .width = @floatFromInt(art.vignette_tex.width), .height = @floatFromInt(art.vignette_tex.height) };
    const dst = rl.Rectangle{ .x = 0, .y = 0, .width = core.VIRTUAL_W, .height = core.VIRTUAL_H };
    rl.DrawTexturePro(art.vignette_tex, src, dst, .{ .x = 0, .y = 0 }, 0, core.alpha(core.WHITE, alpha));
}

pub fn gradientV(x: f32, y: f32, w: f32, h: f32, top: core.Color, bottom: core.Color, steps: usize) void {
    const n = @max(steps, 2);
    var i: usize = 0;
    while (i < n) : (i += 1) {
        const t = @as(f32, @floatFromInt(i)) / @as(f32, @floatFromInt(n - 1));
        const c = core.mixColor(top, bottom, t);
        const yy = y + h * @as(f32, @floatFromInt(i)) / @as(f32, @floatFromInt(n));
        const hh = h / @as(f32, @floatFromInt(n)) + 1;
        rl.DrawRectangleRec(.{ .x = x, .y = yy, .width = w, .height = hh }, c);
    }
}

pub fn keyCap(text: []const u8, x: f32, y: f32, art: *const Art) void {
    const f = art.font(.sans);
    const m = measure(f, text, 16, 1);
    const w = @max(m.x + 14, 26);
    const r = core.Rect{ .x = x, .y = y, .w = w, .h = 22 };
    rl.DrawRectangleRounded(.{ .x = r.x, .y = r.y, .width = r.w, .height = r.h }, 0.25, 5, core.rgba(20, 22, 28, 230));
    rl.DrawRectangleRoundedLinesEx(.{ .x = r.x, .y = r.y, .width = r.w, .height = r.h }, 0.25, 5, 1.0, core.rgba(190, 166, 110, 180));
    drawTextCentered(f, text, x + w * 0.5, y + 3, 16, 1, core.rgba(225, 215, 190, 255));
}

pub fn lineWorld(a: core.Vec2, b: core.Vec2, z: f32, thick: f32, color: core.Color) void {
    const pa = iso.worldToIso(a, z);
    const pb = iso.worldToIso(b, z);
    rl.DrawLineEx(iso.toRl(pa), iso.toRl(pb), thick, color);
}

pub fn ringWorld(center: core.Vec2, z: f32, radius: f32, thick: f32, color: core.Color) void {
    const segments = 40;
    var prev = iso.worldToIso(.{ .x = center.x + radius, .y = center.y }, z);
    var i: usize = 1;
    while (i <= segments) : (i += 1) {
        const a = @as(f32, @floatFromInt(i)) / @as(f32, @floatFromInt(segments)) * std.math.tau;
        const p = iso.worldToIso(.{ .x = center.x + @cos(a) * radius, .y = center.y + @sin(a) * radius }, z);
        rl.DrawLineEx(iso.toRl(prev), iso.toRl(p), thick, color);
        prev = p;
    }
}

pub fn filledCircleWorld(center: core.Vec2, z: f32, radius: f32, color: core.Color) void {
    const s = iso.worldToIso(center, z);
    rl.DrawEllipse(@intFromFloat(s.x), @intFromFloat(s.y), radius * core.TILE_W * 0.7, radius * core.TILE_H * 0.7, color);
}
