const std = @import("std");

const MAGIC_BYTES = "ZZIP";
const VERSION :u8 = 1;

const FileMetadata = struct { name: [:0]const u8, size: u64, content: []const u8, name_length: usize};

pub fn main(init: std.process.Init) !void {
  const io = init.io;
  const allocator = init.gpa;
  
  const minimal = init.minimal;
  const args = try minimal.args.toSlice(init.arena.allocator());

  const file_name = args[1];
  
  std.debug.print("First arg! {s} \n", .{file_name});

  
  std.debug.print("Zig Zip archive tools!\n", .{});
  std.debug.print("Zig Zip Magic Bytes: {s}\n", .{MAGIC_BYTES});
  std.debug.print("Zig Zip Version: {}\n", .{VERSION});

  const file_metadata = generate_file_metadata(file_name, io, allocator);
  if(file_metadata) |metadata| {
    std.debug.print("File content: {s}, file size: {}, file name: {s}, file name length: {}\n", .{metadata.content, metadata.size, metadata.name, metadata.name_length});
    defer allocator.free(metadata.content);
  }
}

pub fn generate_file_metadata(file_name:[:0]const u8, io: std.Io, allocator: std.mem.Allocator) ?FileMetadata {
  const file_content = std.Io.Dir.cwd().readFileAlloc(io, file_name, allocator, .limited(10 * 1024 * 1024)) catch {
    std.debug.print("Error reading file\n", .{});
    return null;
  };

  return FileMetadata{
    .name_length = file_name.len,
    .name = file_name,
    .size = file_content.len,
    .content = file_content
  };
}