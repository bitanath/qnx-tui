//! `theme-gruvbox.ts`.

const theme = @import("theme.zig");

pub const gruvbox: theme.Theme = .{
    .name = "gruvbox",
    .border = .{ .color = theme.hex("#665c54"), .focus_color = theme.hex("#fabd2f"), .style = .rounded },
    .colors = .{
        .accent = theme.hex("#b8bb26"),
        .accent_foreground = theme.hex("#282828"),
        .background = theme.hex("#282828"),
        .border = theme.hex("#665c54"),
        .@"error" = theme.hex("#fb4934"),
        .@"error_foreground" = theme.hex("#282828"),
        .focus_ring = theme.hex("#fabd2f"),
        .foreground = theme.hex("#ebdbb2"),
        .info = theme.hex("#83a598"),
        .info_foreground = theme.hex("#282828"),
        .muted = theme.hex("#3c3836"),
        .muted_foreground = theme.hex("#a89984"),
        .primary = theme.hex("#fabd2f"),
        .primary_foreground = theme.hex("#282828"),
        .secondary = theme.hex("#3c3836"),
        .secondary_foreground = theme.hex("#ebdbb2"),
        .selection = theme.hex("#d3869b"),
        .selection_foreground = theme.hex("#282828"),
        .success = theme.hex("#b8bb26"),
        .success_foreground = theme.hex("#282828"),
        .warning = theme.hex("#fabd2f"),
        .warning_foreground = theme.hex("#282828"),
    },
    .typography = theme.default_typography,
};
