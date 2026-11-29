const std = @import("std");

pub const NUM_OF_TRACKS = 4;
pub const NUM_STEPS = 16;

pub const Sound = enum {
    kick,
    snare,
    hihat,
    clap,

    const Self = @This();

    pub fn label(self: Self) []const u8 {
        return switch (self) {
            .kick => "KICK",
            .snare => "SNARE",
            .hihat => "HIHAT",
            .clap => "CLAP",
        };
    }

    pub fn symbol(self: Self) u8 {
        return switch (self) {
            .kick => 'K',
            .snare => 'S',
            .hihat => 'H',
            .clap => 'C',
        };
    }
};

pub const tracks: [NUM_OF_TRACKS]Sound = .{ .kick, .clap, .hihat, .snare };

pub const Sequencer = struct {
    grid: [NUM_OF_TRACKS][NUM_STEPS]bool = @splat(@splat(false)),
    position: u32 = 0,
    playing: bool = false,
    bpm: u32 = 120,

    pub fn toggle(self: *Sequencer, track: usize, step: usize) void {
        if (track >= NUM_OF_TRACKS or step >= NUM_STEPS) return;
        self.grid[track][step] = !self.grid[track][step];
    }

    pub fn advance(self: *Sequencer) void {
        self.position = (self.position + 1) % NUM_STEPS;
    }

    pub fn activeOnStep(self: Sequencer, step: u32) [NUM_OF_TRACKS]bool {
        var result: [NUM_OF_TRACKS]bool = @splat(false);
        for (0..NUM_OF_TRACKS) |t| {
            result[t] = self.grid[t][step];
        }

        return result;
    }

    pub fn currentActive(self: Sequencer) [NUM_OF_TRACKS]bool {
        return self.activeOnStep(self.position);
    }

    pub fn clear(self: *Sequencer) void {
        for (0..NUM_OF_TRACKS) |t| {
            for (0..NUM_STEPS) |s| {
                self.grid[t][s] = false;
            }
        }

        self.position = 0;
        return;
    }

    pub fn loadPreset(self: *Sequencer) void {
        self.clear();
        // Classic four-on-the-floor kick
        self.grid[0][0] = false;
        self.grid[0][4] = false;
        self.grid[0][8] = true;
        self.grid[0][12] = true;
        // Snare on 2 and 4
        self.grid[1][4] = true;
        self.grid[1][12] = true;
        // Hihat on every other step
        var i: usize = 0;
        while (i < NUM_STEPS) : (i += 2) {
            self.grid[2][i] = true;
        }
        // Clap accents
        self.grid[3][4] = true;
        self.grid[3][12] = true;
    }

    pub fn stepDelayMs(self: Sequencer) u64 {
        // BPM to milliseconds per step (16th notes: 4 steps per beat)
        return @as(u64, 60_000) / @as(u64, self.bpm) / 4;
    }
};
