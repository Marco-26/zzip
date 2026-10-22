const std = @import("std");
const zlib = @import("libs/zlib.zig");

pub fn compress_data(original_data: []const u8, allocator: std.mem.Allocator) ?[]const u8 {
  const capacity = zlib.compressBound(@intCast(original_data.len));
  
  const compressed = allocator.alloc(u8, @intCast(capacity)) catch {
    std.debug.print("Error creating memory for compressed data\n", .{});
    return null;
  };
  defer allocator.free(compressed);

  var compressed_len: c_ulong = @intCast(compressed.len);

  const res = zlib.compress2(compressed.ptr, &compressed_len, original_data.ptr, @intCast(original_data.len), zlib.Z_DEFAULT_COMPRESSION);
  if(res != zlib.Z_OK){
    std.debug.print("Error compressing data\n", .{});
    return null;
  }
  
  return compressed;
}