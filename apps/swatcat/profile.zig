//TODO: - *generic* resource profiler for anything in the QNX pathname space.
const std = @import("std");
const kits = @import("kits");

/// Bytes pulled before we decide text vs opaque.
pub const SAMPLE: usize = 64 * 1024;
/// Hard ceiling for a full text read.
pub const CAP: usize = 8 << 20;

const O_RDONLY: c_int = 0;
const O_NONBLOCK: c_int = 0o200;
const SEEK_SET: c_int = 0;
const SEEK_END: c_int = 2;

extern "c" fn open(path: [*:0]const u8, oflag: c_int, ...) c_int;
extern "c" fn close(fd: c_int) c_int;
extern "c" fn lseek(fd: c_int, off: i64, whence: c_int) i64;

const Stat = extern struct {
    ino: u64,
    size: i64,
    dev: u32,
    rdev: u32,
    uid: i32,
    gid: i32,
    old_mtime: i32,
    old_atime: i32,
    old_ctime: i32,
    mode: u32,
    tail: [160]u8,
};
extern "c" fn fstat(fd: c_int, buf: *Stat) c_int;

const S_IFMT: u32 = 0xF000;
const S_IFCHR: u32 = 0x2000;
const S_IFDIR: u32 = 0x4000;
const S_IFNAM: u32 = 0x5000;
const S_IFBLK: u32 = 0x6000;
const S_IFREG: u32 = 0x8000;
const S_IFLNK: u32 = 0xA000;

fn modeClass(mode: u32) []const u8 {
    return switch (mode & S_IFMT) {
        S_IFCHR => "char",
        S_IFDIR => "dir",
        S_IFNAM => "named",
        S_IFBLK => "block",
        S_IFREG => "regular",
        S_IFLNK => "symlink",
        else => "other",
    };
}

pub const Verdict = enum { text, blob };

pub fn verdict(rr: ReadResult) Verdict {
    if (rr.mode) |m| {
        const cls = m & S_IFMT;
        if (cls != S_IFREG and cls != S_IFLNK) return .blob;
    }
    if (rr.bytes.len == 0) return if (rr.read_error) .blob else .text;
    return classify(rr.bytes);
}

//FIXME: - Neutral text/opaque decision. No knowledge of *what* the bytes are.
pub fn classify(b: []const u8) Verdict {
    if (b.len == 0) return .text;
    var nul: usize = 0;
    var ctrl: usize = 0;
    var high: usize = 0;
    for (b) |c| {
        if (c == 0) {
            nul += 1;
        } else if (c < 0x20) {
            if (c != '\t' and c != '\n' and c != '\r' and c != 0x0b and c != 0x0c) ctrl += 1;
        } else if (c >= 0x80) {
            high += 1;
        }
    }
    if (nul != 0) return .blob;
    if (ctrl * 100 > b.len * 5) return .blob;
    if (std.unicode.utf8ValidateSlice(b)) return .text;
    if (high * 100 > b.len * 10) return .blob;
    return .text;
}

pub const ReadResult = struct {
    bytes: []const u8 = &.{},
    seekable: bool = false,
    size: ?u64 = null,
    truncated: bool = false,
    opened: bool = false,
    read_error: bool = false,
    dev: ?u32 = null,
    rdev: ?u32 = null,
    mode: ?u32 = null,
    ino: ?u64 = null,
};

