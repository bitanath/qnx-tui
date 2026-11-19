//! Port of Queen's `tui/src/utils/table-spec.ts` — the shared table shape.

const std = @import("std");

pub const Align = enum { left, right, center };

pub const StatItem = struct { key: []const u8, value: []const u8 };

pub const TableSpec = struct {
    title: []const u8,
    columns: []const []const u8,
    aligns: ?[]const Align = null,
    rows: []const []const []const u8,
    stats: ?[]const StatItem = null,
};
