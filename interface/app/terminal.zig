//! Terminal primitives for the interactive TUI: raw mode, the alternate screen, and a small
//! key decoder.
//!
//! The constants and the `termios` layout are QNX's (`target/qnx/usr/include/termios.h`):
//! `tcflag_t` is `u32`, `cc_t` is `u8`, `NCCS` is 40, and the struct carries three reserved
//! words before the speeds. There is no `cfmakeraw` here, so raw mode is the usual
//! field-by-field recipe.

const std = @import("std");

/// `_IOR('t', 104, struct winsize)` — the QNX/BSD value.
const TIOCGWINSZ: c_ulong = 0x40087468;
extern "c" fn ioctl(fd: c_int, request: c_ulong, ...) c_int;
extern "c" fn isatty(fd: c_int) c_int;
extern "c" fn open(path: [*:0]const u8, oflag: c_int, ...) c_int;
const O_RDWR: c_int = 2;

/// True when `fd` is a terminal. Used to pick framed vs plain output, and whether stdin is
/// data (a pipe/FIFO) rather than the keyboard.
pub fn isTty(fd: c_int) bool {
    return isatty(fd) == 1;
}

/// The controlling terminal, for reading keys when stdin carries data (a pipe/command) instead.
pub fn openTty() ?c_int {
    const fd = open("/dev/tty", O_RDWR);
    return if (fd >= 0) fd else null;
}

pub const winsize = extern struct { row: u16, col: u16, xpixel: u16, ypixel: u16 };
pub const Size = struct { w: u32, h: u32 };

/// The terminal size, detected (never passed in): the tty first, then `$COLUMNS`/`$LINES`,
/// then 80x24.
pub fn size() Size {
    var ws: winsize = undefined;
    if (ioctl(1, TIOCGWINSZ, @as(*anyopaque, @ptrCast(&ws))) == 0 and ws.col > 0 and ws.row > 0) {
        return .{ .w = @max(ws.col, 40), .h = @max(ws.row, 10) };
    }
    const cols = if (std.c.getenv("COLUMNS")) |p| std.fmt.parseInt(u32, std.mem.span(p), 10) catch 0 else 0;
    const rows = if (std.c.getenv("LINES")) |p| std.fmt.parseInt(u32, std.mem.span(p), 10) catch 0 else 0;
    return .{ .w = if (cols > 0) cols else 80, .h = if (rows > 0) rows else 24 };
}

pub const tcflag_t = u32;
pub const cc_t = u8;
pub const speed_t = u32;
pub const NCCS = 40;

pub const Termios = extern struct {
    iflag: tcflag_t,
    oflag: tcflag_t,
    cflag: tcflag_t,
    lflag: tcflag_t,
    cc: [NCCS]cc_t,
    reserved: [3]u32,
    ispeed: speed_t,
    ospeed: speed_t,
};

extern "c" fn tcgetattr(fd: c_int, t: *Termios) c_int;
extern "c" fn tcsetattr(fd: c_int, action: c_int, t: *const Termios) c_int;

// c_iflag / c_oflag / c_cflag / c_lflag bits
const BRKINT: tcflag_t = 0x00000002;
const ICRNL: tcflag_t = 0x00000100;
const INPCK: tcflag_t = 0x00000010;
const ISTRIP: tcflag_t = 0x00000020;
const IXON: tcflag_t = 0x00000400;
const OPOST: tcflag_t = 0x00000001;
const CSIZE: tcflag_t = 0x00000030;
const CS8: tcflag_t = 0x00000030;
const ISIG: tcflag_t = 0x00000001;
const ICANON: tcflag_t = 0x00000002;
const ECHO: tcflag_t = 0x00000008;
const ECHOE: tcflag_t = 0x00000010;
const ECHONL: tcflag_t = 0x00000040;
const IEXTEN: tcflag_t = 0x00008000;

const VMIN = 16;
const VTIME = 17;
const TCSANOW: c_int = 0x0001;

fn out(bytes: []const u8) void {
    if (bytes.len != 0) _ = std.c.write(1, bytes.ptr, bytes.len);
}

/// An SGR mouse event (`\e[<b;x;yM` press, `...m` release). QNX terminals that report
/// mouse input use this encoding once 1000/1006 are enabled.
pub const Mouse = struct {
    x: u16,
    y: u16,
    button: u8,
    press: bool,
    wheel: bool,
};

