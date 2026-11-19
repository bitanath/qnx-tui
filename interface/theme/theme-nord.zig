//! `theme-nord.ts`.

const theme = @import("theme.zig");

pub const nord: theme.Theme = .{
    .name = "nord",
    .border = .{ .color = theme.hex("#4c566a"), .focus_color = theme.hex("#88c0d0"), .style = .rounded },
    .colors = .{
        .accent = theme.hex("#81a1c1"),
        .accent_foreground = theme.hex("#2e3440"),
        .background = theme.hex("#2e3440"),
        .border = theme.hex("#4c566a"),
        .@"error" = theme.hex("#bf616a"),
        .@"error_foreground" = theme.hex("#2e3440"),
        .focus_ring = theme.hex("#88c0d0"),
        .foreground = theme.hex("#d8dee9"),
        .info = theme.hex("#5e81ac"),
        .info_foreground = theme.hex("#eceff4"),
        .muted = theme.hex("#3b4252"),
        .muted_foreground = theme.hex("#7b88a1"),
        .primary = theme.hex("#88c0d0"),
        .primary_foreground = theme.hex("#2e3440"),
        .secondary = theme.hex("#3b4252"),
        .secondary_foreground = theme.hex("#e5e9f0"),
        .selection = theme.hex("#b48ead"),
        .selection_foreground = theme.hex("#2e3440"),
        .success = theme.hex("#a3be8c"),
        .success_foreground = theme.hex("#2e3440"),
        .warning = theme.hex("#ebcb8b"),
        .warning_foreground = theme.hex("#2e3440"),
    },
    .typography = theme.default_typography,
};
