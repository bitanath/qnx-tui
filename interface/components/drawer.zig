const std = @import("std");
const dsl = @import("dsl");

pub const Edge = enum { left, right, top, bottom };

pub const Options = struct {
    title: []const u8,
    subtitle: ?[]const u8 = null,
    edge: Edge = .right,
    size: usize = 30,
    cols: usize = 80,
    rows: usize = 24,
    background: dsl.Color,
    border: dsl.Color,
    primary: dsl.Color,
    foreground: dsl.Color,
    muted: dsl.Color,
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, o: Options) !dsl.Node {
    const overlay = try g.node(.box, parent, index);
    try g.setPositionAbsolute(overlay);
    try g.setZIndex(overlay, 80);
    try g.setWidth(overlay, dsl.Dim.cells(@floatFromInt(o.cols)));
    try g.setHeight(overlay, dsl.Dim.cells(@floatFromInt(o.rows)));

    switch (o.edge) {
        .left, .right => {
            try g.setFlexDirection(overlay, .row);
            try g.setJustifyContent(overlay, if (o.edge == .left) .flex_start else .flex_end);
        },
        .top, .bottom => {
            try g.setFlexDirection(overlay, .column);
            try g.setJustifyContent(overlay, if (o.edge == .top) .flex_start else .flex_end);
        },
    }

    const panel = try g.node(.box, overlay, 0);
    try g.setZIndex(panel, 81);
    switch (o.edge) {
        .left, .right => {
            try g.setWidth(panel, dsl.Dim.cells(@floatFromInt(o.size)));
            try g.setHeight(panel, dsl.Dim.cells(@floatFromInt(o.rows)));
            try g.setFlexDirection(panel, .column);
        },
        .top, .bottom => {
            try g.setHeight(panel, dsl.Dim.cells(@floatFromInt(o.size)));
            try g.setFlexDirection(panel, .column);
        },
    }
    try g.border(panel, o.border, 15, .rounded);
    try g.fill(panel, o.background);
    try g.setPadding(panel, .horizontal, 1);

    const title = try g.node(.text, panel, 0);
    try g.setFgAttrText(title, o.title, o.primary, dsl.Attr.bold);
    if (o.subtitle) |s| {
        const sub = try g.node(.text, panel, 1);
        try g.setFgText(sub, s, o.muted);
    }
    return panel;
}
