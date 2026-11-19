//! `theme-default.ts` — Queen's default: "dark · warm orange + purple".

const theme = @import("theme.zig");

pub const classic: theme.Theme = .{
    .name = "default",
    .border = .{
        .color = theme.hex("#808080"),
        .focus_color = theme.hex("#9d7cd8"),
        .style = .rounded,
    },
    .colors = .{
        .accent = theme.hex("#9d7cd8"),
        .accent_foreground = theme.hex("#0a0a0a"),
        .background = theme.hex("#0a0a0a"),
        .border = theme.hex("#808080"),
        .@"error" = theme.hex("#e06c75"),
        .@"error_foreground" = theme.hex("#0a0a0a"),
        .focus_ring = theme.hex("#9d7cd8"),
        .foreground = theme.hex("#eeeeee"),
        .info = theme.hex("#56b6c2"),
        .info_foreground = theme.hex("#0a0a0a"),
        .muted = theme.hex("#050505"),
        .muted_foreground = theme.hex("#808080"),
        .primary = theme.hex("#fab283"),
        .primary_foreground = theme.hex("#0a0a0a"),
        .secondary = theme.hex("#151515"),
        .secondary_foreground = theme.hex("#eeeeee"),
        .selection = theme.hex("#fab283"),
        .selection_foreground = theme.hex("#0a0a0a"),
        .success = theme.hex("#7fd88f"),
        .success_foreground = theme.hex("#0a0a0a"),
        .warning = theme.hex("#f5a742"),
        .warning_foreground = theme.hex("#0a0a0a"),
    },
    .typography = theme.default_typography,
};
