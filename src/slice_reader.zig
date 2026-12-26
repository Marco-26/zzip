pub const SliceReader = struct {
    content: []const u8,
    content_index: usize = 0,

    pub fn read_content_from_slice(self: *SliceReader, size_in_bytes: u64) ![]const u8 {
        if (size_in_bytes > self.content.len - self.content_index) {
            return error.UnexpectedEndOfArchive;
        }

        const sliced_content = self.content[self.content_index .. self.content_index + size_in_bytes];
        self.content_index += size_in_bytes;

        return sliced_content;
    }
};
