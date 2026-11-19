//! `login_card` — the Bee login card.
//! Port of Queen's `interface/login-card.tsx` (Bee pairing is stubbed: the phase/url/qr are
//! inputs).

const std = @import("std");
const dsl = @import("dsl");

pub const Phase = enum { starting, waiting, @"error" };

pub const Options = struct {
    phase: Phase = .starting,
    url: []const u8 = "",
    qr: []const u8 = "",
    error_msg: []const u8 = "",
    width: usize = 60,
    border: dsl.Color,
    warning: dsl.Color,
    foreground: dsl.Color,
    primary: dsl.Color,
    muted: dsl.Color,
    error_fg: dsl.Color,
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    _ = arena;
    const card = try g.node(.box, parent, index);
    try g.setFlexDirection(card, .column);
    try g.setPadding(card, .horizontal, 1);
    try g.border(card, o.border, 15, .rounded);

    var c: u32 = 0;
    try g.setFgAttrText(try g.node(.text, card, c), "bee login", o.primary, dsl.Attr.bold);
    c += 1;
    try g.setFgAttrText(try g.node(.text, card, c), "You are not logged in.", o.warning, dsl.Attr.bold);
    c += 1;

    switch (o.phase) {
        .starting => {
            try g.setFgText(try g.node(.text, card, c), "starting pairing\u{2026}", o.muted);
            c += 1;
        },
        .waiting => {
            try g.setFgText(try g.node(.text, card, c), "Approve this device in the Bee app:", o.foreground);
            c += 1;
            try g.setFgText(try g.node(.text, card, c), o.url, o.primary);
            c += 1;
            if (o.qr.len > 0) {
                try g.setFgText(try g.node(.text, card, c), o.qr, o.foreground);
                c += 1;
            }
            try g.setFgText(try g.node(.text, card, c), "waiting for approval\u{2026} (esc to cancel)", o.muted);
        },
        .@"error" => try g.setFgText(try g.node(.text, card, c), o.error_msg, o.error_fg),
    }
    return card;
}
