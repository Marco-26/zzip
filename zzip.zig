const std = @import("std");
const zlib = @import("zlib.zig");

const MAGIC_BYTES = "ZZIP";
const VERSION: u8 = 1;
const ZZIP_EXTENSION = ".zzip";

const FileMetadata = struct { name: [:0]const u8, size: u64, content: []const u8, name_length: u32};
const ZZipFile = struct { magic_bytes: [4]u8, version: u8, zipped_file_metadata: FileMetadata };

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

  const file_metadata = generate_file_metadata(file_name, io, allocator);
  if(file_metadata) |metadata| {
    std.debug.print("File content: {s}, file size: {}, file name: {s}, file name length: {}\n", .{metadata.content, metadata.size, metadata.name, metadata.name_length});
    defer allocator.free(metadata.content);

    _ = create_zzip_file("exampleZip", io, allocator, metadata);
  }
  
  //_ = read_zzip_file(file_name, io, allocator);
}

pub fn generate_file_metadata(file_name:[:0]const u8, io: std.Io, allocator: std.mem.Allocator) ?FileMetadata {
  const file_content = std.Io.Dir.cwd().readFileAlloc(io, file_name, allocator, .limited(10 * 1024 * 1024)) catch {
    std.debug.print("Error reading file\n", .{});
    return null;
  };

  return FileMetadata{
    .name_length = @intCast(file_name.len),
    .name = file_name,
    .size = file_content.len,
    .content = file_content
  };
}


pub fn create_zzip_file(zipfile_name: []const u8, io: std.Io, allocator: std.mem.Allocator, file_metadata: FileMetadata) ?std.Io.File {
  const final_filename = std.mem.concat(allocator, u8, &.{zipfile_name, ZZIP_EXTENSION}) catch {
    std.debug.print("Error creating filename\n", .{});
    return null;
  };
  defer allocator.free(final_filename);
  
  const file = std.Io.Dir.cwd().createFile(io, final_filename, .{}) catch {
    std.debug.print("Error creating zip file\n", .{});
    return null;
  };

  const name_length_bytes = std.mem.toBytes(file_metadata.name_length); // this will give [4]const u8, because writePositional only works with u8
  const content_size_bytes = std.mem.toBytes(file_metadata.size);

  const compressed_content = compress_data(file_metadata.content, allocator);

  if(compressed_content != null){
    _ = file.writePositional(io, &.{MAGIC_BYTES, &.{VERSION}, &name_length_bytes, file_metadata.name, &content_size_bytes, compressed_content.? }, 0) catch {
      std.debug.print("Error writing to file\n", .{});
      return null;
    };
  }
  
  return file;
}

pub fn read_zzip_file(zzip_file_name: [:0]const u8, io: std.Io, allocator: std.mem.Allocator) ?ZZipFile {
  if(!std.mem.endsWith(u8, zzip_file_name, ZZIP_EXTENSION)){
    std.debug.print("Selected file is not zzip\n", .{});
    return null;
  }
  
  const zzip_file = std.Io.Dir.cwd().readFileAlloc(io, zzip_file_name, allocator, std.Io.Limit.unlimited) catch {
    std.debug.print("Error creating zip file\n", .{});
    return null;
  };
  defer allocator.free(zzip_file);

  const magic_bytes = read_content_from_slice(4, zzip_file);
  std.debug.print("Magic bytes from file: {s} \n", .{magic_bytes});

  const version = read_content_from_slice(1, zzip_file);
  std.debug.print("Version: {} \n", .{version[0]});

  const file_name_length_bytes = read_content_from_slice(4, zzip_file);
  const file_name_length = std.mem.readInt(u32, file_name_length_bytes[0..4], .little);
  std.debug.print("File name length: {} \n", .{file_name_length});

  const file_name = read_content_from_slice(file_name_length, zzip_file);
  std.debug.print("File name: {s} \n", .{file_name});

  const content_size_bytes = read_content_from_slice(8, zzip_file);
  const content_size = std.mem.readInt(u64, content_size_bytes[0..8], .little);
  std.debug.print("Content Size: {} \n", .{content_size});

  const compressed_data = read_content_from_slice(content_size, zzip_file);
  std.debug.print("Content: {s} \n", .{compressed_data});

  return null;
}

var content_index: u64 = 0;

pub fn read_content_from_slice(size_in_bytes: u64, content: []u8) [] u8 {
  const sliced_content = content[content_index..content_index + size_in_bytes];
  content_index += size_in_bytes;
  return sliced_content;
}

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