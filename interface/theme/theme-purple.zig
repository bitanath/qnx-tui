//! `theme-purple.ts` — Queen's `defaultTheme` (name "purple").

const theme = @import("theme.zig");

pub const purple: theme.Theme = .{
    .name = "purple",
    .border = .{ .color = theme.hex("#4B5563"), .focus_color = theme.hex("#8B5CF6"), .style = .rounded },
    .colors = .{
        .accent = theme.hex("#8B5CF6"),
        .accent_foreground = theme.hex("#FFFFFF"),
        .background = theme.hex("#000000"),
        .border = theme.hex("#4B5563"),
        .@"error" = theme.hex("#EF4444"),
        .@"error_foreground" = theme.hex("#FFFFFF"),
        .focus_ring = theme.hex("#8B5CF6"),
        .foreground = theme.hex("#FFFFFF"),
        .info = theme.hex("#3B82F6"),
        .info_foreground = theme.hex("#FFFFFF"),
        .muted = theme.hex("#374151"),
        .muted_foreground = theme.hex("#9CA3AF"),
        .primary = theme.hex("#7C3AED"),
        .primary_foreground = theme.hex("#FFFFFF"),
        .secondary = theme.hex("#6B7280"),
        .secondary_foreground = theme.hex("#FFFFFF"),
        .selection = theme.hex("#7C3AED"),
        .selection_foreground = theme.hex("#FFFFFF"),
        .success = theme.hex("#10B981"),
        .success_foreground = theme.hex("#FFFFFF"),
        .warning = theme.hex("#F59E0B"),
        .warning_foreground = theme.hex("#000000"),
    },
    .typography = theme.default_typography,
};
