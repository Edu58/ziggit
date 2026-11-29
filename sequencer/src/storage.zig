const std = @import("std");

const seq = @import("sequencer.zig");

pub fn save(io: std.Io, s: seq.Sequencer, path: []const u8) !void {
    const file = try std.Io.Dir.cwd().createFile(io, path, .{});
    defer file.close(io);

    var buf: [1024]u8 = undefined;

    var writer = file.writer(io, &buf);
    var w = &writer.interface;

    try w.print("STEPSEQ v1\n", .{});
    try w.print("bpm {d}\n", .{s.bpm});
    try w.print("tracks {d}\n", .{seq.NUM_OF_TRACKS});
    try w.print("steps {d}\n", .{seq.NUM_STEPS});

    for (0..seq.NUM_OF_TRACKS) |t| {
        try w.print("track {c} ", .{seq.tracks[t].symbol()});
        for (0..seq.NUM_STEPS) |step| {
            try w.print("{c}", .{if (s.grid[t][step]) @as(u8, 'X') else @as(u8, '.')});
        }
        try w.print("\n", .{});
    }

    try w.flush();
}

pub fn load(io: std.Io, s: *seq.Sequencer, allocator: std.mem.Allocator, path: []const u8) !void {
    const content = try std.Io.Dir.cwd().readFileAlloc(io, path, allocator, .limited(64 * 1024));
    defer allocator.free(content);

    var lines = std.mem.splitScalar(u8, content, '\n');

    // Check header
    const header = lines.next() orelse return error.InvalidFormat;
    if (!std.mem.eql(u8, header, "STEPSEQ v1")) return error.InvalidFormat;

    // Parse metadata
    while (lines.next()) |line| {
        if (line.len == 0) continue;

        if (std.mem.startsWith(u8, line, "bpm ")) {
            const bpm_str = line[4..];
            s.bpm = std.fmt.parseInt(u32, bpm_str, 10) catch continue;
        } else if (std.mem.startsWith(u8, line, "track ")) {
            if (line.len < 8) continue;
            const sym = line[6];
            const pattern = line[8..];

            // Find which track this symbol belongs to
            var track_idx: ?usize = null;
            for (0..seq.NUM_OF_TRACKS) |t| {
                if (seq.tracks[t].symbol() == sym) {
                    track_idx = t;
                    break;
                }
            }

            if (track_idx) |t| {
                const len = @min(pattern.len, seq.NUM_STEPS);
                for (0..len) |step| {
                    s.grid[t][step] = (pattern[step] == 'X');
                }
            }
        }
    }
}
