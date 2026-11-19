//! Theme types and the registry (port of `tui/src/theme/types.ts` + `themes.ts`).
//!
//! Each palette lives in its own file next to this one, named after Queen's TS file:
//! `classic.zig` (`theme-default.ts`), `purple.zig`, `gruvbox.zig`, `nord.zig`,
//! `catppuccin.zig`, `tokyo_night.zig`.
//!
//! Dependency-free on purpose: this must compile for QNX (`other`), so it does not import the
//! OpenTUI module. `Rgb` converts at the substrate edge.

const std = @import("std");

pub const BorderStyle = enum { single, double, rounded, heavy };

pub const Rgb = struct {
    r: u8,
    g: u8,
    b: u8,

    /// `[r, g, b, 255]` for `ui.rgb(...)`.
    pub fn rgba(self: Rgb) [4]u8 {
        return .{ self.r, self.g, self.b, 255 };
    }
};

fn nibble(c: u8) u8 {
    return switch (c) {
        '0'...'9' => c - '0',
        'a'...'f' => c - 'a' + 10,
        'A'...'F' => c - 'A' + 10,
        // Comptime-only input: a bad digit is a compile error. (`@compileError` here would
        // fire during analysis of the prong itself, so `unreachable` is what we want.)
        else => unreachable,
    };
}

/// Parse `#rrggbb` at comptime. Nibble arithmetic rather than `std.fmt.parseInt`: a palette
/// has ~22 colours and `parseInt` blows the comptime branch quota.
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

/// `{ 0: 0, 1: 1, 2: 2, 3: 3, 4: 4, 6: 6, 8: 8 }` — lookup by scale.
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

/// Shared typography tokens (identical across Queen's themes).
pub const default_typography: Typography = .{ .base = "", .bold = true, .lg = "bold", .sm = "dim", .xl = "bold" };

// ---- the palettes ---------------------------------------------------------

pub const classic = @import("theme-default.zig").classic;
pub const purple = @import("theme-purple.zig").purple;
pub const gruvbox = @import("theme-gruvbox.zig").gruvbox;
pub const nord = @import("theme-nord.zig").nord;
pub const catppuccin = @import("theme-catppuccin.zig").catppuccin;
pub const tokyo_night = @import("theme-tokyo-night.zig").tokyo_night;

/// `theme/themes.ts` registry order.
pub const themes = [_]Theme{ classic, purple, gruvbox, nord, catppuccin, tokyo_night };

/// `themes.ts` — `DEFAULT_THEME_NAME`.
pub const DEFAULT_THEME_NAME = classic.name;

/// `themes.ts` — `themeByName`: the named theme, else the classic default.
pub fn themeByName(name: []const u8) Theme {
    for (themes) |t| if (std.mem.eql(u8, t.name, name)) return t;
    return classic;
}

/// The default theme, by name.
pub const default = classic;
