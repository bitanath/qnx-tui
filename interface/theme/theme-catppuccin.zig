//! `theme-catppuccin.ts`.

const theme = @import("theme.zig");

pub const catppuccin: theme.Theme = .{
    .name = "catppuccin",
    .border = .{ .color = theme.hex("#585b70"), .focus_color = theme.hex("#cba6f7"), .style = .rounded },
    .colors = .{
        .accent = theme.hex("#89b4fa"),
        .accent_foreground = theme.hex("#1e1e2e"),
        .background = theme.hex("#1e1e2e"),
        .border = theme.hex("#585b70"),
        .@"error" = theme.hex("#f38ba8"),
        .@"error_foreground" = theme.hex("#1e1e2e"),
        .focus_ring = theme.hex("#cba6f7"),
        .foreground = theme.hex("#cdd6f4"),
        .info = theme.hex("#89dceb"),
        .info_foreground = theme.hex("#1e1e2e"),
        .muted = theme.hex("#313244"),
        .muted_foreground = theme.hex("#a6adc8"),
        .primary = theme.hex("#cba6f7"),
        .primary_foreground = theme.hex("#1e1e2e"),
        .secondary = theme.hex("#313244"),
        .secondary_foreground = theme.hex("#cdd6f4"),
        .selection = theme.hex("#f5c2e7"),
        .selection_foreground = theme.hex("#1e1e2e"),
        .success = theme.hex("#a6e3a1"),
        .success_foreground = theme.hex("#1e1e2e"),
        .warning = theme.hex("#f9e2af"),
        .warning_foreground = theme.hex("#1e1e2e"),
    },
    .typography = theme.default_typography,
};
