const std = @import("std");

fn parseNumber(text: []const u8) ?f64 {
    const body = std.mem.trimStart(u8, text, "+-");
    if (body.len == 0 or std.mem.count(u8, body, ".") > 1) return null;
    for (body) |ch| if (ch != '.' and (ch < '0' or ch > '9')) return null;
    const value = std.fmt.parseFloat(f64, text) catch return null;
    return if (std.math.isFinite(value)) value else null;
}

fn calculate(a: f64, op: []const u8, b: f64) ?f64 {
    const value: f64 = switch (if (op.len == 1) op[0] else return null) {
        '+' => a + b,
        '-' => a - b,
        '*' => a * b,
        '/' => if (b == 0) return null else a / b,
        '^' => if (a < 0 and @floor(b) != b) return null else std.math.pow(f64, a, b),
        else => return null,
    };
    return if (std.math.isFinite(value)) value else null;
}

pub fn main(init: std.process.Init) !void {
    var in_buffer: [1024]u8 = undefined;
    var reader = std.Io.File.stdin().readerStreaming(init.io, &in_buffer);
    const input: []const u8 = reader.interface.allocRemaining(init.gpa, .limited(4096)) catch "";
    var tokens: [4][]const u8 = undefined;
    var count: usize = 0;
    var it = std.mem.tokenizeAny(u8, input, " \t\r\n");
    while (it.next()) |token| {
        if (count < tokens.len) tokens[count] = token;
        count += 1;
    }
    var out_buffer: [64]u8 = undefined;
    const reply = blk: {
        if (count != 3) break :blk "ERR\n";
        const a = parseNumber(tokens[0]) orelse break :blk "ERR\n";
        const b = parseNumber(tokens[2]) orelse break :blk "ERR\n";
        const value = calculate(a, tokens[1], b) orelse break :blk "ERR\n";
        break :blk std.fmt.bufPrint(&out_buffer, "{d}\n", .{value}) catch "ERR\n";
    };
    try std.Io.File.stdout().writeStreamingAll(init.io, reply);
}
