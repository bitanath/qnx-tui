const dsl = @import("dsl");

pub const Pair = struct { key: []const u8, value: []const u8 };

pub const Options = struct {
    pairs: []const Pair,
    key_fg: dsl.Color,
    value_fg: dsl.Color,
    gap: u32 = 1,
    pair_gap: u32 = 2,
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, options: Options) !dsl.Node {
    const row = try g.node(.box, parent, index);
    try g.setFlexDirection(row, .row);
    try g.setFlexShrink(row, 0);

    var child: u32 = 0;
    for (options.pairs, 0..) |pair, i| {
        if (i != 0) {
            const spacer = try g.node(.box, row, child);
            child += 1;
            try g.setWidth(spacer, dsl.Dim.cells(@floatFromInt(options.pair_gap)));
            try g.setFlexShrink(spacer, 0);
        }
        const k = try g.node(.text, row, child);
        child += 1;
        try g.setFgText(k, pair.key, options.key_fg);

        if (options.gap > 0) {
            const spacer = try g.node(.box, row, child);
            child += 1;
            try g.setWidth(spacer, dsl.Dim.cells(@floatFromInt(options.gap)));
            try g.setFlexShrink(spacer, 0);
        }

        const value = try g.node(.text, row, child);
        child += 1;
        try g.setFgText(value, pair.value, options.value_fg);
    }
    return row;
}
