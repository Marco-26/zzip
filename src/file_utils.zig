const std = @import("std");
const format = @import("format.zig");

pub fn generate_file_metadata(file_name:[:0]const u8, io: std.Io, allocator: std.mem.Allocator) ?format.FileMetadata {
  const file_content = std.Io.Dir.cwd().readFileAlloc(io, file_name, allocator, .limited(10 * 1024 * 1024)) catch {
    std.debug.print("Error reading file\n", .{});
    return null;
  };

  std.debug.print("Original file size {}\n", .{file_content.len});

  return format.FileMetadata{
    .name_length = @intCast(file_name.len),
    .name = file_name,
    .size = file_content.len,
    .content = file_content
  };
}

var content_index: u64 = 0;

pub fn read_content_from_slice(size_in_bytes: u64, content: []u8) [] u8 {
  const sliced_content = content[content_index..content_index + size_in_bytes];
  content_index += size_in_bytes;
  return sliced_content;
}

pub fn create_file(file_path: []const u8, file_content: []const []const u8, io: std.Io) ?std.Io.File{
  const file = std.Io.Dir.cwd().createFile(io, file_path, .{}) catch {
    std.debug.print("Error creating zip file\n", .{});
    return null;
  };
  
  _ = file.writePositional(io, file_content, 0) catch {
    std.debug.print("Error writing to file\n", .{});
    return null;
  };

  return file;
}