const config = @import("config.zig");

pub const fields = config.fields;
pub const build_components = config.build_components;
pub const get_components = config.get_components;

pub const log_level = .warn;

pub const tables: []const config.Table = &.{
    .{
        .fields = &.{
            "grapheme_break",
            "east_asian_width",
            "general_category",
            "is_default_ignorable",
        },
    },
    .{
        .fields = &.{
            "wcwidth_zero_in_grapheme",
        },
    },
};