pub fn readResource(arena: std.mem.Allocator, path: []const u8) ReadResult {
    const z = arena.dupeSentinel(u8, path, 0) catch return .{};
    const fd = open(z.ptr, O_RDONLY | O_NONBLOCK);
    if (fd < 0) {
        kits.dbg("probe: open {s} failed\n", .{path});
        return .{};
    }
    defer _ = close(fd);

    var res = ReadResult{ .opened = true };
    var st: Stat = undefined;
    if (fstat(fd, &st) == 0) {
        res.dev = st.dev;
        res.rdev = st.rdev;
        res.mode = st.mode;
        res.ino = st.ino;
        kits.dbg("probe: {s} fstat mode=0{o} class={s} dev=0x{x} rdev=0x{x} ino={d}\n", .{
            path, st.mode, modeClass(st.mode), st.dev, st.rdev, st.ino,
        });
    }
    const end = lseek(fd, 0, SEEK_END);
    if (end >= 0) {
        res.seekable = true;
        res.size = @intCast(end);
        _ = lseek(fd, 0, SEEK_SET);
    }
    kits.dbg("probe: {s} seekable={} size={?}\n", .{ path, res.seekable, res.size });

    var out: std.ArrayList(u8) = .empty;
    var tmp: [SAMPLE]u8 = undefined;
    const first = std.c.read(fd, &tmp, tmp.len);
    if (first <= 0) {
        if (first < 0) res.read_error = true;
        kits.dbg("probe: first read {s} -> {d} (no sample, err={})\n", .{ path, first, res.read_error });
        res.bytes = out.items;
        return res;
    }
    out.appendSlice(arena, tmp[0..@intCast(first)]) catch {};

    //HACK Read to the cap regardless of text/opaqueness and non-tty callers still get the (capped) bytes the profiler just looks at what came back
    var eof = false;
    while (out.items.len < CAP) {
        const want = @min(tmp.len, CAP - out.items.len);
        const n = std.c.read(fd, &tmp, want);
        if (n == 0) {
            eof = true;
            break;
        }
        if (n < 0) break;
        out.appendSlice(arena, tmp[0..@intCast(n)]) catch break;
    }
    if (out.items.len >= CAP) {
        res.truncated = true;
    } else if (res.size) |s| {
        res.truncated = s > out.items.len;
    } else {
        res.truncated = !eof;
    }
    res.bytes = out.items;
    kits.dbg("probe: {s} read {d} bytes truncated={}\n", .{ path, res.bytes.len, res.truncated });
    return res;
}

//NOTE: Data table of common signatures. Missing is normal as model still gets the raw bytes
const Magic = struct { sig: []const u8, name: []const u8 };
const magics = [_]Magic{
    .{ .sig = "\x7fELF", .name = "ELF" },
    .{ .sig = "PK\x03\x04", .name = "ZIP" },
    .{ .sig = "\x1f\x8b", .name = "gzip" },
    .{ .sig = "\x89PNG\r\n\x1a\n", .name = "PNG" },
    .{ .sig = "\xff\xd8\xff", .name = "JPEG" },
    .{ .sig = "%PDF", .name = "PDF" },
    .{ .sig = "GIF8", .name = "GIF" },
    .{ .sig = "RIFF", .name = "RIFF" },
    .{ .sig = "SQLite format 3\x00", .name = "SQLite" },
    .{ .sig = "BZh", .name = "bzip2" },
    .{ .sig = "\xfd7zXZ\x00", .name = "XZ" },
    .{ .sig = "\x28\xb5\x2f\xfd", .name = "Zstandard" },
    .{ .sig = "\x04\x22\x4d\x18", .name = "LZ4" },
    .{ .sig = "MZ", .name = "PE/EXE" },
};

fn detectMagic(b: []const u8) []const u8 {
    for (magics) |m| {
        if (b.len >= m.sig.len and std.mem.eql(u8, b[0..m.sig.len], m.sig)) return m.name;
    }
    return "";
}

pub const Profile = struct {
    path: []const u8,
    seekable: bool,
    size: ?u64,
    n: usize,
    truncated: bool,
    read_error: bool,
    dev: ?u32,
    rdev: ?u32,
    mode: ?u32,
    ino: ?u64,
    entropy: f64,
    printable: u32,
    control: u32,
    high: u32,
    nul: u32,
    utf8: bool,
    magic: []const u8,
    strings: []const []const u8,
    hex: []const u8,
    lines: usize,
    comma: usize,
    tab: usize,
    semi: usize,
    pipe: usize,
    xml: bool,
    shebang: bool,
    verdict: Verdict,
};

