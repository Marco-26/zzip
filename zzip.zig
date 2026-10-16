const std = @import("std");

const MAGIC_BYTES = "ZZIP";
const VERSION: u8 = 1;
const ZIP_EXTENSION = ".zzip";

const FileMetadata = struct { name: [:0]const u8, size: u64, content: []const u8, name_length: u32};

// ZIP MULTIPLE FILES IN LOOP (allow this in cli args)
// ZIP ENTIRE FOLDER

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
  const final_filename = std.mem.concat(allocator, u8, &.{zipfile_name, ZIP_EXTENSION}) catch {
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
  
  _ = file.writePositional(io, &.{MAGIC_BYTES, &.{VERSION}, &name_length_bytes, file_metadata.name, &content_size_bytes, file_metadata.content }, 0) catch {
    std.debug.print("Error writing to file\n", .{});
    return null;
  };
  
  return file;
}
