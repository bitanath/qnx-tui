//! `toaster` — the toast host.
//!
//! Port of Queen's `interface/toaster.tsx`. Queen pins the active toast absolutely to the
//! top-right with a z-index above the modal layer; the substrate has no absolute
//! positioning yet, so this renders the toast inline. The host/`useToast` state machine is
//! React-specific and does not apply here.

const std = @import("std");
const dsl = @import("dsl");
const components = @import("components");

pub const Options = components.toast.Options;

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    return components.toast.build(g, parent, index, arena, o);
}
