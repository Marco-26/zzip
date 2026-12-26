# zzip

A small file archiver written in Zig, built as a learning project. I'm a web
developer, and this is my first step into systems programming: binary file
formats, manual memory management, and calling C code from Zig.

zzip compresses a single file into a custom `.zzip` archive using
[zlib](https://zlib.net/), and can restore the original file from it.

## Requirements

- [Zig](https://ziglang.org/) **0.17.0**
- zlib (preinstalled on macOS)

> Only tested on macOS so far. `src/zlib.zig` was generated from the macOS zlib headers.

## Build

```bash
zig build
```

The binary is written to `zig-out/bin/zzip`.

## Usage

**Compress a file:**

```bash
./zig-out/bin/zzip path/to/file.txt
```

This creates `compressed.zzip` in the current directory, replacing any existing one.

**Decompress an archive:**

```bash
./zig-out/bin/zzip -u compressed.zzip
```

This restores the file into the current directory, under its original name. Folders
are not stored, so `path/to/file.txt` comes back as `file.txt`.

## The .zzip format

Every archive uses this layout. All integers are little-endian.

| Offset | Size | Type  | Field                          |
| ------ | ---- | ----- | ------------------------------ |
| 0      | 4    | bytes | Magic bytes: `ZZIP`            |
| 4      | 1    | `u8`  | Format version (currently `1`) |
| 5      | 4    | `u32` | File name length (`N`)         |
| 9      | N    | bytes | File name                      |
| 9 + N  | 8    | `u64` | Original size                  |
| 17 + N | 8    | `u64` | Compressed size (`M`)          |
| 25 + N | M    | bytes | zlib-compressed data           |

Example header:

```
5a5a4950 01 08000000 646174612e747874   ZZIP · v1 · name length 8 · "data.txt"
```

## Project structure

| File                   | Purpose                                             |
| ---------------------- | --------------------------------------------------- |
| `src/main.zig`         | Entry point: parses arguments, picks zip or unzip   |
| `src/args.zig`         | Command-line argument parsing                       |
| `src/zzip.zig`         | High-level zip / unzip operations                   |
| `src/archive.zig`      | Writes and reads the `.zzip` format                 |
| `src/compressor.zig`   | zlib compress / decompress wrappers                 |
| `src/slice_reader.zig` | Reads fields sequentially out of a byte slice       |
| `src/file_utils.zig`   | File reading and writing helpers                    |
| `src/format.zig`       | Format constants and data structures                |
| `src/zlib.zig`         | Zig bindings for zlib, translated from the C header |

## Current limitations

- One file per archive
- Input files are limited to 10 MB, and are loaded fully into memory
- The output name is always `compressed.zzip`, so a second zip replaces the first
- Extracting overwrites existing files without asking
- There is no limit on the size an archive can unpack to, so only open archives you trust

## Roadmap

- [x] Build with `zig build`
- [x] Use Zig error unions for error handling
- [x] Validate magic bytes when reading
- [x] Check the format version when reading
- [x] Sanitize stored file names (prevent writing outside the target folder)
- [ ] Round-trip tests
- [ ] Name the output after the input (`file.txt` → `file.txt.zzip`)
- [ ] Multiple files and whole folders per archive
- [ ] Streaming compression, so file size no longer depends on memory

## What I learned

- Designing a binary format, and why both sides must agree on exact byte sizes.
  An early bug wrote the file name length as 8 bytes but read it as 4,
  which corrupted every field after it.
- Fixed-size integers vs `usize`, and why Zig won't narrow integers implicitly
- Error unions, `try`, and `errdefer` vs `defer`: who owns the memory decides which one to use
- Endianness, and why a file format has to specify it
- Calling a C library (zlib) from Zig
- Manual memory management with allocators, and catching leaks and double frees with Zig's debug allocator

## License

[MIT](LICENSE)
