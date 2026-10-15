const std = @import("std");

const MAGIC_BYTES = "ZZIP";
const VERSION :u8 = 1;

const file_metadata = struct { filename: []u8, file_size: u64};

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

  const file_content = read_file_content(file_name, io, allocator);
  std.debug.print("File content: {s}", .{file_content});
  
  defer allocator.free(file_content);
}

pub fn read_file_content(file_name:[:0]const u8, io: std.Io, allocator: std.mem.Allocator) []const u8 {
  const file_content = std.Io.Dir.cwd().readFileAlloc(io, file_name, allocator, .limited(10 * 1024 * 1024)) catch {
    std.debug.print("Error reading file\n", .{});
    return "";
  };
  
  return file_content;
}