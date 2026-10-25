const std = @import("std");
const archive = @import("archive.zig");
const file_utils = @import("file_utils.zig");

// ZIP MULTIPLE FILES IN LOOP (allow this in cli args)
// ZIP ENTIRE FOLDER
// cli args to zip or unzip certain files

pub fn main(init: std.process.Init) !void {
  const io = init.io;
  const allocator = init.gpa;
  
  const minimal = init.minimal;
  const args = try minimal.args.toSlice(init.arena.allocator());

  const file_name = args[1];
  
  std.debug.print("Zig Zip archive tools!\n", .{});

  // const file_metadata = file_utils.generate_file_metadata(file_name, io, allocator);
  
  // if(file_metadata) |metadata| {
  //     std.debug.print("File size: {}, file name: {s}, file name length: {}\n", .{metadata.size, metadata.name, metadata.name_length});

  //     _ = archive.create_zzip_file("compressed.zzip", io, allocator, metadata);
  //     defer allocator.free(metadata.content);
  // }
  
  const zzip_file = archive.read_zzip_file(file_name, io, allocator);
  if(zzip_file) |data|{
    std.debug.print("Zzip content: {s}", .{data.zipped_file_metadata.content[0..100]});
    defer allocator.free(data.zipped_file_metadata.content);

    _ = file_utils.create_file(data.zipped_file_metadata.name, &.{data.zipped_file_metadata.content}, io);
 }
}