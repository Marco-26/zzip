const std = @import("std");
const compressor = @import("compressor.zig");
const file_utils = @import("file_utils.zig");
const format = @import("format.zig");

pub fn read_zzip_file(zzip_file_name: [:0]const u8, io: std.Io, allocator: std.mem.Allocator) ?format.ZZipFile {
  if(!std.mem.endsWith(u8, zzip_file_name, format.ZZIP_EXTENSION)){
    std.debug.print("Selected file is not zzip\n", .{});
    return null;
  }
  
  const zzip_file = std.Io.Dir.cwd().readFileAlloc(io, zzip_file_name, allocator, std.Io.Limit.unlimited) catch {
    std.debug.print("Error creating zip file\n", .{});
    return null;
  };
  defer allocator.free(zzip_file);

  const magic_bytes = file_utils.read_content_from_slice(4, zzip_file);
  std.debug.print("Magic bytes from file: {s} \n", .{magic_bytes});

  const version = file_utils.read_content_from_slice(1, zzip_file);
  std.debug.print("Version: {} \n", .{version[0]});

  const file_name_length_bytes = file_utils.read_content_from_slice(4, zzip_file);
  const file_name_length = std.mem.readInt(u32, file_name_length_bytes[0..4], .little);
  std.debug.print("File name length: {} \n", .{file_name_length});

  const file_name = file_utils.read_content_from_slice(file_name_length, zzip_file);
  std.debug.print("File name: {s} \n", .{file_name});

  const original_content_size_bytes = file_utils.read_content_from_slice(8, zzip_file);
  const original_content_size = std.mem.readInt(u64, original_content_size_bytes[0..8], .little);
  std.debug.print("Original content Size: {d} \n", .{original_content_size});

  const compressed_content_size_bytes = file_utils.read_content_from_slice(8, zzip_file);
  const compressed_content_size = std.mem.readInt(u64, compressed_content_size_bytes[0..8], .little);
  std.debug.print("Compressed content Size: {d} \n", .{compressed_content_size});

  const compressed_data = file_utils.read_content_from_slice(compressed_content_size, zzip_file);

  const decompressed_data = compressor.decompress_data(original_content_size, compressed_data, allocator);

  if(decompressed_data) |data|{
    std.debug.print("Decompressed data: {s}\n", .{data[0..100]});
    defer allocator.free(data);
  }

  return null;
}

pub fn create_zzip_file(zipfile_name: []const u8, io: std.Io, allocator: std.mem.Allocator, file_metadata: format.FileMetadata) ?std.Io.File {
  const final_filename = std.mem.concat(allocator, u8, &.{zipfile_name, format.ZZIP_EXTENSION}) catch {
    std.debug.print("Error creating filename\n", .{});
    return null;
  };
  defer allocator.free(final_filename);
  
  const file = std.Io.Dir.cwd().createFile(io, final_filename, .{}) catch {
    std.debug.print("Error creating zip file\n", .{});
    return null;
  };

  const name_length_bytes = std.mem.toBytes(file_metadata.name_length); // this will give [4]const u8, because writePositional only works with u8
  const original_content_size_bytes = std.mem.toBytes(file_metadata.size);

  const result = compressor.compress_data(file_metadata.content, allocator);

  if(result) |compressed|{
    const compressed_size: u64 = @intCast(compressed.len);
    const compressed_content_size_bytes = std.mem.toBytes(std.mem.nativeToLittle(u64, compressed_size));
        
    _ = file.writePositional(io, &.{format.MAGIC_BYTES, &.{format.VERSION}, &name_length_bytes, file_metadata.name, &original_content_size_bytes, &compressed_content_size_bytes, compressed.buffer[0..compressed.len] }, 0) catch {
      std.debug.print("Error writing to file\n", .{});
      return null;
    };

    std.debug.print("Compressed content length {}\n", .{compressed.len});
    
    defer allocator.free(compressed.buffer);
  }
  
  return file;
}