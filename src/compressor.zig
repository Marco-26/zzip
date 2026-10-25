const std = @import("std");
const zlib = @import("zlib.zig");

pub const CompressedData = struct {
  buffer: []u8,
  len: usize
};

pub fn compress_data(original_data: []const u8, allocator: std.mem.Allocator) ?CompressedData {
  const capacity = zlib.compressBound(@intCast(original_data.len));
  
  const compressed = allocator.alloc(u8, @intCast(capacity)) catch {
    std.debug.print("Error creating memory for compressed data\n", .{});
    return null;
  };

  var compressed_len: c_ulong = @intCast(compressed.len);

  const res = zlib.compress2(compressed.ptr, &compressed_len, original_data.ptr, @intCast(original_data.len), zlib.Z_DEFAULT_COMPRESSION);
  if(res != zlib.Z_OK){
    std.debug.print("Error compressing data\n", .{});
    defer allocator.free(compressed);
    return null;
  }
  
  return .{
    .buffer = compressed,
    .len = @intCast(compressed_len)
  };
}

pub fn decompress_data(original_data_size: u64, compressed_data: [] const u8, allocator: std.mem.Allocator) ?[]u8 {
  const buffer = allocator.alloc(u8, original_data_size) catch {
    std.debug.print("Error creating memory for decompressed data\n", .{});
    return null;
  };

  var buffer_len: c_ulong = @intCast(buffer.len);

  const res = zlib.uncompress(buffer.ptr, &buffer_len, compressed_data.ptr, @intCast(compressed_data.len));
  if(res != zlib.Z_OK){
    std.debug.print("Error decompressing data {d}\n", .{res});
    defer allocator.free(buffer);
    return null;
  }
  
  return buffer[0..buffer_len];
}