fn entropy(b: []const u8) f64 {
    if (b.len == 0) return 0;
    var counts: [256]usize = undefined;
    @memset(&counts, 0);
    for (b) |c| counts[c] += 1;
    var h: f64 = 0;
    const n: f64 = @floatFromInt(b.len);
    for (counts) |c| {
        if (c == 0) continue;
        const p = @as(f64, @floatFromInt(c)) / n;
        h -= p * (std.math.log2(p));
    }
    return h;
}

//NOTE ASCII printable runs >= 4, capped. Slices point into `b`.
fn extractStrings(arena: std.mem.Allocator, b: []const u8, cap: usize) ![]const []const u8 {
    var out: std.ArrayList([]const u8) = .empty;
    var i: usize = 0;
    while (i < b.len and out.items.len < cap) {
        while (i < b.len and !isPrintableAscii(b[i])) i += 1;
        const start = i;
        while (i < b.len and isPrintableAscii(b[i])) i += 1;
        if (i - start >= 4) try out.append(arena, b[start..i]);
    }
    return out.toOwnedSlice(arena);
}

fn isPrintableAscii(c: u8) bool {
    return c >= 0x20 and c < 0x7f;
}

fn hexPreview(arena: std.mem.Allocator, b: []const u8, max: usize) ![]const u8 {
    const n = @min(b.len, max);
    var out: std.ArrayList(u8) = .empty;
    var i: usize = 0;
    while (i < n) : (i += 1) {
        if (i != 0) try out.append(arena, ' ');
        try out.appendSlice(arena, try std.fmt.allocPrint(arena, "{x:0>2}", .{b[i]}));
    }
    return out.toOwnedSlice(arena);
}

pub fn analyze(arena: std.mem.Allocator, path: []const u8, rr: ReadResult) !Profile {
    const b = rr.bytes;
    var printable: usize = 0;
    var control: usize = 0;
    var high: usize = 0;
    var nul: usize = 0;
    var lines: usize = 0;
    var comma: usize = 0;
    var tab: usize = 0;
    var semi: usize = 0;
    var pipe: usize = 0;
    for (b) |c| {
        if (c == '\n') lines += 1;
        switch (c) {
            0 => nul += 1,
            ',' => comma += 1,
            '\t' => tab += 1,
            ';' => semi += 1,
            '|' => pipe += 1,
            else => {},
        }
        if (c >= 0x20 and c < 0x7f) {
            printable += 1;
        } else if (c == '\t' or c == '\n' or c == '\r' or c == 0x0b or c == 0x0c) {
            printable += 1;
        } else if (c < 0x20) {
            control += 1;
        } else {
            high += 1;
        }
    }
    const pct = struct {
        fn f(part: usize, whole: usize) u32 {
            if (whole == 0) return 0;
            return @intCast((part * 100) / whole);
        }
    }.f;
    return .{
        .path = path,
        .seekable = rr.seekable,
        .size = rr.size,
        .n = b.len,
        .truncated = rr.truncated,
        .read_error = rr.read_error,
        .dev = rr.dev,
        .rdev = rr.rdev,
        .mode = rr.mode,
        .ino = rr.ino,
        .entropy = entropy(b),
        .printable = pct(printable, b.len),
        .control = pct(control, b.len),
        .high = pct(high, b.len),
        .nul = pct(nul, b.len),
        .utf8 = std.unicode.utf8ValidateSlice(b),
        .magic = detectMagic(b),
        .strings = try extractStrings(arena, b, 48),
        .hex = try hexPreview(arena, b, 128),
        .lines = if (b.len == 0) 0 else lines + 1,
        .comma = comma,
        .tab = tab,
        .semi = semi,
        .pipe = pipe,
        .xml = std.mem.indexOfScalar(u8, b, '<') != null,
        .shebang = std.mem.startsWith(u8, b, "#!"),
        .verdict = verdict(rr),
    };
}

