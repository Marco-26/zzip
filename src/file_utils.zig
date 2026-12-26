const std = @import("std");
const format = @import("format.zig");

pub fn generate_file_metadata(file_name: [:0]const u8, io: std.Io, allocator: std.mem.Allocator) !format.FileMetadata {
    const file_content = try std.Io.Dir.cwd().readFileAlloc(io, file_name, allocator, .limited(10 * 1024 * 1024));

    // Protect against path traversal
    const file_name_base = std.fs.path.basename(file_name);

    return format.FileMetadata{ .name = file_name_base, .content_size = file_content.len, .content = file_content };
}

pub fn create_file(file_path: []const u8, file_content: []const []const u8, io: std.Io) !void {
    const file = try std.Io.Dir.cwd().createFile(io, file_path, .{});
    defer file.close(io);

    var offset: u64 = 0;
    for (file_content) |content| {
        try file.writePositionalAll(io, content, offset);
        offset += content.len;
    }
}
