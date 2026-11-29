const std = @import("std");

const display = @import("display.zig");
const seq = @import("sequencer.zig");
const storage = @import("storage.zig");

pub fn main(init: std.process.Init) !void {
    var gpa = std.heap.SafeAllocator.init(init.gpa, .{});
    defer {
        const leaks = gpa.deinit();
        std.debug.print("Leaks - {d}", .{leaks});
    }

    const allocator = gpa.allocator();

    var sequencer = seq.Sequencer{};
    sequencer.loadPreset();

    var cursor_track: usize = 0;
    var cursor_step: usize = 0;

    const original_termios = try enableRawMode();
    defer disableRawMode(original_termios);

    var running = true;
    while (running) {
        display.render(sequencer, cursor_track, cursor_step);

        var buf: [3]u8 = undefined;
        const n = try std.Io.File.stdin().readStreaming(init.io, &.{&buf});

        if (n == 0) continue;

        if (n == 1) {
            switch (buf[0]) {
                'q' => running = false,
                ' ' => sequencer.toggle(cursor_track, cursor_step),
                'p' => {
                    sequencer.playing = !sequencer.playing;
                    if (sequencer.playing) sequencer.position = 0;
                },
                'n' => {
                    sequencer.advance();
                    display.printStep(sequencer);
                },
                '+', '=' => {
                    if (sequencer.bpm < 300) sequencer.bpm += 5;
                },
                '-' => {
                    if (sequencer.bpm > 40) sequencer.bpm -= 5;
                },
                'l' => sequencer.loadPreset(),
                'c' => sequencer.clear(),
                'w' => {
                    storage.save(init.io, sequencer, "pattern.seq") catch |err| {
                        std.debug.print("Save failed: {}\n", .{err});
                    };
                },
                'r' => {
                    storage.load(init.io, &sequencer, allocator, "pattern.seq") catch |err| {
                        std.debug.print("Load failed: {}\n", .{err});
                    };
                },
                else => {},
            }
        } else if (n == 3 and buf[0] == 27 and buf[1] == '[') {
            // Arrow key escape sequences
            switch (buf[2]) {
                'A' => { // Up
                    if (cursor_track > 0) cursor_track -= 1;
                },
                'B' => { // Down
                    if (cursor_track < seq.NUM_OF_TRACKS - 1) cursor_track += 1;
                },
                'C' => { // Right
                    if (cursor_step < seq.NUM_STEPS - 1) cursor_step += 1;
                },
                'D' => { // Left
                    if (cursor_step > 0) cursor_step -= 1;
                },
                else => {},
            }
        }
    }

    std.debug.print("\x1b[2J\x1b[H", .{});
    std.debug.print("Sequencer closed.\n", .{});
}

fn enableRawMode() !std.posix.termios {
    const fd = std.Io.File.stdin().handle;
    const orig = try std.posix.tcgetattr(fd);
    var raw = orig;
    raw.lflag.ECHO = false;
    raw.lflag.ICANON = false;
    raw.lflag.ISIG = false;
    raw.cc[@backingInt(std.posix.V.MIN)] = 1;
    raw.cc[@backingInt(std.posix.V.TIME)] = 0;
    try std.posix.tcsetattr(fd, .FLUSH, raw);
    return orig;
}

fn disableRawMode(orig: std.posix.termios) void {
    std.posix.tcsetattr(std.Io.File.stdin().handle, .FLUSH, orig) catch {};
}