fn joinStrings(arena: std.mem.Allocator, strings: []const []const u8, max: usize) ![]const u8 {
    var out: std.ArrayList(u8) = .empty;
    for (strings, 0..) |s, i| {
        if (i >= max) break;
        if (i != 0) try out.appendSlice(arena, ", ");
        try out.appendSlice(arena, s);
    }
    return out.toOwnedSlice(arena);
}

fn kindOf(arena: std.mem.Allocator, p: Profile) ![]const u8 {
    const base: []const u8 = if (p.read_error and p.n == 0)
        "unreadable (read failed; may block)"
    else if (p.mode) |m|
        modeClass(m)
    else if (p.seekable)
        "seekable"
    else
        "stream/unseekable";
    if (p.dev) |dev| {
        return std.fmt.allocPrint(arena, "{s} dev=0x{x:0>8} rdev=0x{x:0>8} ino={d}", .{
            base, dev, p.rdev orelse 0, p.ino orelse 0,
        });
    }
    return base;
}

//MARK: - The document shown to the user (markdown, rendered by the pager).
pub fn factSheet(arena: std.mem.Allocator, p: Profile) ![]u8 {
    const kind = try kindOf(arena, p);
    const size = if (p.size) |s| try std.fmt.allocPrint(arena, "{d}", .{s}) else "unknown";
    const magic = if (p.magic.len != 0) p.magic else "none";
    const strs = try joinStrings(arena, p.strings, 16);
    const trunc = if (p.truncated) " (truncated)" else "";
    return std.fmt.allocPrint(arena,
        \\# {s}
        \\
        \\- **kind** {s}
        \\- **size** {s}
        \\- **sample** {d} bytes{s}
        \\- **entropy** {d:.2} bits/byte
        \\- **mix** printable {d}% · control {d}% · high {d}% · nul {d}%
        \\- **utf8** {s}
        \\- **magic** {s}
        \\- **strings** {s}
        \\- **shape** lines={d} comma={d} tab={d} semi={d} pipe={d} xml={} shebang={}
        \\- **hex** `{s}`
        \\
    , .{
        p.path,          kind,      size,
        p.n,             trunc,     p.entropy,
        p.printable,     p.control, p.high,
        p.nul,           if (p.utf8) "valid" else "invalid",
        magic,           strs,      p.lines,
        p.comma,         p.tab,     p.semi,
        p.pipe,          p.xml,     p.shebang,
        p.hex,
    });
}

//MARK: - Context for system prompt of LLM
pub fn modelContext(arena: std.mem.Allocator, p: Profile) ![]u8 {
    const kind = try kindOf(arena, p);
    const size = if (p.size) |s| try std.fmt.allocPrint(arena, "{d}", .{s}) else "unknown";
    const magic = if (p.magic.len != 0) p.magic else "none";
    const strs = try joinStrings(arena, p.strings, 32);
    const trunc = if (p.truncated) "yes" else "no";
    return std.fmt.allocPrint(arena,
        \\swatcat profile v1
        \\path:     {s}
        \\env:      os=QNX arch=aarch64le endian=little
        \\object:   kind={s} size={s} sample={d}
        \\content:  entropy={d:.3} printable={d}% control={d}% high={d}% nul={d}%
        \\          utf8={s} magic={s} truncated={s}
        \\strings:  {s}
        \\shape:    lines={d} comma={d} tab={d} semi={d} pipe={d} xml={} shebang={}
        \\hex:      {s}
    , .{
        p.path,      kind,          size,
        p.n,         p.entropy,     p.printable,
        p.control,   p.high,        p.nul,
        if (p.utf8) "valid" else "invalid",
        magic,       trunc,         strs,
        p.lines,     p.comma,       p.tab,
        p.semi,      p.pipe,        p.xml,
        p.shebang,   p.hex,
    });
}
