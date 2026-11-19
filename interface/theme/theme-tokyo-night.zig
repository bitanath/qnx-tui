//! `theme-tokyo-night.ts`.

const theme = @import("theme.zig");

pub const tokyo_night: theme.Theme = .{
    .name = "tokyo-night",
    .border = .{ .color = theme.hex("#3b4261"), .focus_color = theme.hex("#7aa2f7"), .style = .rounded },
    .colors = .{
        .accent = theme.hex("#bb9af7"),
        .accent_foreground = theme.hex("#1a1b26"),
        .background = theme.hex("#1a1b26"),
        .border = theme.hex("#3b4261"),
        .@"error" = theme.hex("#f7768e"),
        .@"error_foreground" = theme.hex("#1a1b26"),
        .focus_ring = theme.hex("#7aa2f7"),
        .foreground = theme.hex("#c0caf5"),
        .info = theme.hex("#7dcfff"),
        .info_foreground = theme.hex("#1a1b26"),
        .muted = theme.hex("#292e42"),
        .muted_foreground = theme.hex("#565f89"),
        .primary = theme.hex("#7aa2f7"),
        .primary_foreground = theme.hex("#1a1b26"),
        .secondary = theme.hex("#24283b"),
        .secondary_foreground = theme.hex("#c0caf5"),
        .selection = theme.hex("#bb9af7"),
        .selection_foreground = theme.hex("#1a1b26"),
        .success = theme.hex("#9ece6a"),
        .success_foreground = theme.hex("#1a1b26"),
        .warning = theme.hex("#e0af68"),
        .warning_foreground = theme.hex("#1a1b26"),
    },
    .typography = theme.default_typography,
};
