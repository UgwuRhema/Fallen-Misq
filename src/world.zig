const core = @import("core.zig");
const zones_a = @import("zones_a.zig");
const zones_b = @import("zones_b.zig");

pub fn build(zone: *core.Zone, id: core.ZoneId, progress: *const core.Progress) void {
    switch (id) {
        .estate => zones_a.buildEstate(zone, progress),
        .ashwood => zones_a.buildAshwood(zone, progress),
        .keep => zones_b.buildKeep(zone, progress),
        .capital => zones_b.buildCapital(zone, progress),
        .manor => zones_b.buildManor(zone, progress),
        .sanctum => zones_b.buildSanctum(zone, progress),
    }
}

pub fn displayName(id: core.ZoneId) []const u8 {
    return switch (id) {
        .estate => "Vane's Hold",
        .ashwood => "The Ashwood",
        .keep => "Vane's Keep",
        .capital => "Lorn, the Gilded City",
        .manor => "Morvane Manor",
        .sanctum => "The Sanctum Below",
    };
}

pub fn music(id: core.ZoneId) core.MusicTrack {
    return switch (id) {
        .estate => .estate,
        .ashwood => .ashwood,
        .keep => .keep,
        .capital => .capital,
        .manor => .manor,
        .sanctum => .sanctum,
    };
}
