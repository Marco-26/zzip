const std = @import("std");
const args_utils = @import("args.zig");
const zzip = @import("zzip.zig");

// TODO: ZIP MULTIPLE FILES IN LOOP (allow this in cli args)
// TODO: ZIP ENTIRE FOLDER

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const allocator = init.gpa;

    const minimal = init.minimal;
    const args_cli = try minimal.args.toSlice(init.arena.allocator());

    const parsed_args = try args_utils.process_args(args_cli);

    switch (parsed_args.operation) {
        args_utils.Operation.ZIP => {
            try zzip.zip_file(parsed_args.filename, io, allocator);
        },
        args_utils.Operation.UNZIP => {
            zzip.unzip_file(parsed_args.filename, io, allocator) catch |err| switch (err) {
                error.NotAZzipFile => std.log.info("That file isn't a .zzip archive\n", .{}),
                else => return err,
            };
        },
    }
}
