const std = @import("std");

const Logger = struct {
    ptr: *anyopaque,
    vtable: *const VTable,

    const VTable = struct {
        log: *const fn (*anyopaque, []const u8) void,
        flush: *const fn (*anyopaque) void,
    };

    pub fn log(self: *Logger, msg: []const u8) void {
        self.vtable.log(self.ptr, msg);
    }

    pub fn flush(self: *Logger) void {
        self.vtable.flush(self.ptr);
    }
};

const StdoutLogger = struct {
    prefix: []const u8,

    const vtable = Logger.VTable{
        .log = &logImpl,
        .flush = &flushImpl,
    };

    pub fn logger(self: *StdoutLogger) Logger {
        return .{ .ptr = self, .vtable = &vtable };
    }

    pub fn logImpl(ptr: *anyopaque, msg: []const u8) void {
        const self: *StdoutLogger = @ptrCast(@alignCast(ptr));
        std.debug.print("[{s}] {s}\n", .{ self.prefix, msg });
    }

    pub fn flushImpl(_: *anyopaque) void {}
};

const BufferLogger = struct {
    buffer: std.ArrayList(u8),
    allocator: std.mem.Allocator,

    const vtable = Logger.VTable{
        .log = &logImpl,
        .flush = &flushImpl,
    };

    pub fn init(allocator: std.mem.Allocator, buffer: std.ArrayList(u8)) BufferLogger {
        return .{ .buffer = buffer, .allocator = allocator };
    }

    pub fn logger(self: *BufferLogger) Logger {
        return .{ .ptr = self, .vtable = &vtable };
    }

    // Can use @memcpy to avoid using the allocator
    pub fn logImpl(ptr: *anyopaque, msg: []const u8) void {
        const self: *BufferLogger = @ptrCast(@alignCast(ptr));
        self.buffer.appendSlice(self.allocator, msg) catch {};
        self.buffer.appendSlice(self.allocator, msg) catch {};
    }

    pub fn flushImpl(ptr: *anyopaque) void {
        const self: *BufferLogger = @ptrCast(@alignCast(ptr));
        std.debug.print("flushing buffer:\n{s}\n", .{self.buffer.items});
        self.buffer.clearRetainingCapacity();
    }

    pub fn deinit(self: *BufferLogger) void {
        self.buffer.deinit(self.allocator);
    }
};

pub fn main(init: std.process.Init) void {
    const buffer: std.ArrayList(u8) = .empty;

    var buf_logger = BufferLogger.init(init.gpa, buffer);
    defer buf_logger.deinit();
    var buffer_logger = buf_logger.logger();

    buffer_logger.log("First buf log\n");
    buffer_logger.log("Second buf log\n");
    buffer_logger.flush();

    var std_logger = StdoutLogger{ .prefix = "MAIN" };
    var stdlogger = std_logger.logger();
    stdlogger.log("First std log\n");
    stdlogger.log("Second std log\n");
}
