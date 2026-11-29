const std = @import("std");

const seq = @import("sequencer.zig");

const ESC = "\x1b[";

pub fn render(s: seq.Sequencer, cursor_track: usize, cursor_step: usize) void {
    std.debug.print("{s}2J{s}H", .{ ESC, ESC }); // clear screen, cursor home
    std.debug.print("=== STEP SEQUENCER === BPM: {d}  {s}\n\n", .{
        s.bpm,
        if (s.playing) "[PLAYING]" else "[STOPPED]",
    });

    // Header row with step numbers
    std.debug.print("       ", .{});
    for (0..seq.NUM_STEPS) |step| {
        if (step == s.position and s.playing) {
            std.debug.print("{s}43m{d:>2} {s}0m", .{ ESC, step + 1, ESC }); // yellow bg
        } else {
            std.debug.print("{d:>2} ", .{step + 1});
        }
    }
    std.debug.print("\n", .{});

    // Track rows
    for (0..seq.NUM_OF_TRACKS) |t| {
        const sound = seq.tracks[t];
        std.debug.print("{s}  ", .{sound.label()});

        for (0..seq.NUM_STEPS) |step| {
            const active = s.grid[t][step];
            const is_cursor = (t == cursor_track and step == cursor_step);
            const is_playhead = (step == s.position and s.playing);

            if (is_cursor) {
                // Cursor position -- bright white background
                if (active) {
                    std.debug.print("{s}97;42m {c} {s}0m", .{ ESC, sound.symbol(), ESC });
                } else {
                    std.debug.print("{s}97;47m . {s}0m", .{ ESC, ESC });
                }
            } else if (active) {
                if (is_playhead) {
                    std.debug.print("{s}1;33m [{c}]{s}0m", .{ ESC, sound.symbol(), ESC });
                } else {
                    std.debug.print("{s}32m [{c}]{s}0m", .{ ESC, sound.symbol(), ESC });
                }
            } else {
                if (is_playhead) {
                    std.debug.print("{s}90m . {s}0m", .{ ESC, ESC });
                } else {
                    std.debug.print(" . ", .{});
                }
            }
        }
        std.debug.print("\n", .{});
    }

    // Now-playing indicator
    std.debug.print("\n  Now: ", .{});
    const active = s.currentActive();
    var any = false;
    for (0..seq.NUM_OF_TRACKS) |t| {
        if (active[t]) {
            if (any) std.debug.print(" + ", .{});
            std.debug.print("{s}1m{s}{s}0m", .{ ESC, seq.tracks[t].label(), ESC });
            any = true;
        }
    }
    if (!any) std.debug.print("---", .{});
    std.debug.print("\n", .{});

    // Controls
    std.debug.print("\n  [arrows] move  [space] toggle  [p] play/stop  [+/-] BPM\n", .{});
    std.debug.print("  [l] load preset  [c] clear  [w] save  [r] load  [q] quit\n", .{});
}

pub fn printStep(s: seq.Sequencer) void {
    const active = s.currentActive();
    std.debug.print("  Step {d:>2}: ", .{s.position + 1});
    var any = false;
    for (0..seq.NUM_OF_TRACKS) |t| {
        if (active[t]) {
            if (any) std.debug.print(" + ", .{});
            std.debug.print("{s}", .{seq.tracks[t].label()});
            any = true;
        }
    }
    if (!any) std.debug.print("---", .{});
    std.debug.print("\n", .{});
}
