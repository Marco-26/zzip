const std = @import("std");
const compressor = @import("compressor.zig");
const file_utils = @import("file_utils.zig");
const format = @import("format.zig");
const SliceReader = @import("slice_reader.zig").SliceReader;

pub fn decompress_file(zzip_file_name: [:0]const u8, io: std.Io, allocator: std.mem.Allocator) !format.ZZipFile {
    const zzip_file = try std.Io.Dir.cwd().readFileAlloc(io, zzip_file_name, allocator, std.Io.Limit.unlimited);
    defer allocator.free(zzip_file);

    var reader = SliceReader{ .content = zzip_file };

    const magic_bytes = try reader.read_content_from_slice(4);
    std.log.debug("Magic bytes from file: {s} \n", .{magic_bytes});

    if (!std.mem.eql(u8, magic_bytes, format.MAGIC_BYTES)) {
        return error.NotAZzipFile;
    }

    const version = try reader.read_content_from_slice(1);
    std.log.debug("Version: {} \n", .{version[0]});

    if (version[0] != format.VERSION) {
        return error.UnsupportedVersion;
    }

    const file_name_length_bytes = try reader.read_content_from_slice(4);
    const file_name_length = std.mem.readInt(u32, file_name_length_bytes[0..4], .little);
    std.log.debug("File name length: {} \n", .{file_name_length});

    const file_name: []const u8 = std.fs.path.basename(try reader.read_content_from_slice(file_name_length));
    std.log.debug("File name: {s} \n", .{file_name});

    const original_content_size_bytes = try reader.read_content_from_slice(8);
    const original_content_size = std.mem.readInt(u64, original_content_size_bytes[0..8], .little);
    std.log.debug("Original content Size: {d} \n", .{original_content_size});

    const compressed_content_size_bytes = try reader.read_content_from_slice(8);
    const compressed_content_size = std.mem.readInt(u64, compressed_content_size_bytes[0..8], .little);
    std.log.debug("Compressed content Size: {d} \n", .{compressed_content_size});

    const compressed_data = try reader.read_content_from_slice(compressed_content_size);

    const decompressed_data = try compressor.decompress_data(original_content_size, compressed_data, allocator);
    errdefer allocator.free(decompressed_data);

    return .{
        .version = version[0],
        .magic_bytes = magic_bytes[0..4].*,
        .zipped_file_metadata = .{
            .name = try allocator.dupe(u8, file_name),
            .content_size = original_content_size,
            .content = decompressed_data,
        },
    };
}

pub fn compress_file(zipfile_name: []const u8, io: std.Io, allocator: std.mem.Allocator, file_metadata: format.FileMetadata) !void {
    // cast because len is usize, and we want u32
    // u32 = [4]u8
    const name_len = std.math.cast(u32, file_metadata.name.len) orelse return error.FileNameTooLong;
    var name_length_bytes: [4]u8 = undefined;

    std.mem.writeInt(u32, &name_length_bytes, name_len, .little);

    const original_content_size_bytes = std.mem.toBytes(file_metadata.content_size);

    const result = try compressor.compress_data(file_metadata.content, allocator);
    defer allocator.free(result.buffer);

    const compressed_size: u64 = @intCast(result.len);
    const compressed_content_size_bytes = std.mem.toBytes(std.mem.nativeToLittle(u64, compressed_size));

    return file_utils.create_file(zipfile_name, &.{ format.MAGIC_BYTES, &.{format.VERSION}, &name_length_bytes, file_metadata.name, &original_content_size_bytes, &compressed_content_size_bytes, result.buffer[0..result.len] }, io);
}
