pub const MAGIC_BYTES = "ZZIP";
pub const VERSION: u8 = 1;
pub const ZZIP_EXTENSION = ".zzip";


pub const FileMetadata = struct { name: []const u8, content_size: u64, content: []const u8};
pub const ZZipFile = struct { magic_bytes: [4]u8, version: u8, zipped_file_metadata: FileMetadata };