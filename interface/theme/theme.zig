const std = @import("std");

pub const BorderStyle = enum { single, double, rounded, heavy };

pub const Rgb = struct {
    r: u8,
    g: u8,
    b: u8,

    pub fn rgba(self: Rgb) [4]u8 {
        return .{ self.r, self.g, self.b, 255 };
    }
};

fn nibble(c: u8) u8 {
    return switch (c) {
        '0'...'9' => c - '0',
        'a'...'f' => c - 'a' + 10,
        'A'...'F' => c - 'A' + 10,
        else => unreachable,
    };
}

pub fn hex(comptime s: []const u8) Rgb {
    if (s.len != 7 or s[0] != '#') @compileError("hex colour must look like #rrggbb");
    return .{
        .r = nibble(s[1]) * 16 + nibble(s[2]),
        .g = nibble(s[3]) * 16 + nibble(s[4]),
        .b = nibble(s[5]) * 16 + nibble(s[6]),
    };
}

pub const Colors = struct {
    primary: Rgb,
    primary_foreground: Rgb,
    secondary: Rgb,
    secondary_foreground: Rgb,
    accent: Rgb,
    accent_foreground: Rgb,
    success: Rgb,
    success_foreground: Rgb,
    warning: Rgb,
    warning_foreground: Rgb,
    @"error": Rgb,
    @"error_foreground": Rgb,
    info: Rgb,
    info_foreground: Rgb,
    background: Rgb,
    foreground: Rgb,
    muted: Rgb,
    muted_foreground: Rgb,
    border: Rgb,
    focus_ring: Rgb,
    selection: Rgb,
    selection_foreground: Rgb,
};

pub const Spacing = struct {
    pub const scales = [_]usize{ 0, 1, 2, 3, 4, 6, 8 };

    pub fn at(scale: usize) usize {
        for (scales) |s| if (s == scale) return s;
        return 0;
    }
};

pub const Typography = struct {
    base: []const u8,
    bold: bool,
    lg: []const u8,
    sm: []const u8,
    xl: []const u8,
};

pub const Border = struct {
    style: BorderStyle,
    color: Rgb,
    focus_color: Rgb,
};

pub const Theme = struct {
    name: []const u8,
    colors: Colors,
    typography: Typography,
    border: Border,
};

pub const default_typography: Typography = .{ .base = "", .bold = true, .lg = "bold", .sm = "dim", .xl = "bold" };

pub const classic = @import("theme-default.zig").classic;
pub const purple = @import("theme-purple.zig").purple;
pub const gruvbox = @import("theme-gruvbox.zig").gruvbox;
pub const nord = @import("theme-nord.zig").nord;
pub const catppuccin = @import("theme-catppuccin.zig").catppuccin;
pub const tokyo_night = @import("theme-tokyo-night.zig").tokyo_night;

pub const themes = [_]Theme{ classic, purple, gruvbox, nord, catppuccin, tokyo_night };

pub const DEFAULT_THEME_NAME = classic.name;

pub fn themeByName(name: []const u8) Theme {
    for (themes) |t| if (std.mem.eql(u8, t.name, name)) return t;
    return classic;
}

pub const default = classic;
