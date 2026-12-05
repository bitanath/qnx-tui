pub const status_bar = @import("status_bar.zig");
pub const toaster = @import("toaster.zig");
pub const gauge = @import("gauge.zig");
pub const heatmap = @import("heatmap.zig");
pub const sparkline = @import("sparkline.zig");
pub const grouped_bars = @import("grouped_bars.zig");
pub const bar_chart = @import("bar_chart.zig");
pub const line_chart = @import("line_chart.zig");
pub const pie_chart = @import("pie_chart.zig");
pub const dither_area_chart = @import("dither_area_chart.zig");
pub const dither_bar_chart = @import("dither_bar_chart.zig");
pub const dither_line_chart = @import("dither_line_chart.zig");
pub const dither_pie_chart = @import("dither_pie_chart.zig");
pub const dither_radar_chart = @import("dither_radar_chart.zig");
pub const dither_sparkline = @import("dither_sparkline.zig");
pub const chart_panel = @import("chart_panel.zig");
pub const theme_modal = @import("theme_modal.zig");
pub const login_card = @import("login_card.zig");
pub const answer_modal = @import("answer_modal.zig");

//MARK: - Container for all components in HTML: tag -> builder. Re-exported so generated views call `ui.registry.build(...)`.
pub const registry = @import("registry.zig");
pub const build = registry.build;
pub const decorateBox = registry.decorateBox;
