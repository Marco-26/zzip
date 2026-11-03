const std = @import("std");
const zlib = @import("zlib.zig");

pub const CompressedData = struct {
  buffer: []u8,
  len: usize
};

pub fn compress_data(original_data: []const u8, allocator: std.mem.Allocator) !CompressedData {
  const capacity = zlib.compressBound(@intCast(original_data.len));
  
  const compressed = try allocator.alloc(u8, @intCast(capacity));
  errdefer allocator.free(compressed);

  var compressed_len: c_ulong = @intCast(compressed.len);

  const res = zlib.compress2(compressed.ptr, &compressed_len, original_data.ptr, @intCast(original_data.len), zlib.Z_DEFAULT_COMPRESSION);

  if(res != zlib.Z_OK) return error.CompressingData;
  
  return .{
    .buffer = compressed,
    .len = @intCast(compressed_len)
  };
}

pub fn decompress_data(original_data_size: u64, compressed_data: [] const u8, allocator: std.mem.Allocator) ![]u8 {
  const buffer = try allocator.alloc(u8, original_data_size);
  errdefer allocator.free(buffer);
  
  var buffer_len: c_ulong = @intCast(buffer.len);

  const res = zlib.uncompress(buffer.ptr, &buffer_len, compressed_data.ptr, @intCast(compressed_data.len));
  if(res != zlib.Z_OK)  return error.DecompressingData;
  if(buffer_len != buffer.len) return error.SizeMismatch;
  
  return buffer[0..buffer_len];
}