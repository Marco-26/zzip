const std = @import("std");
const args_utils = @import("args.zig");
const zzip = @import("zzip.zig");

// TODO: ZIP MULTIPLE FILES IN LOOP (allow this in cli args)
// TODO: ZIP ENTIRE FOLDER
// TODO: make a struct specifically to read slices, to remove the random global variable and function from file_utils

pub fn main(init: std.process.Init) !void {
  const io = init.io;
  const allocator = init.gpa;
  
  const minimal = init.minimal;
  const args_cli = try minimal.args.toSlice(init.arena.allocator());

  const parsed_args = args_utils.process_args(args_cli);

  if(parsed_args) |args|{
    std.debug.print("Zig Zip archive tools!\n", .{});
  
    switch (args.operation) {
      args_utils.Operation.ZIP => {
        zzip.zip_file(args.filename, io, allocator);
      },
      args_utils.Operation.UNZIP => {
        zzip.unzip_file(args.filename, io, allocator);
      }
    }
  }
}