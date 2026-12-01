const std = @import("std");
const file_utils = @import("file_utils.zig");
const archive = @import("archive.zig");

pub fn zip_file(file_name: [:0]const u8, io: std.Io, allocator: std.mem.Allocator) !void {
    const file_metadata = try file_utils.generate_file_metadata(file_name, io, allocator);
    defer allocator.free(file_metadata.content);

    try archive.compress_file("compressed.zzip", io, allocator, file_metadata);
}

pub fn unzip_file(file_name: [:0]const u8, io: std.Io, allocator: std.mem.Allocator) !void {
    const data = try archive.decompress_file(file_name, io, allocator);
    defer allocator.free(data.zipped_file_metadata.name);
    defer allocator.free(data.zipped_file_metadata.content);

    try file_utils.create_file(data.zipped_file_metadata.name, &.{data.zipped_file_metadata.content}, io);
}
