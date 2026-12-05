const dsl = @import("dsl");

pub const Options = struct {
    columns: u32 = 2,
    gap: u32 = 1,
    cell_width: ?u32 = null,
};

// MARK: - A flex-wrap row. Cells place themselves by their own width; `cell_width` sizes each child when the transpiler path cannot
pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, o: Options) !dsl.Node {
    _ = o.columns;
    const row = try g.node(.box, parent, index);
    try g.setFlexDirection(row, .row);
    try g.style(row, 0, 7, 0, 0, 1, 0); // flex-wrap: wrap
    try g.setGap(row, .all, @floatFromInt(o.gap));
    try g.setFlexGrow(row, 1);
    return row;
}