pub const Key = union(enum) {
    up,
    down,
    left,
    right,
    enter,
    esc,
    backspace,
    tab,
    ctrl_c,
    char: u8,
    mouse: Mouse,
};

/// QNX `sys/select.h`: `__fd_mask` is `int`, `FD_SETSIZE` is 256, and `timeval` is a 64-bit
/// `time_t` plus a 32-bit `suseconds_t`.
const fd_set = extern struct { bits: [8]i32 };
const timeval = extern struct { sec: i64, usec: i32 };
extern "c" fn select(nfds: c_int, rfds: ?*fd_set, wfds: ?*fd_set, efds: ?*fd_set, tv: ?*timeval) c_int;

/// A raw-mode session on the alternate screen. `leave` is idempotent and restores both.
pub const Terminal = struct {
    fd: c_int = 0,
    saved: Termios = undefined,
    /// The raw settings, kept so escape completion can borrow a read timeout.
    raw: Termios = undefined,
    active: bool = false,
    /// Bytes read but not yet decoded: one `read` almost always carries several keys (a paste,
    /// a burst of arrows), and dropping the tail loses them.
    pending: [64]u8 = undefined,
    pending_len: usize = 0,

    /// Borrow a 100 ms read timeout (VTIME) for escape completion, then give it back.
    fn setReadTimeout(self: *Terminal, on: bool) void {
        if (!self.active) return;
        var t = self.raw;
        t.cc[VMIN] = if (on) @as(cc_t, 0) else @as(cc_t, 1);
        t.cc[VTIME] = if (on) @as(cc_t, 1) else @as(cc_t, 0);
        _ = tcsetattr(self.fd, TCSANOW, &t);
    }

    pub fn enter(fd: c_int) !Terminal {
        var t = Terminal{ .fd = fd };
        if (tcgetattr(fd, &t.saved) != 0) return error.NotATerminal;

        var raw = t.saved;
        raw.iflag &= ~(BRKINT | ICRNL | INPCK | ISTRIP | IXON);
        raw.oflag &= ~OPOST;
        raw.cflag = (raw.cflag & ~CSIZE) | CS8;
        raw.lflag &= ~(ECHO | ECHOE | ECHONL | ICANON | ISIG | IEXTEN);
        raw.cc[VMIN] = 1;
        raw.cc[VTIME] = 0;
        if (tcsetattr(fd, TCSANOW, &raw) != 0) return error.NotATerminal;

        t.raw = raw;
        t.active = true;
        // alt screen, hide cursor, clear, then report clicks (1000) with SGR coordinates (1006)
        out("\x1b[?1049h\x1b[?25l\x1b[2J\x1b[?1000h\x1b[?1006h");
        return t;
    }

    pub fn leave(self: *Terminal) void {
        if (!self.active) return;
        self.active = false;
        out("\x1b[?1006l\x1b[?1000l\x1b[?25h\x1b[?1049l"); // mouse off, cursor, normal screen
        _ = tcsetattr(self.fd, TCSANOW, &self.saved);
    }

    pub fn write(self: *Terminal, bytes: []const u8) void {
        _ = self;
        out(bytes);
    }

    /// True when a key is available within `ms` (0: do not wait). Lets the UI stay responsive
    /// while a model turn is running on another thread.
    pub fn pollKey(self: *Terminal, ms: u32) bool {
        if (self.pending_len != 0) return true;
        if (self.fd < 0 or self.fd >= 256) return false;
        var rfds = fd_set{ .bits = .{ 0, 0, 0, 0, 0, 0, 0, 0 } };
        const word: usize = @intCast(@divTrunc(self.fd, 32));
        const bit: u5 = @intCast(@mod(self.fd, 32));
        rfds.bits[word] |= @as(i32, 1) << bit;
        var tv = timeval{ .sec = @intCast(ms / 1000), .usec = @intCast((ms % 1000) * 1000) };
        return select(self.fd + 1, &rfds, null, null, &tv) > 0;
    }

    /// Blocking read of one key, buffering whatever else arrived in the same read.
    pub fn readKey(self: *Terminal) ?Key {
        while (self.pending_len == 0) {
            const n = std.c.read(self.fd, &self.pending, self.pending.len);
            if (n <= 0) return null; // EOF or error: the caller should leave
            self.pending_len = @intCast(n);
        }

        var s = self.pending[0..self.pending_len];

        // An escape sequence may be split across reads. Drain only while it is provably
        // *incomplete*, with a short timeout, so a lone ESC (or a complete sequence) never
        // blocks: the old loop's check ran only after a read that never returned.
        if (s[0] == 0x1b and !completeEscape(s)) {
            self.setReadTimeout(true);
            defer self.setReadTimeout(false);
            var tries: usize = 0;
            while (!completeEscape(s) and self.pending_len < self.pending.len and tries < 20) : (tries += 1) {
                const more = std.c.read(self.fd, self.pending[self.pending_len..].ptr, self.pending.len - self.pending_len);
                if (more <= 0) break; // timeout (100 ms) or EOF: decode what we have
                self.pending_len += @intCast(more);
                s = self.pending[0..self.pending_len];
            }
        }

        var used: usize = 1;
        const key: ?Key = blk: {
            if (s.len >= 3 and s[0] == 0x1b and s[1] == '[') {
                if (s[2] == '<') {
                    // SGR mouse: \e[<b;x;yM (or ...m on release)
                    if (parseMouse(s)) |m| {
                        used = m.consumed;
                        break :blk .{ .mouse = m.event };
                    }
                    used = s.len; // malformed: drop what we have
                    break :blk null;
                }
                used = 3;
                break :blk switch (s[2]) {
                    'A' => .up,
                    'B' => .down,
                    'C' => .right,
                    'D' => .left,
                    else => .esc,
                };
            }
            break :blk switch (s[0]) {
                0x1b => .esc,
                0x03 => .ctrl_c,
                0x0d, 0x0a => .enter,
                0x7f, 0x08 => .backspace,
                0x09 => .tab,
                else => if (s[0] >= 0x20 and s[0] < 0x7f) Key{ .char = s[0] } else null,
            };
        };

        const rest = self.pending_len - used;
        if (rest != 0) std.mem.copyForwards(u8, self.pending[0..rest], self.pending[used..]);
        self.pending_len = rest;
        return key;
    }
};

