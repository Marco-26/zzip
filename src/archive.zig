const std = @import("std");
const compressor = @import("compressor.zig");
const file_utils = @import("file_utils.zig");
const format = @import("format.zig");
const SliceReader = @import("slice_reader.zig").SliceReader;

pub fn decompress_file(zzip_file_name: [:0]const u8, io: std.Io, allocator: std.mem.Allocator) ?format.ZZipFile {
  if(!std.mem.endsWith(u8, zzip_file_name, format.ZZIP_EXTENSION)){
    std.debug.print("Selected file is not zzip\n", .{});
    return null;
  }
  
  const zzip_file = std.Io.Dir.cwd().readFileAlloc(io, zzip_file_name, allocator, std.Io.Limit.unlimited) catch {
    std.debug.print("Error creating zip file\n", .{});
    return null;
  };
  defer allocator.free(zzip_file);

  var reader = SliceReader{
    .content = zzip_file
  };

  const magic_bytes = reader.read_content_from_slice(4);
  std.debug.print("Magic bytes from file: {s} \n", .{magic_bytes});

  if(!std.mem.eql(u8, magic_bytes, format.MAGIC_BYTES)){
    std.debug.print("Selected file is not zzip\n", .{});
    return null;
  }

  const version = reader.read_content_from_slice(1);
  std.debug.print("Version: {} \n", .{version[0]});

  const file_name_length_bytes = reader.read_content_from_slice(4);
  const file_name_length = std.mem.readInt(u32, file_name_length_bytes[0..4], .little);
  std.debug.print("File name length: {} \n", .{file_name_length});

  const file_name: []const u8 = reader.read_content_from_slice(file_name_length);
  std.debug.print("File name: {s} \n", .{file_name});

  const original_content_size_bytes = reader.read_content_from_slice(8);
  const original_content_size = std.mem.readInt(u64, original_content_size_bytes[0..8], .little);
  std.debug.print("Original content Size: {d} \n", .{original_content_size});

  const compressed_content_size_bytes = reader.read_content_from_slice(8);
  const compressed_content_size = std.mem.readInt(u64, compressed_content_size_bytes[0..8], .little);
  std.debug.print("Compressed content Size: {d} \n", .{compressed_content_size});

  const compressed_data = reader.read_content_from_slice(compressed_content_size);

  const decompressed_data = compressor.decompress_data(original_content_size, compressed_data, allocator);

  if(decompressed_data) |data| {
    return .{
      .version = version[0],
      .magic_bytes = magic_bytes[0..4].*,
      .zipped_file_metadata = .{
        .name = allocator.dupe(u8, file_name) catch {
          std.debug.print("Error allocating memory", .{});
          return null;
        },
        .content_size = original_content_size,
        .content = data,
      },
    };
  }

  return null;
}

pub fn compress_file(zipfile_name: []const u8, io: std.Io, allocator: std.mem.Allocator, file_metadata: format.FileMetadata) ?std.Io.File {
  // cast because len is usize, and we want u32
  // u32 = [4]u8
  const name_len = std.math.cast(u32, file_metadata.name.len) orelse return null;
  var name_length_bytes: [4]u8 = undefined;

  std.mem.writeInt(u32, &name_length_bytes, name_len, .little);

  const original_content_size_bytes = std.mem.toBytes(file_metadata.content_size);

  const result = compressor.compress_data(file_metadata.content, allocator);

  if(result) |compressed|{
    const compressed_size: u64 = @intCast(compressed.len);
    const compressed_content_size_bytes = std.mem.toBytes(std.mem.nativeToLittle(u64, compressed_size));
    defer allocator.free(compressed.buffer);

    return file_utils.create_file(zipfile_name, &.{format.MAGIC_BYTES, &.{format.VERSION}, &name_length_bytes, file_metadata.name, &original_content_size_bytes, &compressed_content_size_bytes, compressed.buffer[0..compressed.len] }, io);
  }

  return null;
}