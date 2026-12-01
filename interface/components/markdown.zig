const std = @import("std");
const dsl = @import("dsl");
const tf = @import("table_format");

pub const Options = struct {
    content: []const u8,
    accent: dsl.Color = dsl.rgb(0xfa, 0xb2, 0x83, 0xff),
    foreground: dsl.Color = dsl.rgb(0xee, 0xee, 0xee, 0xff),
    muted: dsl.Color = dsl.rgb(0x80, 0x80, 0x80, 0xff),
};

const none: u32 = std.math.maxInt(u32);

fn ix(v: u32) usize {
    return @intCast(v);
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !u32 {
    const doc = try g.ctx.createMarkdown(.{});
    _ = try g.ctx.markdownCall(doc, .{ .set = o.content });
    _ = try g.ctx.markdownCall(doc, .{ .finish = {} });

    const probe = try g.ctx.markdownReadChanges(doc, 0);
    if (probe.count == 0) return 0;
    const read = try g.ctx.markdownReadChanges(doc, probe.count);

    const Block = @TypeOf(read.changes[0].block);
    const n = read.changes.len;

    const idx = try arena.alloc(u32, n);
    const blk = try arena.alloc(Block, n);
    var max_index: u32 = 0;
    for (read.changes, 0..) |ch, i| {
        idx[i] = ch.index;
        blk[i] = ch.block;
        max_index = @max(max_index, ch.index);
    }

    const pos = try arena.alloc(u32, max_index + 1);
    @memset(pos, none);
    for (idx, 0..) |bi, i| pos[bi] = @intCast(i);

    const nodes = try arena.alloc(?dsl.Node, n);
    @memset(nodes, null);
    const slots = try arena.alloc(dsl.Node, n);
    const next_child = try arena.alloc(u32, n);
    @memset(next_child, 0);
    const items_before = try arena.alloc(u32, n);
    @memset(items_before, 0);

    var root_child: u32 = index;
    var count: u32 = 0;

    for (blk, 0..) |b, i| {
        const fg = if (insideQuote(pos, blk, i)) o.muted else o.foreground;

        var attach: dsl.Node = parent;
        var at: u32 = root_child;
        const parent_in_tree = b.parent_index <= max_index and pos[b.parent_index] != none;
        if (parent_in_tree) {
            const pp = ix(pos[b.parent_index]);
            attach = slots[pp];
            at = next_child[pp];
        }

        switch (b.kind) {
            .table => {
                const node = try g.node(.text, attach, at);
                try g.setFlexShrink(node, 0);
                try g.setFgText(node, try renderTable(g, arena, doc, pos, blk, i), fg);
                nodes[i] = node;
                count += 1;
                if (parent_in_tree) next_child[ix(pos[b.parent_index])] += 1 else root_child += 1;
                continue;
            },
            .table_row, .table_cell => continue,

            .rule => {
                const node = try g.node(.text, attach, at);
                try g.setFlexShrink(node, 0);
                try g.setFgText(node, "────────────────────────────────────────────────", o.muted);
                nodes[i] = node;
            },

            .list => {
                const node = try g.node(.box, attach, at);
                try g.setFlexDirection(node, .column);
                try g.setFlexShrink(node, 0);
                nodes[i] = node;
                slots[i] = node;
            },

            .item => {
                const node = try g.node(.box, attach, at);
                try g.setFlexDirection(node, .row);
                try g.setFlexShrink(node, 0);
                try g.setGap(node, .all, 1);
                nodes[i] = node;

                const lp = ix(pos[b.parent_index]);
                const marker = if (blk[lp].flags.ordered)
                    try std.fmt.allocPrint(arena, "{d}.", .{blk[lp].payload[0] + items_before[lp]})
                else
                    "•";
                items_before[lp] += 1;

                const mark = try g.node(.text, node, 0);
                try g.setFlexShrink(mark, 0);
                try g.setFgText(mark, marker, o.accent);

                const inner = try g.node(.box, node, 1);
                try g.setFlexDirection(inner, .column);
                try g.setFlexGrow(inner, 1);
                slots[i] = inner;
            },

            .quote => {
                const node = try g.node(.box, attach, at);
                try g.setFlexDirection(node, .column);
                try g.setFlexShrink(node, 0);
                try g.setPadding(node, .left, 2);
                nodes[i] = node;
                slots[i] = node;
            },

            .code => {
                const box = try g.node(.box, attach, at);
                try g.setFlexDirection(box, .column);
                try g.setFlexShrink(box, 0);
                try g.setPadding(box, .left, 2);
                try g.fill(box, dsl.rgb(0x15, 0x15, 0x15, 0xff));
                const text = try g.node(.text, box, 0);
                const leaf = try g.ctx.markdownReadLeaf(doc, idx[i]);
                try g.setFgText(text, try arena.dupe(u8, leaf.leaf.bytes.items), o.muted);
                nodes[i] = box;
            },

            .heading, .paragraph, .html => {
                const level: u32 = if (b.kind == .heading) b.payload[0] else 0;
                const node = try g.node(.text, attach, at);
                try g.setFlexShrink(node, 0);
                try setRuns(g, node, arena, doc, idx[i], if (b.kind == .heading) o.accent else fg, level);
                nodes[i] = node;
            },
        }

        if (parent_in_tree) next_child[ix(pos[b.parent_index])] += 1 else root_child += 1;
        count += 1;
    }
    return count;
}

fn insideQuote(pos: []const u32, blk: anytype, start: usize) bool {
    var i = start;
    while (true) {
        const p = blk[i].parent_index;
        if (p > pos.len - 1 or pos[p] == none) return false;
        const up = ix(pos[p]);
        if (blk[up].kind == .quote) return true;
        i = up;
    }
}

fn setRuns(g: *dsl.Ui, node: dsl.Node, arena: std.mem.Allocator, doc: anytype, index: u32, color: dsl.Color, level: u32) !void {
    const leaf = try g.ctx.markdownReadLeaf(doc, index);
    const bytes = try arena.dupe(u8, leaf.leaf.bytes.items);
    if (bytes.len == 0) return;

    const src = leaf.leaf.chunks.items;
    const runs = try arena.alloc(dsl.StyledTextChunk, src.len + 1);
    var offset: usize = 0;
    for (src, 0..) |ch, i| {
        var attrs: u32 = 0;
        if (ch.scope.strong or level != 0) attrs |= dsl.Attr.bold;
        if (ch.scope.italic) attrs |= dsl.Attr.italic;
        if (ch.scope.strikethrough) attrs |= dsl.Attr.dim;
        if (ch.scope.raw or ch.span.code) attrs |= dsl.Attr.bold;
        if (level == 1 or level == 2) attrs |= dsl.Attr.underline;
        runs[i] = .{ .byte_count = ch.byte_count, .foreground = color, .attributes = attrs };
        offset += ch.byte_count;
    }
    runs[src.len] = .{ .byte_count = @intCast(bytes.len -| offset), .foreground = color };
    const used = if (offset < bytes.len) runs.len else src.len;
    try g.setStyledText(node, bytes, runs[0..used]);
}

fn renderTable(g: *dsl.Ui, arena: std.mem.Allocator, doc: anytype, pos: []const u32, blk: anytype, table_at: usize) ![]const u8 {
    const ncols: usize = @max(blk[table_at].payload[0], 1);

    var widths = try arena.alloc(usize, ncols);
    @memset(widths, 0);
    var aligns = try arena.alloc(?tf.Align, ncols);
    @memset(aligns, null);

    var cells: std.ArrayList([]const u8) = .empty;
    var row_starts: std.ArrayList(usize) = .empty;
    var row_headers: std.ArrayList(bool) = .empty;

    var i = table_at + 1;
    while (i < blk.len) : (i += 1) {
        if (!belongs(pos, blk, i, table_at)) break;
        switch (blk[i].kind) {
            .table_row => {
                try row_starts.append(arena, cells.items.len);
                try row_headers.append(arena, blk[i].flags.header);
            },
            .table_cell => {
                const leaf = try g.ctx.markdownReadLeaf(doc, @intCast(i));
                const text = try arena.dupe(u8, leaf.leaf.bytes.items);
                const col: usize = @min(ix(blk[i].payload[0]), ncols - 1);
                widths[col] = @max(widths[col], tf.utf16Len(text));
                if (blk[i].payload[1] >= 1 and blk[i].payload[1] <= 3) {
                    aligns[col] = switch (blk[i].payload[1]) {
                        1 => .left,
                        2 => .center,
                        else => .right,
                    };
                }
                try cells.append(arena, text);
            },
            else => {},
        }
    }
    if (row_starts.items.len == 0) return "";

    var out: std.ArrayList(u8) = .empty;
    for (row_starts.items, 0..) |start, r| {
        const stop = if (r + 1 < row_starts.items.len) row_starts.items[r + 1] else cells.items.len;
        for (0..ncols) |c| {
            if (c != 0) try out.appendSlice(arena, " │ ");
            const text = if (start + c < stop) cells.items[start + c] else "";
            try out.appendSlice(arena, try tf.padCell(arena, text, widths[c], aligns[c] orelse .left));
        }
        try out.append(arena, '\n');
        if (row_headers.items[r]) {
            for (widths, 0..) |w, c| {
                if (c != 0) try out.appendSlice(arena, "─┼─");
                for (0..w) |_| try out.appendSlice(arena, "─");
            }
            try out.append(arena, '\n');
        }
    }
    return out.items;
}

fn belongs(pos: []const u32, blk: anytype, i: usize, table_at: usize) bool {
    var at = i;
    while (true) {
        const parent = blk[at].parent_index;
        if (parent > pos.len - 1 or pos[parent] == none) return false;
        const up = ix(pos[parent]);
        if (up == table_at) return true;
        at = up;
    }
}
