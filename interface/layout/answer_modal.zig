//! `answer_modal` — the answer view: prose, table(s), search cards, a detail, a matrix, or
//! a pending spinner. Port of Queen's `interface/answer-modal.tsx` (composed).

const std = @import("std");
const dsl = @import("dsl");
const components = @import("components");

pub const Column = struct { header: []const u8 };
pub const Table = struct { columns: []const []const u8, rows: []const []const []const u8 };

pub const View = struct {
    title: []const u8,
    markdown: ?[]const u8 = null,
    table: ?Table = null,
    tables: ?[]const Table = null,
    results: ?[]const components.search_results.Result = null,
    detail: ?components.detail_view.Detail = null,
    matrix: ?struct {
        row_labels: []const []const u8,
        col_labels: []const []const u8,
        data: []const []const f64,
    } = null,
    pending: ?[]const u8 = null,
};

pub const Options = struct {
    view: View,
    cols: usize,
    rows: usize,
    background: dsl.Color,
    focus_ring: dsl.Color,
    primary: dsl.Color,
    foreground: dsl.Color,
    muted: dsl.Color,
    border: dsl.Color,
    success: dsl.Color,
    warning: dsl.Color,
    error_fg: dsl.Color,
    info: dsl.Color,
    secondary: dsl.Color,
    accent: dsl.Color,
    badge_fg: dsl.Color,
};

fn tableNode(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, t: Table, o: Options) !void {
    const cols = try arena.alloc(components.wrap_table.Column, t.columns.len);
    for (t.columns, 0..) |c, i| cols[i] = .{ .header = c };
    _ = try components.wrap_table.build(g, parent, index, arena, .{
        .columns = cols,
        .rows = t.rows,
        .total_width = @min(o.cols -| 8, 72),
        .border_color = o.border,
        .primary = o.primary,
        .foreground = o.foreground,
        .muted = o.muted,
        .success = o.success,
        .warning = o.warning,
        .error_fg = o.error_fg,
    });
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !void {
    const m = try components.modal.build(g, parent, index, arena, .{
        .title = o.view.title,
        .width = @min(o.cols, 76),
        .height = @min(o.rows, 26),
        .cols = o.cols,
        .rows = o.rows,
        .background = o.background,
        .focus_ring = o.focus_ring,
        .primary = o.primary,
    });
    const body = m.panel;
    var c: u32 = 1;

    if (o.view.pending) |p| {
        _ = try components.spinner.build(g, body, c, arena, .{ .label = p, .default_color = o.muted });
        c += 1;
    }
    if (o.view.markdown) |md| {
        _ = components.markdown.build(g, body, c, arena, .{ .content = md }) catch {};
        c += 1;
    }
    if (o.view.table) |t| {
        try tableNode(g, body, c, arena, t, o);
        c += 1;
    }
    if (o.view.tables) |ts| {
        for (ts) |t| {
            try tableNode(g, body, c, arena, t, o);
            c += 1;
        }
    }
    if (o.view.results) |rs| {
        _ = try components.search_results.build(g, body, c, arena, .{
            .results = rs,
            .info = o.info,
            .secondary = o.secondary,
            .success = o.success,
            .border = o.border,
            .focus_ring = o.focus_ring,
            .primary = o.primary,
            .foreground = o.foreground,
            .muted = o.muted,
            .warning = o.warning,
            .warning_fg = o.badge_fg,
            .badge_fg = o.badge_fg,
        });
        c += 1;
    }
    if (o.view.detail) |d| {
        _ = try components.detail_view.build(g, body, c, arena, .{
            .detail = d,
            .heading_colors = &.{ o.accent, o.info, o.success, o.warning, o.error_fg, o.secondary },
            .speaker_colors = &.{ o.success, o.warning, o.info },
            .key_fg = o.muted,
            .value_fg = o.foreground,
            .border = o.border,
            .foreground = o.foreground,
            .muted = o.muted,
        });
        c += 1;
    }
    if (o.view.matrix) |mx| {
        _ = try components.matrix.build(g, body, c, arena, .{
            .row_labels = mx.row_labels,
            .col_labels = mx.col_labels,
            .data = mx.data,
            .total_width = @min(o.cols -| 8, 72),
            .primary = o.primary,
            .success = o.success,
            .error_fg = o.error_fg,
            .muted = o.muted,
        });
    }
}
