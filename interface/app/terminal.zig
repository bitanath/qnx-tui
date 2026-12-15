const std = @import("std");

const TIOCGWINSZ: c_ulong = 0x40087468;
// sys/ioctl.h: #define TIOCSTI _IOW('t', 114, char) -> simulate terminal input.
const TIOCSTI: c_ulong = 0x80017472;
extern "c" fn ioctl(fd: c_int, request: c_ulong, ...) c_int;
extern "c" fn isatty(fd: c_int) c_int;
extern "c" fn open(path: [*:0]const u8, oflag: c_int, ...) c_int;
const O_RDWR: c_int = 2;

pub fn isTty(fd: c_int) bool {
    return isatty(fd) == 1;
}

pub fn openTty() ?c_int {
    const fd = open("/dev/tty", O_RDWR);
    return if (fd >= 0) fd else null;
}

/// Push `bytes` into the terminal's input queue (`TIOCSTI`) so the shell sees
/// them as typed input after this process exits. Call this only once raw mode
/// has been restored (post-`leave`). Returns false if nothing could be injected.
pub fn injectInput(fd: c_int, bytes: []const u8) bool {
    if (fd < 0 or bytes.len == 0) return false;
    var any = false;
    for (bytes) |b| {
        var ch: u8 = b;
        if (ioctl(fd, TIOCSTI, @as(*anyopaque, @ptrCast(&ch))) == 0) any = true else return any;
    }
    return any;
}

pub const winsize = extern struct { row: u16, col: u16, xpixel: u16, ypixel: u16 };
pub const Size = struct { w: u32, h: u32 };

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
    ctrl_q,
    ctrl_t,
    char: u8,
    mouse: Mouse,
    ignore, // an unrecognised (but complete) escape sequence: consume, do nothing
};

const fd_set = extern struct { bits: [8]i32 };
const timeval = extern struct { sec: i64, usec: i32 };
extern "c" fn select(nfds: c_int, rfds: ?*fd_set, wfds: ?*fd_set, efds: ?*fd_set, tv: ?*timeval) c_int;

pub const Terminal = struct {
    fd: c_int = 0,
    saved: Termios = undefined,
    raw: Termios = undefined,
    active: bool = false,
    pending: [64]u8 = undefined,
    pending_len: usize = 0,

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
        out("\x1b[?1049h\x1b[?25l\x1b[2J\x1b[?1000h\x1b[?1006h");
        return t;
    }

    pub fn leave(self: *Terminal) void {
        if (!self.active) return;
        self.active = false;
        out("\x1b[?1006l\x1b[?1000l\x1b[?25h\x1b[?1049l");
        _ = tcsetattr(self.fd, TCSANOW, &self.saved);
    }

    pub fn write(self: *Terminal, bytes: []const u8) void {
        _ = self;
        out(bytes);
    }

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

    pub fn readKey(self: *Terminal) ?Key {
        while (self.pending_len == 0) {
            const n = std.c.read(self.fd, &self.pending, self.pending.len);
            if (n <= 0) return null;
            self.pending_len = @intCast(n);
        }

        var s = self.pending[0..self.pending_len];

        if (s[0] == 0x1b and !completeEscape(s)) {
            self.setReadTimeout(true);
            defer self.setReadTimeout(false);
            var tries: usize = 0;
            while (!completeEscape(s) and self.pending_len < self.pending.len and tries < 20) : (tries += 1) {
                const more = std.c.read(self.fd, self.pending[self.pending_len..].ptr, self.pending.len - self.pending_len);
                if (more <= 0) break;
                self.pending_len += @intCast(more);
                s = self.pending[0..self.pending_len];
            }
        }

        var used: usize = 1;
        const key: ?Key = blk: {
            if (s.len >= 2 and s[0] == 0x1b and s[1] == '[') {
                if (s.len >= 3 and s[2] == '<') {
                    if (parseMouse(s)) |m| {
                        used = m.consumed;
                        break :blk .{ .mouse = m.event };
                    }
                    used = s.len;
                    break :blk null;
                }
                // CSI: scan to the final byte (0x40..0x7e).
                var f: usize = 2;
                while (f < s.len and (s[f] < 0x40 or s[f] > 0x7e)) : (f += 1) {}
                if (f >= s.len) {
                    used = s.len;
                    break :blk Key.ignore;
                }
                used = f + 1;
                break :blk switch (s[f]) {
                    'A' => .up,
                    'B' => .down,
                    'C' => .right,
                    'D' => .left,
                    'u', '~' => enter_key: {
                        var end: usize = 2;
                        while (end < f and std.ascii.isDigit(s[end])) : (end += 1) {}
                        const code = std.fmt.parseInt(u32, s[2..end], 10) catch 0;
                        break :enter_key if (code == 13 or code == 57414) Key.enter else Key.ignore;
                    },
                    else => Key.ignore, // home/end/pgup/… : consume, don't quit
                };
            }
            // SS3 (application cursor keys): st-256color sends ESC O A/B/C/D for arrows.
            if (s.len >= 3 and s[0] == 0x1b and s[1] == 'O') {
                used = 3;
                break :blk switch (s[2]) {
                    'A' => .up,
                    'B' => .down,
                    'C' => .right,
                    'D' => .left,
                    'M' => .enter,
                    else => Key.ignore,
                };
            }
            break :blk switch (s[0]) {
                0x1b => .esc,
                0x03 => .ctrl_c,
                0x11 => .ctrl_q,
                0x14 => .ctrl_t,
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

fn completeEscape(s: []const u8) bool {
    if (s.len == 1) return false;
    if (s[0] != 0x1b) return true;
    if (s[1] == 'O') return s.len >= 3; // SS3 needs one more byte (ESC O <final>)
    if (s[1] != '[') return true;
    var i: usize = 2;
    while (i < s.len) : (i += 1) {
        const c = s[i];
        if (c >= 0x20 and c <= 0x3f) continue;
        return c >= 0x40 and c <= 0x7e;
    }
    return false;
}

const ParsedMouse = struct { event: Mouse, consumed: usize };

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

pub fn isQuit(k: Key) bool {
    return switch (k) {
        .esc, .ctrl_c, .ctrl_q => true,
        .char => |c| c == 'q',
        else => false,
    };
}
