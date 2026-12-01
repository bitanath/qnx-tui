const std = @import("std");
const dsl = @import("dsl");
const components = @import("components");

pub const Options = components.toast.Options;

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    return components.toast.build(g, parent, index, arena, o);
}
