//! The OpenTUI scene wrapper both `main.zig` (one-shot renders) and `session.zig` (the
//! interactive TUI) build on.

const std = @import("std");
const dsl = @import("dsl");
const terminal = @import("terminal");

pub const Size = terminal.Size;

pub const Scene = struct {
    environment: std.process.Environ.Map,
    owner: *dsl.Context,
    session: dsl.Session,
    g: dsl.Ui,

    pub fn deinit(self: *Scene) void {
        self.owner.destroy(self.session) catch {};
        self.owner.deinit() catch {};
        self.environment.deinit();
    }
};

pub fn open(gpa: std.mem.Allocator, io: std.Io, size: Size) !Scene {
    var environment = std.process.Environ.Map.init(gpa);
    errdefer environment.deinit();

    const owner = try dsl.Context.init(gpa, io, .{
        .object_capacity = 4096,
        .render_cells_max = size.w * size.h,
    });
    errdefer owner.deinit() catch {};

    const session = try owner.createSession(.{ .chunk_size = 256 * 1024 });
    errdefer owner.destroy(session) catch {};
    try owner.attachSessionRenderer(session, size.w, size.h, .{ .env_map = &environment });

    return .{
        .environment = environment,
        .owner = owner,
        .session = session,
        .g = dsl.Ui.init(owner, session),
    };
}

/// A root whose children stretch, so `grow="1"` panes get a real width.
pub fn root(g: *dsl.Ui) !dsl.Node {
    const node = try g.node(.root, null, 0);
    try g.style(node, 0, 4, 0, 0, 4, 0); // alignItems = stretch
    return node;
}

/// Render one frame into `gpa`-owned bytes (caller frees).
pub fn renderFrame(scene: *Scene, arena: std.mem.Allocator, background: dsl.Color) []const u8 {
    var sink = dsl.MemorySink.init(arena);
    _ = scene.g.render(background, &sink) catch return "";
    return sink.slice();
}
