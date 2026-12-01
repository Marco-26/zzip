const std = @import("std");

pub const Operation = enum { ZIP, UNZIP };

const UNZIP_ARG = "-u";

pub const Args = struct {
    operation: Operation,
    filename: [:0]const u8,
};

pub fn process_args(args: []const [:0]const u8) !Args {
    if (args.len <= 1) {
        std.log.info("Specify the file to zip.", .{});
        return error.WrongArguments;
    }

    if (std.mem.eql(u8, args[1], UNZIP_ARG)) {
        if (args.len <= 2) {
            std.log.info("Wrong arguments, missing filename", .{});
            return error.WrongArguments;
        }

        if (args[2].len == 0) {
            std.log.info("Wrong arguments, missing filename", .{});
            return error.WrongArguments;
        }

        return .{ .operation = Operation.UNZIP, .filename = args[2] };
    }

    return .{ .operation = Operation.ZIP, .filename = args[1] };
}