/// True when `s` holds a whole escape sequence. After `ESC [`, parameters run 0x20..0x3f and the
/// sequence ends at the first 0x40..0x7e final byte; a bare ESC is treated as complete (the read
/// timeout is what tells us nothing followed).
fn completeEscape(s: []const u8) bool {
    if (s.len == 1) return false; // maybe an ESC-prefixed sequence is on its way
    if (s[0] != 0x1b) return true;
    if (s.len >= 2 and s[1] != '[') return true; // ESC + something else: treat as complete
    var i: usize = 2;
    while (i < s.len) : (i += 1) {
        const c = s[i];
        if (c >= 0x20 and c <= 0x3f) continue;
        return c >= 0x40 and c <= 0x7e;
    }
    return false;
}

const ParsedMouse = struct { event: Mouse, consumed: usize };

/// `\e[<b;x;yM` where `b` is 0 left, 1 middle, 2 right, +32 motion, +64 wheel, low bit of the
/// terminator: `M` = press, `m` = release.
fn parseMouse(s: []const u8) ?ParsedMouse {
    var i: usize = 3;
    var fields: [3]u32 = .{ 0, 0, 0 };
    var field: usize = 0;
    var any = false;
    while (i < s.len) : (i += 1) {
        const c = s[i];
        if (c >= '0' and c <= '9') {
            fields[field] = fields[field] * 10 + (c - '0');
            any = true;
            continue;
        }
        if (c == ';') {
            if (field == 2) return null;
            field += 1;
            continue;
        }
        if (c == 'M' or c == 'm') {
            if (!any or field != 2) return null;
            const b = fields[0];
            return .{
                .event = .{
                    .button = @intCast(b & 3),
                    .x = @intCast(@min(fields[1], std.math.maxInt(u16))),
                    .y = @intCast(@min(fields[2], std.math.maxInt(u16))),
                    .press = c == 'M',
                    .wheel = (b & 64) != 0,
                },
                .consumed = i + 1,
            };
        }
        return null;
    }
    return null;
}

/// Shorthand for the byte a decoder returns, for `switch` readability in the caller.
pub fn isQuit(k: Key) bool {
    return switch (k) {
        .esc, .ctrl_c => true,
        .char => |c| c == 'q',
        else => false,
    };
}
