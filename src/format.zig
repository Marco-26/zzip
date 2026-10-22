pub const MAGIC_BYTES = "ZZIP";
pub const VERSION: u8 = 1;
pub const ZZIP_EXTENSION = ".zzip";


pub const FileMetadata = struct { name: [:0]const u8, size: u64, content: []const u8, name_length: u32};
pub const ZZipFile = struct { magic_bytes: [4]u8, version: u8, zipped_file_metadata: FileMetadata };