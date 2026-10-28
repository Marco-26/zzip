const std = @import("std");
const file_utils = @import("file_utils.zig");
const archive = @import("archive.zig");

pub fn zip_file(file_name: [:0]const u8, io: std.Io, allocator: std.mem.Allocator) void {
  const file_metadata = file_utils.generate_file_metadata(file_name, io, allocator);
  
  if(file_metadata) |metadata| {
      _ = archive.compress_file("compressed.zzip", io, allocator, metadata);
      defer allocator.free(metadata.content);
  }
}

pub fn unzip_file(file_name: [:0]const u8, io: std.Io, allocator: std.mem.Allocator) void {
  const zzip_file = archive.decompress_file(file_name, io, allocator);
  if(zzip_file) |data|{
    _ = file_utils.create_file(data.zipped_file_metadata.name, &.{data.zipped_file_metadata.content}, io);

    defer allocator.free(data.zipped_file_metadata.name);
    defer allocator.free(data.zipped_file_metadata.content);
 }
}