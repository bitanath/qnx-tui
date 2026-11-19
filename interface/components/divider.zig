//! `divider` — a one-row horizontal rule.
//!
//! Drawn as a box carrying a border on one edge only, so the rule uses OpenTUI's real
//! border glyphs (and its width comes from the parent's layout, like any box).

const dsl = @import("dsl");

pub const Options = struct {
    color: dsl.Color,
    /// Which edges carry the rule. Default: the top edge (`OT_BORDER_TOP`).
    sides: u32 = 0x8,
    style: dsl.BorderStyle = .single,
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, options: Options) !dsl.Node {
    const h = try g.node(.box, parent, index);
    try g.setHeight(h, dsl.Dim.cells(1));
    // A rule is decoration: never let a tight column squeeze it away.
    try g.setFlexShrink(h, 0);
    try g.border(h, options.color, options.sides, options.style);
    return h;
}
