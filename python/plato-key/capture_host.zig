//! Host-side feature capture, head fitting, and validation for Plato's Key.
//!
//! Captures hidden features from Qwen and GLiDE on the build host, fits a
//! decision-only readout correction, and validates the resulting Qwen graft.
//! The original Qwen autoregressive weights stay unchanged.
//!   u32 d_in, u32 t_count, u32 correct, u32 n_options, then t_count*d_in f32.
//!
//! Build (see python/plato-key/README.md):
//!   zig build-exe -OReleaseFast -mcpu=native -lc -framework Accelerate -femit-bin=capture_host \
//!     --dep agents --dep build_opts -Mroot=python/plato-key/capture_host.zig \
//!     --dep build_opts -Magents=interface/agents/index.zig \
//!     -Mbuild_opts=libraries/qnx/build_opts.zig
//! Capture Qwen / GLiDE hidden states for a request cohort:
//!   ./capture_host --capture-layers Qwen3.5-2B-Q5_K_M.gguf requests.jsonl qwen.bin
const std = @import("std");
const builtin = @import("builtin");
const agents = @import("agents");

pub const std_options: std.Options = if (builtin.os.tag == .other)
    .{ .page_size_min = 4096, .page_size_max = 4096 }
else
    .{};

extern "c" fn open(path: [*:0]const u8, flags: c_int, ...) c_int;
extern "c" fn read(fd: c_int, buf: [*]u8, n: usize) isize;
extern "c" fn lseek(fd: c_int, offset: i64, whence: c_int) i64;
extern "c" fn close(fd: c_int) c_int;

// Host-only numerical backend for the pilot. The actual feature extraction,
// Procrustes fit, map application, and GLiDE readout scoring are orchestrated
// here in Zig; Accelerate supplies the optimized LAPACK SVD kernel.
extern "c" fn dgesvd_(
    jobu: *const u8,
    jobvt: *const u8,
    m: *const i32,
    n: *const i32,
    a: [*]f64,
    lda: *const i32,
    singular: [*]f64,
    u: [*]f64,
    ldu: *const i32,
    vt: [*]f64,
    ldvt: *const i32,
    work: [*]f64,
    lwork: *const i32,
    info: *i32,
) void;

extern "c" fn cblas_dgemm(order: c_int, trans_a: c_int, trans_b: c_int, m: c_int, n: c_int, k: c_int, alpha: f64, a: [*]const f64, lda: c_int, b: [*]const f64, ldb: c_int, beta: f64, c_: [*]f64, ldc: c_int) void;

const Matrix = struct {
    data: []f64,
    rows: usize,
    cols: usize,
};

fn matrix(a: std.mem.Allocator, rows: usize, cols: usize) !Matrix {
    return .{ .data = try a.alloc(f64, rows * cols), .rows = rows, .cols = cols };
}

fn multiply(a: std.mem.Allocator, x: Matrix, tx: bool, y: Matrix, ty: bool) !Matrix {
    const m = if (tx) x.cols else x.rows;
    const k = if (tx) x.rows else x.cols;
    const yk = if (ty) y.cols else y.rows;
    const n = if (ty) y.rows else y.cols;
    if (k != yk) return error.MatrixDimensionMismatch;
    const z = try matrix(a, m, n);
    cblas_dgemm(101, if (tx) 112 else 111, if (ty) 112 else 111, @intCast(m), @intCast(n), @intCast(k), 1, x.data.ptr, @intCast(x.cols), y.data.ptr, @intCast(y.cols), 0, z.data.ptr, @intCast(n));
    return z;
}

const Svd = struct { u: Matrix, singular: []f64, vt: Matrix };

fn svd(a: std.mem.Allocator, x: Matrix) !Svd {
    const m: i32 = @intCast(x.rows);
    const n: i32 = @intCast(x.cols);
    const r = @min(x.rows, x.cols);
    const ri: i32 = @intCast(r);
    const col = try a.alloc(f64, x.data.len);
    for (0..x.rows) |i| for (0..x.cols) |j| {
        col[i + j * x.rows] = x.data[i * x.cols + j];
    };
    const uc = try a.alloc(f64, x.rows * r);
    const vtc = try a.alloc(f64, r * x.cols);
    const s = try a.alloc(f64, r);
    const job: u8 = 'S';
    var query: [1]f64 = .{0};
    var lwork: i32 = -1;
    var info: i32 = 0;
    dgesvd_(&job, &job, &m, &n, col.ptr, &m, s.ptr, uc.ptr, &m, vtc.ptr, &ri, &query, &lwork, &info);
    if (info != 0) return error.SvdWorkspaceQueryFailed;
    lwork = @intFromFloat(query[0]);
    const work = try a.alloc(f64, @intCast(lwork));
    dgesvd_(&job, &job, &m, &n, col.ptr, &m, s.ptr, uc.ptr, &m, vtc.ptr, &ri, work.ptr, &lwork, &info);
    if (info != 0) return error.SvdFailed;
    const u = try matrix(a, x.rows, r);
    const vt = try matrix(a, r, x.cols);
    for (0..x.rows) |i| for (0..r) |j| {
        u.data[i * r + j] = uc[i + j * x.rows];
    };
    for (0..r) |i| for (0..x.cols) |j| {
        vt.data[i * x.cols + j] = vtc[i + j * r];
    };
    return .{ .u = u, .singular = s, .vt = vt };
}

const LayerCapture = struct {
    data: []f32,
    correct: []u32,
    options: []u32,
    count: usize,
    layers: usize,
};

fn readLayerCapture(a: std.mem.Allocator, path: []const u8, rows: usize) !LayerCapture {
    const z = try a.dupeSentinel(u8, path, 0);
    const fd = open(z.ptr, 0);
    if (fd < 0) return error.OpenFailed;
    defer _ = close(fd);
    var hdr: [16]u8 = undefined;
    if (!try readExact(fd, &hdr)) return error.EmptyCapture;
    const dim = std.mem.readInt(u32, hdr[0..4], .little);
    const layers = std.mem.readInt(u32, hdr[4..8], .little);
    if (dim != PLATO_DIM or layers == 0 or layers > 128) return error.BadCaptureDimensions;
    const data = try a.alloc(f32, rows * layers * dim);
    const correct = try a.alloc(u32, rows);
    const options = try a.alloc(u32, rows);
    const raw = try a.alloc(u8, layers * dim * 4);
    for (0..rows) |r| {
        if (r != 0 and !try readExact(fd, &hdr)) return error.TruncatedCapture;
        if (std.mem.readInt(u32, hdr[0..4], .little) != dim or std.mem.readInt(u32, hdr[4..8], .little) != layers) return error.BadCaptureDimensions;
        correct[r] = std.mem.readInt(u32, hdr[8..12], .little);
        options[r] = std.mem.readInt(u32, hdr[12..16], .little);
        if (correct[r] >= options[r] or options[r] == 0 or options[r] > 8) return error.BadLabel;
        if (!try readExact(fd, raw)) return error.TruncatedCapture;
        for (0..layers * dim) |i| {
            const v: f32 = @bitCast(std.mem.readInt(u32, raw[i * 4 ..][0..4], .little));
            if (!std.math.isFinite(v)) return error.NonFiniteCapture;
            data[r * layers * dim + i] = v;
        }
    }
    return .{ .data = data, .correct = correct, .options = options, .count = rows, .layers = layers };
}

fn extractLayer(a: std.mem.Allocator, cap: LayerCapture, layer: usize) !Matrix {
    if (layer >= cap.layers) return error.BadLayer;
    const x = try matrix(a, cap.count, PLATO_DIM);
    for (0..cap.count) |r| for (0..PLATO_DIM) |i| {
        x.data[r * PLATO_DIM + i] = cap.data[(r * cap.layers + layer) * PLATO_DIM + i];
    };
    return x;
}

fn centerFit(a: std.mem.Allocator, x: Matrix, n: usize) !struct { fit: Matrix, mean: []f64 } {
    const mu = try a.alloc(f64, x.cols);
    @memset(mu, 0);
    for (0..n) |r| for (0..x.cols) |i| {
        mu[i] += x.data[r * x.cols + i] / @as(f64, @floatFromInt(n));
    };
    const fit = try matrix(a, n, x.cols);
    for (0..n) |r| for (0..x.cols) |i| {
        fit.data[r * x.cols + i] = x.data[r * x.cols + i] - mu[i];
    };
    return .{ .fit = fit, .mean = mu };
}

fn sumSquares(x: Matrix) f64 {
    var sum: f64 = 0;
    for (x.data) |v| sum += v * v;
    return sum;
}

const Affine = struct { weight: Matrix, bias: []f64 };

fn affine(a: std.mem.Allocator, weight: Matrix, mu_x: []const f64, mu_y: []const f64, scale: f64) !Affine {
    const bias = try a.dupe(f64, mu_y);
    for (weight.data) |*v| v.* *= scale;
    for (0..weight.cols) |j| for (0..weight.rows) |i| {
        bias[j] -= mu_x[i] * weight.data[i * weight.cols + j];
    };
    return .{ .weight = weight, .bias = bias };
}

fn applyAffine(a: std.mem.Allocator, x: Matrix, map: Affine) !Matrix {
    const y = try multiply(a, x, false, map.weight, false);
    for (0..y.rows) |r| for (0..y.cols) |i| {
        y.data[r * y.cols + i] += map.bias[i];
    };
    return y;
}

fn rotate(a: std.mem.Allocator, x: Matrix, y: Matrix) !Matrix {
    const cross = try multiply(a, x, true, y, false);
    const decomp = try svd(a, cross);
    return multiply(a, decomp.u, false, decomp.vt, false);
}

fn scoreRows(a: std.mem.Allocator, features: Matrix, norm: []const f32, cls: []const f32, counts: []const u32) ![]u32 {
    // RMS-normalization's denominator is a positive scalar per example, so it
    // cannot change argmax. Its learned per-channel weights still matter.
    const head = try matrix(a, PLATO_DIM, 8);
    for (0..PLATO_DIM) |i| for (0..8) |j| {
        head.data[i * 8 + j] = @as(f64, norm[i]) * cls[j * PLATO_DIM + i];
    };
    const scores = try multiply(a, features, false, head, false);
    const predictions = try a.alloc(u32, features.rows);
    for (0..features.rows) |r| {
        var best: u32 = 0;
        for (1..counts[r]) |j| {
            if (scores.data[r * 8 + j] > scores.data[r * 8 + best]) best = @intCast(j);
        }
        predictions[r] = best;
    }
    return predictions;
}

fn countCorrect(pred: []const u32, truth: []const u32, start: usize, end: usize) usize {
    var count: usize = 0;
    for (start..end) |r| if (pred[r] == truth[r]) { count += 1; };
    return count;
}

const Method = struct { name: []const u8, rank: usize = 0, ridge: f64 = 0 };
const methods = [_]Method{
    .{ .name = "ridge-1", .ridge = 1 },
    .{ .name = "ridge-0.1", .ridge = 0.1 },
    .{ .name = "ridge-10", .ridge = 10 },
    .{ .name = "pca-128-rotation", .rank = 128 },
    .{ .name = "pca-256-rotation", .rank = 256 },
    .{ .name = "full-rotation" },
};

fn fitMapping(a: std.mem.Allocator, x: Matrix, y: Matrix, sx: Svd, sy: Svd, method: Method) !struct { weight: Matrix, scale: f64 } {
    if (method.ridge > 0) {
        var avg_s2: f64 = 0;
        for (sx.singular) |s| avg_s2 += s * s / @as(f64, @floatFromInt(sx.singular.len));
        const lambda = avg_s2 * method.ridge;
        const uty = try multiply(a, sx.u, true, y, false);
        for (0..uty.rows) |r| {
            const s = sx.singular[r];
            const factor = s / (s * s + lambda);
            for (uty.data[r * uty.cols ..][0..uty.cols]) |*v| v.* *= factor;
        }
        const weight = try multiply(a, sx.vt, true, uty, false);
        const fitted = try multiply(a, x, false, weight, false);
        return .{ .weight = weight, .scale = @sqrt(sumSquares(y) / sumSquares(fitted)) };
    }
    if (method.rank > 0) {
        const k = @min(method.rank, sx.singular.len - 1);
        const px = Matrix{ .data = sx.vt.data[0 .. k * sx.vt.cols], .rows = k, .cols = sx.vt.cols };
        const py = Matrix{ .data = sy.vt.data[0 .. k * sy.vt.cols], .rows = k, .cols = sy.vt.cols };
        const xp = try multiply(a, x, false, px, true);
        const yp = try multiply(a, y, false, py, true);
        const r = try rotate(a, xp, yp);
        const left = try multiply(a, px, true, r, false);
        const weight = try multiply(a, left, false, py, false);
        return .{ .weight = weight, .scale = @sqrt(sumSquares(yp) / sumSquares(xp)) };
    }
    return .{ .weight = try rotate(a, x, y), .scale = @sqrt(sumSquares(y) / sumSquares(x)) };
}

fn fitSweep(init: std.process.Init, argv: []const [*:0]const u8) !void {
    // Only 400 rows are read. Test activations/labels are not scored or used for
    // means, PCs, regularization, method selection, or scale selection here.
    if (argv.len < 7) return error.BadArgs;
    const gpa = init.gpa;
    const lfm = try readLayerCapture(gpa, std.mem.span(argv[2]), 400);
    const glide = try readLayerCapture(gpa, std.mem.span(argv[3]), 400);
    for (0..400) |r| if (lfm.correct[r] != glide.correct[r] or lfm.options[r] != glide.options[r]) return error.MisalignedCaptures;
    const cls = try readF32File(init.io, gpa, std.mem.span(argv[4]), PLATO_DIM * PLATO_HEAD_ROWS);
    const norm = try readF32File(init.io, gpa, std.mem.span(argv[5]), PLATO_DIM);
    const prefix = std.mem.span(argv[6]);
    const y = try extractLayer(gpa, glide, glide.layers - 1);
    const own = try scoreRows(gpa, y, norm, cls, glide.options);
    std.debug.print("GLiDE baseline: fit={d}/300 validation={d}/100\n", .{ countCorrect(own, glide.correct, 0, 300), countCorrect(own, glide.correct, 300, 400) });
    const cy = try centerFit(gpa, y, 300);
    const sy = try svd(gpa, cy.fit);
    var best: usize = 0;
    var selected = false;
    var report: std.ArrayList(u8) = .empty;
    for ([_]usize{ 23, 17, 11, 5 }) |layer| {
        var layer_arena = std.heap.ArenaAllocator.init(gpa);
        defer layer_arena.deinit();
        const la = layer_arena.allocator();
        const x = try extractLayer(la, lfm, layer);
        const cx = try centerFit(la, x, 300);
        const sx = try svd(la, cx.fit);
        for (methods) |method| {
            var method_arena = std.heap.ArenaAllocator.init(gpa);
            defer method_arena.deinit();
            const ma = method_arena.allocator();
            const fitted = try fitMapping(ma, cx.fit, cy.fit, sx, sy, method);
            const map = try affine(ma, fitted.weight, cx.mean, cy.mean, fitted.scale);
            const mapped = try applyAffine(ma, x, map);
            const pred = try scoreRows(ma, mapped, norm, cls, glide.options);
            const train_acc = countCorrect(pred, glide.correct, 0, 300);
            const val_acc = countCorrect(pred, glide.correct, 300, 400);
            std.debug.print("layer={d} method={s} fit={d}/300 validation={d}/100 scale={d:.4}\n", .{ layer, method.name, train_acc, val_acc, fitted.scale });
            const row = try std.json.Stringify.valueAlloc(ma, .{ .layer = layer, .method = method.name, .fit_correct = train_acc, .validation_correct = val_acc, .scale = fitted.scale }, .{});
            try report.appendSlice(gpa, row);
            try report.append(gpa, '\n');
            if (!selected or val_acc > best) {
                selected = true;
                best = val_acc;
                const filename = try std.fmt.allocPrint(ma, "{s}.weights.bin", .{prefix});
                const file = try std.Io.Dir.cwd().createFile(init.io, filename, .{});
                defer file.close(init.io);
                try file.writeStreamingAll(init.io, std.mem.sliceAsBytes(map.weight.data));
                try file.writeStreamingAll(init.io, std.mem.sliceAsBytes(map.bias));
                const config = try std.json.Stringify.valueAlloc(ma, .{ .layer = layer, .method = method.name, .validation_correct = val_acc, .fit_rows = 300, .validation_rows = 100, .test_rows = 100, .weights = filename, .weight_format = "2048x2048 row-major f64, then 2048 f64 bias; little endian", .note = "Frozen on validation before reading/scoring test; ties favor earlier regularized methods and later layers." }, .{ .whitespace = .indent_2 });
                const config_file = try std.Io.Dir.cwd().createFile(init.io, try std.fmt.allocPrint(ma, "{s}.json", .{prefix}), .{});
                defer config_file.close(init.io);
                try config_file.writeStreamingAll(init.io, config);
            }
        }
    }
    const report_file = try std.Io.Dir.cwd().createFile(init.io, try std.fmt.allocPrint(gpa, "{s}.validation.jsonl", .{prefix}), .{});
    defer report_file.close(init.io);
    try report_file.writeStreamingAll(init.io, report.items);
    std.debug.print("Selection frozen at {s}.json; validation={d}/100. Test not evaluated.\n", .{ prefix, best });
}

fn evaluateTest(init: std.process.Init, argv: []const [*:0]const u8) !void {
    if (argv.len < 7) return error.BadArgs;
    const a = init.gpa;
    const config_bytes = try std.Io.Dir.cwd().readFileAlloc(init.io, std.mem.span(argv[6]), a, .unlimited);
    const config = try std.json.parseFromSlice(std.json.Value, a, config_bytes, .{});
    const obj = config.value.object;
    const layer: usize = @intCast(obj.get("layer").?.integer);
    const weights_path = obj.get("weights").?.string;
    const bytes = try std.Io.Dir.cwd().readFileAlloc(init.io, weights_path, a, .unlimited);
    const values = try a.alloc(f64, PLATO_DIM * PLATO_DIM + PLATO_DIM);
    if (bytes.len != values.len * 8) return error.BadWeights;
    for (values, 0..) |*v, i| v.* = @bitCast(std.mem.readInt(u64, bytes[i * 8 ..][0..8], .little));
    const map = Affine{ .weight = .{ .data = values[0 .. PLATO_DIM * PLATO_DIM], .rows = PLATO_DIM, .cols = PLATO_DIM }, .bias = values[PLATO_DIM * PLATO_DIM ..] };
    const lfm = try readLayerCapture(a, std.mem.span(argv[2]), 500);
    const glide = try readLayerCapture(a, std.mem.span(argv[3]), 500);
    for (0..500) |r| if (lfm.correct[r] != glide.correct[r] or lfm.options[r] != glide.options[r]) return error.MisalignedCaptures;
    const cls = try readF32File(init.io, a, std.mem.span(argv[4]), PLATO_DIM * PLATO_HEAD_ROWS);
    const norm = try readF32File(init.io, a, std.mem.span(argv[5]), PLATO_DIM);
    const x = try extractLayer(a, lfm, layer);
    const y = try extractLayer(a, glide, glide.layers - 1);
    const raw = try extractLayer(a, lfm, lfm.layers - 1);
    const mapped = try applyAffine(a, x, map);
    const own_pred = try scoreRows(a, y, norm, cls, glide.options);
    const raw_pred = try scoreRows(a, raw, norm, cls, glide.options);
    const pred = try scoreRows(a, mapped, norm, cls, glide.options);
    const own_correct = countCorrect(own_pred, glide.correct, 400, 500);
    const raw_correct = countCorrect(raw_pred, glide.correct, 400, 500);
    const selected_correct = countCorrect(pred, glide.correct, 400, 500);
    var both: usize = 0;
    var glide_only: usize = 0;
    var lfm_only: usize = 0;
    var neither: usize = 0;
    var agreement: usize = 0;
    for (400..500) |r| {
        const g = own_pred[r] == glide.correct[r];
        const l = pred[r] == glide.correct[r];
        if (g and l) both += 1 else if (g) glide_only += 1 else if (l) lfm_only += 1 else neither += 1;
        if (own_pred[r] == pred[r]) agreement += 1;
    }
    std.debug.print("UNTOUCHED TEST: GLiDE={d}/100 raw-LFM+GLiDE-head={d}/100 selected-LFM={d}/100 (layer={d} method={s})\n", .{ own_correct, raw_correct, selected_correct, layer, obj.get("method").?.string });
    std.debug.print("paired outcomes: both-correct={d} GLiDE-only={d} LFM-only={d} neither={d}; decision-agreement={d}/100\n", .{ both, glide_only, lfm_only, neither, agreement });
    const report = try std.json.Stringify.valueAlloc(a, .{ .selected_layer = layer, .selected_method = obj.get("method").?.string, .glide_correct = own_correct, .raw_lfm_correct = raw_correct, .selected_lfm_correct = selected_correct, .both_correct = both, .glide_only = glide_only, .lfm_only = lfm_only, .neither_correct = neither, .agreement = agreement, .test_rows = 100, .glide_predictions = own_pred[400..500], .lfm_predictions = pred[400..500], .truth = glide.correct[400..500] }, .{ .whitespace = .indent_2 });
    const report_file = try std.Io.Dir.cwd().createFile(init.io, try std.fmt.allocPrint(a, "{s}.test.json", .{std.mem.span(argv[6])}), .{});
    defer report_file.close(init.io);
    try report_file.writeStreamingAll(init.io, report);
}

/// Supervised decision-only correction. All previously inspected prompts
/// are DEVELOPMENT data now; no confirmation activations or labels are read.
/// Multiclass passive-aggressive updates are the minimum L2 change for each
/// violated unit-margin constraint, initialized from the frozen GLiDE head.
fn fitHead(init: std.process.Init, argv: []const [*:0]const u8) !void {
    if (argv.len < 6) return error.BadArgs;
    const a = init.gpa;
    const rows = if (argv.len > 6) try std.fmt.parseInt(usize, std.mem.span(argv[6]), 10) else 500;
    if (rows < 500 or rows > 10000) return error.BadArgs;
    const cap = try readLayerCapture(a, std.mem.span(argv[2]), rows);
    const base = try readF32File(init.io, a, std.mem.span(argv[3]), PLATO_DIM * PLATO_HEAD_ROWS);
    const norm = try readF32File(init.io, a, std.mem.span(argv[4]), PLATO_DIM);
    const raw = try extractLayer(a, cap, cap.layers - 1);
    const x = try matrix(a, cap.count, PLATO_DIM);
    var normalized: [PLATO_DIM]f32 = undefined;
    for (0..cap.count) |r| {
        const source = cap.data[(r * cap.layers + cap.layers - 1) * PLATO_DIM ..][0..PLATO_DIM];
        rmsNormInto(&normalized, source, norm, 1e-6);
        for (normalized, 0..) |v, i| x.data[r * PLATO_DIM + i] = v;
    }
    const weights = try a.alloc(f64, base.len);
    for (base, weights) |v, *w| w.* = v;
    const out = try a.dupe(f32, base);
    const before = try scoreRows(a, raw, norm, base, cap.options);
    std.debug.print("head correction: initial development={d}/{d} old-test-now-development={d}/100\n", .{countCorrect(before, cap.correct, 0, rows), rows, countCorrect(before, cap.correct, 400, 500)});
    var epochs: usize = 0;
    for (0..1000) |epoch| {
        var violations: usize = 0;
        for (0..cap.count) |r| {
            const features = x.data[r * PLATO_DIM ..][0..PLATO_DIM];
            const truth: usize = cap.correct[r];
            var scores: [PLATO_HEAD_ROWS]f64 = @splat(0);
            if (cap.options[r] < 2) continue;
            for (0..cap.options[r]) |j| for (features, weights[j * PLATO_DIM ..][0..PLATO_DIM]) |v, w| {
                scores[j] += v * w;
            };
            var wrong: usize = if (truth == 0) 1 else 0;
            for (0..cap.options[r]) |j| if (j != truth and scores[j] > scores[wrong]) { wrong = j; };
            const loss = 1 + scores[wrong] - scores[truth];
            if (loss <= 1e-6) continue;
            violations += 1;
            var squared: f64 = 0;
            for (features) |v| squared += v * v;
            if (squared <= 0) return error.EmptyFeatures;
            const tau = @min(@as(f64, 1), loss / (2 * squared));
            for (features, 0..) |v, i| {
                weights[truth * PLATO_DIM + i] += tau * v;
                weights[wrong * PLATO_DIM + i] -= tau * v;
            }
        }
        epochs = epoch + 1;
        if (epoch % 10 == 0 or violations == 0) std.debug.print("head correction: epoch={d} margin-violations={d}\n", .{epochs, violations});
        if (violations == 0) break;
    }
    var delta_squared: f64 = 0;
    var base_squared: f64 = 0;
    for (weights, base, out) |w, original, *v| {
        v.* = @floatCast(w);
        delta_squared += (w - original) * (w - original);
        base_squared += @as(f64, original) * original;
    }
    const after = try scoreRows(a, raw, norm, out, cap.options);
    const correct = countCorrect(after, cap.correct, 0, rows);
    const old_test = countCorrect(after, cap.correct, 400, 500);
    std.debug.print("head correction: FINAL DEVELOPMENT={d}/{d} old-test-now-development={d}/100 relative-weight-change={d:.6}\n", .{correct, rows, old_test, @sqrt(delta_squared / base_squared)});
    if (correct != rows) return error.DevelopmentNotPerfect;
    const prefix = std.mem.span(argv[5]);
    const file = try std.Io.Dir.cwd().createFile(init.io, try std.fmt.allocPrint(a, "{s}.head.bin", .{prefix}), .{});
    defer file.close(init.io);
    try file.writeStreamingAll(init.io, std.mem.sliceAsBytes(out));
    const report = try std.json.Stringify.valueAlloc(a, .{.method = "multiclass passive-aggressive unit-margin correction", .layer = cap.layers - 1, .development_rows = rows, .development_correct = correct, .old_test_now_development_correct = old_test, .epochs = epochs, .relative_weight_change = @sqrt(delta_squared / base_squared), .note = "All supplied prompts are development data; fresh confirmation remains unread. Qwen backbone, embeddings, generation head and norm are unchanged."}, .{.whitespace = .indent_2});
    const report_file = try std.Io.Dir.cwd().createFile(init.io, try std.fmt.allocPrint(a, "{s}.json", .{prefix}), .{});
    defer report_file.close(init.io);
    try report_file.writeStreamingAll(init.io, report);
}

fn evaluateHead(init: std.process.Init, argv: []const [*:0]const u8) !void {
    if (argv.len < 7) return error.BadArgs;
    const a = init.gpa;
    const rows = try std.fmt.parseInt(usize, std.mem.span(argv[5]), 10);
    if (rows == 0 or rows > 10000) return error.BadArgs;
    const cap = try readLayerCapture(a, std.mem.span(argv[2]), rows);
    const head = try readF32File(init.io, a, std.mem.span(argv[3]), PLATO_DIM * PLATO_HEAD_ROWS);
    const norm = try readF32File(init.io, a, std.mem.span(argv[4]), PLATO_DIM);
    const raw = try extractLayer(a, cap, cap.layers - 1);
    const pred = try scoreRows(a, raw, norm, head, cap.options);
    const correct = countCorrect(pred, cap.correct, 0, rows);
    std.debug.print("HEAD CONFIRMATION: {d}/{d}\n", .{correct, rows});
    const report = try std.json.Stringify.valueAlloc(a, .{.correct = correct, .rows = rows, .predictions = pred, .truth = cap.correct, .option_counts = cap.options}, .{.whitespace = .indent_2});
    const file = try std.Io.Dir.cwd().createFile(init.io, std.mem.span(argv[6]), .{});
    defer file.close(init.io);
    try file.writeStreamingAll(init.io, report);
}

const PLATO_DIM: usize = 2048;
const PLATO_HEAD_ROWS: usize = 255;
const SEEK_CUR: c_int = 1;

var terminal_features: []f32 = &.{};
var terminal_token: usize = 0;
var terminal_seen: []bool = &.{};
var score_normalized: [PLATO_DIM]f32 = undefined;
var score_logits: [PLATO_HEAD_ROWS]f32 = undefined;
var score_token: usize = 0;

fn captureTerminal(site: u32, layer: i32, token_index: usize, dim: usize, data: [*]const f32) callconv(.c) void {
    if (site == 11 and dim == PLATO_DIM) {
        @memcpy(&score_normalized, data[0..dim]);
        score_token = token_index;
        return;
    }
    if (site == 12 and dim <= PLATO_HEAD_ROWS) {
        @memcpy(score_logits[0..dim], data[0..dim]);
        return;
    }
    if (site != 10 or layer < 0 or token_index != terminal_token or dim != PLATO_DIM) return;
    const li: usize = @intCast(layer);
    if (li >= terminal_seen.len) return;
    @memcpy(terminal_features[li * dim ..][0..dim], data[0..dim]);
    terminal_seen[li] = true;
}

fn verifyReadout(actual: []const f32, n_options: usize, raw: []const f32, norm: []const f32, cls: []const f32) !void {
    var normalized: [PLATO_DIM]f32 = undefined;
    rmsNormInto(&normalized, raw, norm, 1e-6);
    var norm_diff: f64 = 0;
    for (normalized, score_normalized) |v, w| norm_diff = @max(norm_diff, @abs(@as(f64, v) - w));
    std.debug.print("  final norm max difference={d:.8} score-token={d} logits={any}\n", .{ norm_diff, score_token, score_logits[0..n_options] });
    var expected: [PLATO_HEAD_ROWS]f64 = undefined;
    var max_score: f64 = -std.math.inf(f64);
    for (0..n_options) |r| {
        var score: f64 = 0;
        for (0..PLATO_DIM) |i| score += @as(f64, cls[r * PLATO_DIM + i]) * normalized[i];
        expected[r] = score;
        max_score = @max(max_score, score);
    }
    var total: f64 = 0;
    for (expected[0..n_options]) |*v| {
        v.* = @exp(v.* - max_score);
        total += v.*;
    }
    var max_diff: f64 = 0;
    for (0..n_options) |i| max_diff = @max(max_diff, @abs(expected[i] / total - actual[i]));
    std.debug.print("  GLiDE capture/model_decision max probability difference={d:.8}\n", .{max_diff});
    if (max_diff > 1e-4) {
        std.debug.print("  expected={any} actual={any} raw[0..4]={any}\n", .{ expected[0..n_options], actual[0..n_options], raw[0..4] });
        return error.CapturedReadoutMismatch;
    }
}

fn captureLayers(init: std.process.Init, argv: []const [*:0]const u8) !void {
    if (argv.len < 5) return error.BadArgs;
    const gpa = init.gpa;
    const io = init.io;
    const gguf = try std.Io.Dir.cwd().readFileAlloc(io, std.mem.span(argv[2]), gpa, .unlimited);
    defer gpa.free(gguf);
    agents.model_set_data(gguf.ptr, gguf.len);
    const model = agents.model_create("") orelse return error.ModelLoad;
    defer agents.model_free(model);
    const examples = try std.Io.Dir.cwd().readFileAlloc(io, std.mem.span(argv[3]), gpa, .unlimited);
    defer gpa.free(examples);
    const layers = agents.model_n_layers(model);
    const dim = agents.model_dim(model);
    if (dim != PLATO_DIM or layers == 0) return error.BadCaptureDimensions;
    terminal_features = try gpa.alloc(f32, layers * dim);
    terminal_seen = try gpa.alloc(bool, layers);
    defer {
        gpa.free(terminal_features);
        gpa.free(terminal_seen);
        terminal_features = &.{};
        terminal_seen = &.{};
    }
    const verify = argv.len > 5 and std.mem.eql(u8, std.mem.span(argv[5]), "--verify");
    if (verify and argv.len < 8) return error.BadArgs;
    const norm = if (verify) try readF32File(io, gpa, std.mem.span(argv[6]), PLATO_DIM) else &.{};
    const cls = if (verify) try readF32File(io, gpa, std.mem.span(argv[7]), PLATO_HEAD_ROWS * PLATO_DIM) else &.{};
    const decision_model = agents.model_is_decision(model);
    if (verify and !decision_model) return error.NotDecisionModel;
    const file = try std.Io.Dir.cwd().createFile(io, std.mem.span(argv[4]), .{});
    defer file.close(io);
    const ids = try gpa.alloc(i32, 16384);
    defer gpa.free(ids);
    var scratch = std.heap.ArenaAllocator.init(gpa);
    defer scratch.deinit();
    var lines = std.mem.splitScalar(u8, examples, '\n');
    var count: usize = 0;
    std.debug.print("capture-layers: model={s} layers={d} dim={d}\n", .{ std.mem.span(argv[2]), layers, dim });
    while (lines.next()) |line_raw| {
        const line = std.mem.trim(u8, line_raw, " \t\r");
        if (line.len == 0) continue;
        const a = scratch.allocator();
        defer _ = scratch.reset(.retain_capacity);
        const parsed = try std.json.parseFromSlice(std.json.Value, a, line, .{});
        const obj = parsed.value.object;
        const request = (obj.get("request") orelse return error.NoRequest).string;
        const correct = (obj.get("correct") orelse return error.NoLabel).integer;
        const n_options = (obj.get("n_options") orelse return error.NoOptionCount).integer;
        if (correct < 0 or correct >= n_options or n_options > PLATO_HEAD_ROWS) return error.BadLabel;
        const prompt = try agents.model_glide_prompt(a, request);
        const prompt_z = try a.dupeSentinel(u8, prompt, 0);
        const got = agents.model_tokenize(model, prompt_z.ptr, ids.ptr, ids.len);
        if (got <= 0 or got > 4096) return error.PromptTooLong;
        const n_tokens: usize = @intCast(got);
        const first_ids = try a.dupe(i32, ids[0..n_tokens]);
        const repeated = agents.model_tokenize(model, prompt_z.ptr, ids.ptr, ids.len);
        if (repeated != got or !std.mem.eql(i32, first_ids, ids[0..n_tokens])) return error.UnstableTokenization;
        terminal_token = n_tokens - 1;
        @memset(terminal_seen, false);
        var actual_probs: [PLATO_HEAD_ROWS]f32 = undefined;
        if (decision_model) {
            const request_z = try a.dupeSentinel(u8, request, 0);
            if (agents.model_decision_capture(model, request_z.ptr, &actual_probs, actual_probs.len, (@as(u64, 1) << 10) | (@as(u64, 1) << 11) | (@as(u64, 1) << 12), captureTerminal) != n_options) return error.CaptureFailed;
        } else {
            if (agents.model_capture_for_decision(model, ids.ptr, n_tokens, @as(u64, 1) << 10, captureTerminal) != got) return error.CaptureFailed;
        }
        for (terminal_seen) |seen| if (!seen) return error.MissingLayerCapture;
        if (decision_model and score_token != terminal_token) return error.DecisionPromptTokenMismatch;
        for (terminal_features) |v| if (!std.math.isFinite(v)) return error.NonFiniteCapture;
        if (verify and count < 5) {
            const weights = model.ctx.weights.?;
            const native_norm = weights.rms_final_weight.?;
            const native_cls = weights.decision_readout.?;
            for (norm, native_norm) |v, w| if (v != w) return error.NormTensorMismatch;
            for (cls, native_cls) |v, w| if (v != w) return error.HeadTensorMismatch;
            const hidden = model.ctx.state.?.batch_x[(n_tokens - 1) % @import("build_opts").prefillBatch].?;
            var delta: f64 = 0;
            for (hidden, terminal_features[(layers - 1) * dim ..]) |v, w| delta = @max(delta, @abs(@as(f64, v) - w));
            std.debug.print("  captured/final-hidden max difference={d:.8} tokens={d}\n", .{ delta, n_tokens });
            try verifyReadout(&actual_probs, @intCast(n_options), terminal_features[(layers - 1) * dim ..], norm, cls);
        }
        var hdr: [16]u8 = undefined;
        std.mem.writeInt(u32, hdr[0..4], @intCast(dim), .little);
        std.mem.writeInt(u32, hdr[4..8], @intCast(layers), .little);
        std.mem.writeInt(u32, hdr[8..12], @intCast(correct), .little);
        std.mem.writeInt(u32, hdr[12..16], @intCast(n_options), .little);
        try file.writeStreamingAll(io, &hdr);
        try file.writeStreamingAll(io, std.mem.sliceAsBytes(terminal_features));
        count += 1;
        if (count % 25 == 0) std.debug.print("capture-layers: completed {d} prompts\n", .{count});
    }
    std.debug.print("capture-layers: finished {d} prompts -> {s}\n", .{ count, std.mem.span(argv[4]) });
}

const Capture = struct {
    features: []f32,
    correct: []u32,
    n_options: []u32,
    count: usize,
};

fn readExact(fd: c_int, buf: []u8) !bool {
    var done: usize = 0;
    while (done < buf.len) {
        const n = read(fd, buf.ptr + done, buf.len - done);
        if (n < 0) return error.ReadFailed;
        if (n == 0) {
            if (done == 0) return false;
            return error.TruncatedCapture;
        }
        done += @intCast(n);
    }
    return true;
}

fn readCaptureLast(allocator: std.mem.Allocator, path: []const u8, max_rows: usize) !Capture {
    const path_z = try allocator.dupeSentinel(u8, path, 0);
    const fd = open(path_z.ptr, 0);
    if (fd < 0) return error.OpenFailed;
    defer _ = close(fd);

    const feats = try allocator.alloc(f32, max_rows * PLATO_DIM);
    const correct = try allocator.alloc(u32, max_rows);
    const n_options = try allocator.alloc(u32, max_rows);
    var count: usize = 0;
    var hdr: [16]u8 = undefined;
    var raw: [PLATO_DIM * 4]u8 = undefined;
    while (count < max_rows) {
        if (!try readExact(fd, &hdr)) break;
        const dim = std.mem.readInt(u32, hdr[0..4], .little);
        const t_count = std.mem.readInt(u32, hdr[4..8], .little);
        correct[count] = std.mem.readInt(u32, hdr[8..12], .little);
        n_options[count] = std.mem.readInt(u32, hdr[12..16], .little);
        if (dim != PLATO_DIM or t_count == 0 or n_options[count] == 0 or n_options[count] > PLATO_HEAD_ROWS)
            return error.BadCaptureRecord;
        const skip: i64 = @intCast((@as(u64, t_count) - 1) * dim * 4);
        if (lseek(fd, skip, SEEK_CUR) < 0) return error.SeekFailed;
        if (!try readExact(fd, &raw)) return error.TruncatedCapture;
        for (0..PLATO_DIM) |i| {
            feats[count * PLATO_DIM + i] = @bitCast(std.mem.readInt(u32, raw[i * 4 ..][0..4], .little));
        }
        count += 1;
    }
    if (count == 0) return error.EmptyCapture;
    return .{ .features = feats[0 .. count * PLATO_DIM], .correct = correct[0..count], .n_options = n_options[0..count], .count = count };
}

fn readF32File(io: std.Io, allocator: std.mem.Allocator, path: []const u8, count: usize) ![]f32 {
    const bytes = try std.Io.Dir.cwd().readFileAlloc(io, path, allocator, .unlimited);
    if (bytes.len != count * 4) return error.BadTensorFile;
    const values = try allocator.alloc(f32, count);
    for (0..count) |i| values[i] = @bitCast(std.mem.readInt(u32, bytes[i * 4 ..][0..4], .little));
    return values;
}

fn rmsNormInto(out: []f32, raw: []const f32, norm: []const f32, eps: f64) void {
    var ss: f64 = 0;
    for (raw) |v| ss += @as(f64, v) * v;
    const scale: f32 = @floatCast(1.0 / @sqrt(ss / @as(f64, @floatFromInt(raw.len)) + eps));
    for (out, raw, norm) |*dst, x, w| dst.* = x * scale * w;
}

fn readoutArgmax(raw: []const f32, n_options: usize, norm: []const f32, cls: []const f32, scratch: []f32) usize {
    rmsNormInto(scratch, raw, norm, 1e-6);
    var best: usize = 0;
    var best_score: f64 = -std.math.inf(f64);
    for (0..n_options) |r| {
        var score: f64 = 0;
        const row = cls[r * PLATO_DIM ..][0..PLATO_DIM];
        for (0..PLATO_DIM) |i| score += @as(f64, row[i]) * scratch[i];
        if (score > best_score) {
            best = r;
            best_score = score;
        }
    }
    return best;
}

fn accuracy(
    lfm: *const Capture,
    glide: *const Capture,
    cls: []const f32,
    norm: []const f32,
    rotation: []const f32,
    mu_x: []const f64,
    mu_y: []const f64,
    scale: f64,
    start: usize,
    end: usize,
    mode: enum { glide, raw_lfm, rotated },
    scratch: []f32,
    mapped: []f32,
) usize {
    var correct: usize = 0;
    for (start..end) |r| {
        const x = lfm.features[r * PLATO_DIM ..][0..PLATO_DIM];
        const y = glide.features[r * PLATO_DIM ..][0..PLATO_DIM];
        const raw = switch (mode) {
            .glide => y,
            .raw_lfm => x,
            .rotated => blk: {
                for (0..PLATO_DIM) |j| {
                    var sum: f64 = 0;
                    for (0..PLATO_DIM) |i| sum += (@as(f64, x[i]) - mu_x[i]) * rotation[i * PLATO_DIM + j];
                    mapped[j] = @floatCast(mu_y[j] + scale * sum);
                }
                break :blk mapped;
            },
        };
        if (readoutArgmax(raw, glide.n_options[r], norm, cls, scratch) == glide.correct[r]) correct += 1;
    }
    return correct;
}

fn runPlatos(init: std.process.Init, argv: []const [*:0]const u8) !void {
    if (argv.len < 6) {
        std.debug.print("usage: capture_host --platos <lfm.bin> <glide.bin> <glide-cls.f32> <glide-norm.f32> [train_rows=80]\n", .{});
        return error.BadArgs;
    }
    const allocator = init.gpa;
    const lfm = try readCaptureLast(allocator, std.mem.span(argv[2]), 256);
    const glide = try readCaptureLast(allocator, std.mem.span(argv[3]), 256);
    if (lfm.count != glide.count) return error.MisalignedCaptures;
    for (0..lfm.count) |i| {
        if (lfm.correct[i] != glide.correct[i] or lfm.n_options[i] != glide.n_options[i]) return error.MisalignedCaptures;
    }
    const cls = try readF32File(init.io, allocator, std.mem.span(argv[4]), PLATO_HEAD_ROWS * PLATO_DIM);
    const norm = try readF32File(init.io, allocator, std.mem.span(argv[5]), PLATO_DIM);
    const train_rows: usize = if (argv.len > 6) try std.fmt.parseInt(usize, std.mem.span(argv[6]), 10) else 80;
    const shuffle_fit = argv.len > 7 and std.mem.eql(u8, std.mem.span(argv[7]), "--shuffle");
    if (train_rows == 0 or train_rows >= lfm.count) return error.BadSplit;

    const d = PLATO_DIM;
    const n = train_rows;
    const mu_x = try allocator.alloc(f64, d);
    const mu_y = try allocator.alloc(f64, d);
    @memset(mu_x, 0);
    @memset(mu_y, 0);
    for (0..n) |r| for (0..d) |i| {
        mu_x[i] += lfm.features[r * d + i];
        mu_y[i] += glide.features[r * d + i];
    };
    for (0..d) |i| {
        mu_x[i] /= @floatFromInt(n);
        mu_y[i] /= @floatFromInt(n);
    }

    // Centered cross-covariance C = X'Y in LAPACK column-major order.
    const cxy = try allocator.alloc(f64, d * d);
    @memset(cxy, 0);
    var ss_x: f64 = 0;
    var ss_y: f64 = 0;
    for (0..n) |r| {
        const xo = r * d;
        const fit_y_row = if (shuffle_fit) (r + 17) % n else r;
        const yo = fit_y_row * d;
        for (0..d) |i| {
            const xv = @as(f64, lfm.features[xo + i]) - mu_x[i];
            ss_x += xv * xv;
            for (0..d) |j| {
                const yv = @as(f64, glide.features[yo + j]) - mu_y[j];
                cxy[i + j * d] += xv * yv;
            }
        }
        for (0..d) |j| {
            const yv = @as(f64, glide.features[xo + j]) - mu_y[j];
            ss_y += yv * yv;
        }
    }
    const scale = @sqrt(ss_y / ss_x);

    const dim_i: i32 = @intCast(d);
    const singular = try allocator.alloc(f64, d);
    const u = try allocator.alloc(f64, d * d);
    const vt = try allocator.alloc(f64, d * d);
    var work_query: [1]f64 = .{0};
    var lwork: i32 = -1;
    var info: i32 = 0;
    const all: u8 = 'A';
    dgesvd_(&all, &all, &dim_i, &dim_i, cxy.ptr, &dim_i, singular.ptr, u.ptr, &dim_i, vt.ptr, &dim_i, &work_query, &lwork, &info);
    if (info != 0) return error.SvdWorkspaceQueryFailed;
    lwork = @intFromFloat(@max(work_query[0], @as(f64, @floatFromInt(5 * d))));
    const work = try allocator.alloc(f64, @intCast(lwork));
    dgesvd_(&all, &all, &dim_i, &dim_i, cxy.ptr, &dim_i, singular.ptr, u.ptr, &dim_i, vt.ptr, &dim_i, work.ptr, &lwork, &info);
    if (info != 0) return error.SvdFailed;

    const rotation = try allocator.alloc(f32, d * d);
    for (0..d) |i| for (0..d) |j| {
        var acc: f64 = 0;
        for (0..d) |k| acc += u[i + k * d] * vt[k + j * d];
        rotation[i * d + j] = @floatCast(acc);
    };

    const scratch = try allocator.alloc(f32, d);
    const mapped = try allocator.alloc(f32, d);
    const eval_rows = lfm.count - train_rows;
    const rows = [_]struct { start: usize, end: usize, name: []const u8 }{
        .{ .start = 0, .end = train_rows, .name = "train" },
        .{ .start = train_rows, .end = lfm.count, .name = "heldout" },
    };
    std.debug.print("Plato-key pilot: n={d} fit={d} heldout={d}, dim={d}, scale={d:.5}, pairs={s}\n", .{ lfm.count, train_rows, eval_rows, d, scale, if (shuffle_fit) "shuffled" else "paired" });
    for (rows) |part| {
        if (part.start == part.end) continue;
        const total = part.end - part.start;
        const own = accuracy(&lfm, &glide, cls, norm, rotation, mu_x, mu_y, scale, part.start, part.end, .glide, scratch, mapped);
        const raw = accuracy(&lfm, &glide, cls, norm, rotation, mu_x, mu_y, scale, part.start, part.end, .raw_lfm, scratch, mapped);
        const rotated = accuracy(&lfm, &glide, cls, norm, rotation, mu_x, mu_y, scale, part.start, part.end, .rotated, scratch, mapped);
        std.debug.print("  {s}: GLiDE own={d}/{d} LFM raw+GLiDE-head={d}/{d} rotated={d}/{d}\n", .{ part.name, own, total, raw, total, rotated, total });
    }
}

/// Generation-only throughput probe. Run one warmup, then matched repeats.
fn benchmarkPrompt(init: anytype, argv: []const [*:0]const u8) !void {
    if (argv.len < 4) return error.BadArgs;
    const a = init.gpa;
    const gguf = try std.Io.Dir.cwd().readFileAlloc(init.io, std.mem.span(argv[2]), a, .unlimited);
    defer a.free(gguf);
    const prompt = try std.Io.Dir.cwd().readFileAlloc(init.io, std.mem.span(argv[3]), a, .unlimited);
    defer a.free(prompt);
    const prompt_z = try a.dupeSentinel(u8, prompt, 0);
    defer a.free(prompt_z);
    const max_tokens: i32 = if (argv.len > 4) try std.fmt.parseInt(i32, std.mem.span(argv[4]), 10) else 128;
    const repeats: usize = if (argv.len > 5) try std.fmt.parseInt(usize, std.mem.span(argv[5]), 10) else 3;
    if (max_tokens < 2 or max_tokens > 1024 or repeats == 0 or repeats > 10) return error.BadArgs;
    const system: [*:0]const u8 = "You are a precise translator. Translate the supplied text faithfully. Output only the translation, with no commentary.";
    agents.model_set_data(gguf.ptr, gguf.len);
    const model = agents.model_create_ex(system, max_tokens, 0, 0.9, 40) orelse return error.ModelLoad;
    defer agents.model_free(model);
    agents.model_set_think(model, false);
    agents.model_set_sampling(model, 1.1, 64, 0, 7);
    const MessagesPointer = @typeInfo(@TypeOf(agents.stream_start_model_ex)).@"fn".param_types[1].?;
    const ChatMessageC = @typeInfo(MessagesPointer).pointer.child;
    const messages = [_]ChatMessageC{.{ .role = "user", .content = prompt_z.ptr }};
    for (0..repeats + 1) |run| {
        agents.model_reset_cache(model);
        const session = agents.stream_start_model_ex(model, &messages, messages.len, system, "", max_tokens, 0, 0.9, 40) orelse return error.GenerationStart;
        defer agents.stream_free(session);
        var text: std.ArrayList(u8) = .empty;
        defer text.deinit(a);
        var buf: [8192]u8 = undefined;
        while (true) {
            const n = agents.stream_poll(session, &buf, buf.len);
            if (n == -2) return error.GenerationFailed;
            if (n == -1) break;
            if (n == 0) {
                try std.Io.sleep(init.io, .fromMilliseconds(2), .awake);
                continue;
            }
            try text.appendSlice(a, buf[0..@intCast(n)]);
        }
        const prefill = agents.stream_prefill_tokens(session);
        const generated = agents.stream_generated_tokens(session);
        const ttft = agents.stream_ttft_nanoseconds(session);
        const total = agents.stream_generation_nanoseconds(session);
        const decode_ns = total -| ttft;
        const decode_tokens = generated -| 1;
        if (prefill == 0 or generated < 2 or ttft == 0 or decode_ns == 0) return error.BadBenchmarkStats;
        const report = try std.json.Stringify.valueAlloc(a, .{
            .model = std.mem.span(argv[2]),
            .warmup = run == 0,
            .run = run,
            .prefill_tokens = prefill,
            .generated_tokens = generated,
            .ttft_ns = ttft,
            .generation_ns = total,
            .prefill_tps = @as(f64, @floatFromInt(prefill)) * 1e9 / @as(f64, @floatFromInt(ttft)),
            .decode_tps = @as(f64, @floatFromInt(decode_tokens)) * 1e9 / @as(f64, @floatFromInt(decode_ns)),
            .truncated = agents.stream_hit_length_limit(session),
            .thinking = false,
            .threads = agents.model_thread_count(),
            .prefill_batch = @import("build_opts").prefillBatch,
            .text = text.items,
        }, .{});
        defer a.free(report);
        std.debug.print("{s}\n", .{report});
    }
}

/// Reproduce known development decisions before/after generation on ONE
/// handle, including growing KV allocations, context bounds and cancellation.
/// This is a runtime regression check, not another untouched accuracy cohort.
fn checkGraft(init: anytype, argv: []const [*:0]const u8) !void {
    if (argv.len < 5) return error.BadArgs;
    const a = init.gpa;
    const data = try std.Io.Dir.cwd().readFileAlloc(init.io, std.mem.span(argv[2]), a, .unlimited);
    defer a.free(data);
    agents.model_set_data(data.ptr, data.len);
    const system = "You are a precise translator. Output only the translation, without commentary or repetition.";
    const model = agents.model_create_ex(system, 128, 0, 0.9, 40) orelse return error.ModelLoad;
    defer agents.model_free(model);
    if (!agents.model_is_decision(model)) return error.NotDecisionModel;
    agents.model_set_think(model, false);
    const set = try std.Io.Dir.cwd().readFileAlloc(init.io, std.mem.span(argv[3]), a, .unlimited);
    defer a.free(set);
    var scratch = std.heap.ArenaAllocator.init(a);
    defer scratch.deinit();
    const sa = scratch.allocator();
    const Query = struct { request: [:0]const u8, correct: usize, options: usize, tokens: usize };
    var queries: std.ArrayList(Query) = .empty;
    var lines = std.mem.splitScalar(u8, set, '\n');
    while (lines.next()) |line| {
        if (line.len == 0) continue;
        const obj = (try std.json.parseFromSlice(std.json.Value, sa, line, .{})).value.object;
        const request = obj.get("request").?.string;
        const prompt = try agents.model_glide_prompt(sa, request);
        try queries.append(sa, .{ .request = try sa.dupeSentinel(u8, request, 0), .correct = @intCast(obj.get("correct").?.integer), .options = @intCast(obj.get("n_options").?.integer), .tokens = prompt.len });
    }
    if (queries.items.len < 6) return error.TooFewQueries;
    std.mem.sort(Query, queries.items, {}, struct {
        fn less(_: void, x: Query, y: Query) bool { return x.tokens < y.tokens; }
    }.less);
    const selected = [_]usize{ 0, 1, 2, queries.items.len - 3, queries.items.len - 2, queries.items.len - 1 };
    var before: [6][PLATO_HEAD_ROWS]f32 = undefined;
    for (selected, 0..) |index, i| {
        const q = queries.items[index];
        const n = agents.model_decision(model, q.request.ptr, &before[i], before[i].len);
        if (n != q.options or std.sort.argMax(f32, before[i][0..q.options], {}, std.sort.asc(f32)).? != q.correct) return error.DevelopmentDecisionMismatch;
    }
    const MessagesPointer = @typeInfo(@TypeOf(agents.stream_start_model_ex)).@"fn".param_types[1].?;
    const ChatMessageC = @typeInfo(MessagesPointer).pointer.child;
    const messages = [_]ChatMessageC{.{ .role = "user", .content = "Translate into French: The device is ready. Check the system logs." }};
    if (!try agents.model_chat_fits(model, &messages, system, 128)) return error.ShortPromptRejected;
    const long = try sa.allocSentinel(u8, 20000, 0);
    for (long, 0..) |*ch, i| ch.* = if (i % 2 == 0) 'x' else ' ';
    const too_long = [_]ChatMessageC{.{ .role = "user", .content = long.ptr }};
    if (try agents.model_chat_fits(model, &too_long, system, 1024)) return error.LongPromptAccepted;
    const stream = agents.stream_start_model_ex(model, &messages, messages.len, system, "", 128, 0, 0.9, 40) orelse return error.GenerationStart;
    var stream_open = true;
    defer if (stream_open) agents.stream_free(stream);
    var text: std.ArrayList(u8) = .empty;
    defer text.deinit(a);
    var buf: [8192]u8 = undefined;
    while (true) {
        const n = agents.stream_poll(stream, &buf, buf.len);
        if (n == -2) {
            return error.GenerationFailed;
        }
        if (n == -1) break;
        if (n == 0) try std.Io.sleep(init.io, .fromMilliseconds(2), .awake) else try text.appendSlice(a, buf[0..@intCast(n)]);
    }
    const truncated = agents.stream_hit_length_limit(stream);
    const tokens = agents.stream_generated_tokens(stream);
    agents.stream_free(stream);
    stream_open = false;
    if (text.items.len == 0 or truncated) return error.TranslationIncomplete;
    var max_delta: f64 = 0;
    for (selected, 0..) |index, i| {
        const q = queries.items[index];
        var after: [PLATO_HEAD_ROWS]f32 = undefined;
        const n = agents.model_decision(model, q.request.ptr, &after, after.len);
        if (n != q.options or std.sort.argMax(f32, after[0..q.options], {}, std.sort.asc(f32)).? != q.correct) return error.DecisionAfterGenerationMismatch;
        for (before[i][0..q.options], after[0..q.options]) |x, y| max_delta = @max(max_delta, @abs(@as(f64, x) - y));
    }
    if (max_delta > 1e-4) return error.DecisionProbabilityDrift;
    const cancelled = agents.stream_start_model_ex(model, &messages, messages.len, system, "", 1024, 0, 0.9, 40) orelse return error.GenerationStart;
    agents.stream_free(cancelled);
    const report = try std.json.Stringify.valueAlloc(a, .{ .development_decisions_before = 6, .development_decisions_after = 6, .max_probability_delta = max_delta, .context_guard = true, .cancellation_join = true, .generated_tokens = tokens, .truncated = truncated, .translation = text.items }, .{ .whitespace = .indent_2 });
    defer a.free(report);
    const file = try std.Io.Dir.cwd().createFile(init.io, std.mem.span(argv[4]), .{});
    defer file.close(init.io);
    try file.writeStreamingAll(init.io, report);
    std.debug.print("graft runtime check passed: {s}\n", .{report});
}

// QNX uses the same explicit C entry/large worker stack as the existing apps;
// generic std.process.Init startup does not support its environment block.
pub const main = if (builtin.os.tag == .other) qnxMain else hostMain;
comptime {
    if (builtin.os.tag == .other) @export(&qnxMain, .{ .name = "main" });
}
var qnx_argv: []const [*:0]const u8 = &.{};
var qnx_result: c_int = 0;

fn qnxBenchmarkWorker() void {
    var threaded: std.Io.Threaded = .init_single_threaded;
    const init = .{ .gpa = std.heap.c_allocator, .io = threaded.io() };
    const operation = if (std.mem.eql(u8, std.mem.span(qnx_argv[1]), "--check-graft")) checkGraft(init, qnx_argv) else benchmarkPrompt(init, qnx_argv);
    operation catch |err| {
        std.debug.print("benchmark failed: {s}\n", .{@errorName(err)});
        qnx_result = 1;
    };
}

fn qnxMain(argc: c_int, argv: [*]const [*:0]const u8) callconv(.c) c_int {
    if (argc < 4) return 2;
    qnx_argv = argv[0..@intCast(argc)];
    if (!std.mem.eql(u8, std.mem.span(qnx_argv[1]), "--benchmark-prompt") and !std.mem.eql(u8, std.mem.span(qnx_argv[1]), "--check-graft")) return 2;
    const worker = std.Thread.spawn(.{ .stack_size = 1 << 29 }, qnxBenchmarkWorker, .{}) catch return 1;
    worker.join();
    return qnx_result;
}

fn hostMain(init: std.process.Init) !void {
    const gpa = init.gpa;
    const io = init.io;
    const argv = init.minimal.args.vector;
    if (argv.len > 1 and std.mem.eql(u8, std.mem.span(argv[1]), "--check-graft")) return checkGraft(init, argv);
    if (argv.len > 1 and std.mem.eql(u8, std.mem.span(argv[1]), "--benchmark-prompt")) return benchmarkPrompt(init, argv);
    // Host-only fitting needs Accelerate; the QNX benchmark binary must not
    // resolve those symbols or alter the running applications.
    if (builtin.os.tag != .other) {
        if (argv.len > 1 and std.mem.eql(u8, std.mem.span(argv[1]), "--fit-head")) return fitHead(init, argv);
        if (argv.len > 1 and std.mem.eql(u8, std.mem.span(argv[1]), "--evaluate-head")) return evaluateHead(init, argv);
        if (argv.len > 1 and std.mem.eql(u8, std.mem.span(argv[1]), "--fit-sweep")) return fitSweep(init, argv);
        if (argv.len > 1 and std.mem.eql(u8, std.mem.span(argv[1]), "--evaluate-test")) return evaluateTest(init, argv);
        if (argv.len > 1 and std.mem.eql(u8, std.mem.span(argv[1]), "--platos")) return runPlatos(init, argv);
    }
    if (argv.len > 1 and std.mem.eql(u8, std.mem.span(argv[1]), "--capture-layers")) return captureLayers(init, argv);
    if (argv.len < 4) {
        std.debug.print("usage: capture_host <gguf> <examples.jsonl> <out.bin>\n", .{});
        return error.BadArgs;
    }
    const gguf_path = std.mem.span(argv[1]);
    const ex_path = std.mem.span(argv[2]);
    const out_path = std.mem.span(argv[3]);

    const gguf = try std.Io.Dir.cwd().readFileAlloc(io, gguf_path, gpa, .unlimited);
    defer gpa.free(gguf);
    agents.model_set_data(gguf.ptr, gguf.len);

    const model = agents.model_create("") orelse {
        std.debug.print("capture_host: model_create failed\n", .{});
        return error.ModelLoad;
    };
    defer agents.model_free(model);

    const examples = try std.Io.Dir.cwd().readFileAlloc(io, ex_path, gpa, .limited(512 << 20));
    defer gpa.free(examples);

    const dim: usize = if (agents.model_dim(model) > 0) agents.model_dim(model) else 2048;
    const n_layers: i32 = @intCast(agents.model_n_layers(model));
    const feats = try gpa.alloc(f32, 4096 * dim);
    defer gpa.free(feats);
    const ids = try gpa.alloc(i32, 16384);
    defer gpa.free(ids);

    const file = try std.Io.Dir.cwd().createFile(io, out_path, .{});
    defer file.close(io);

    var arena_state = std.heap.ArenaAllocator.init(gpa);
    defer arena_state.deinit();

    var count: usize = 0;
    var it = std.mem.splitScalar(u8, examples, '\n');
    while (it.next()) |line_raw| {
        const line = std.mem.trim(u8, line_raw, " \t\r");
        if (line.len == 0) continue;
        const a = arena_state.allocator();
        defer _ = arena_state.reset(.retain_capacity);
        const parsed = std.json.parseFromSlice(std.json.Value, a, line, .{}) catch continue;
        const obj = switch (parsed.value) {
            .object => |o| o,
            else => continue,
        };
        const prompt = switch (obj.get("prompt") orelse continue) {
            .string => |s| s,
            else => continue,
        };
        const correct: u32 = switch (obj.get("correct") orelse continue) {
            .integer => |x| @intCast(@max(x, 0)),
            else => continue,
        };
        const n_options: u32 = switch (obj.get("n_options") orelse continue) {
            .integer => |x| @intCast(@max(x, 0)),
            else => continue,
        };
        const prompt_z = a.dupeSentinel(u8, prompt, 0) catch continue;
        const got = agents.model_tokenize(model, prompt_z.ptr, ids.ptr, ids.len);
        if (got <= 0 or got > @as(isize, @intCast(ids.len))) continue;
        const t_count: usize = @intCast(got);
        if (t_count > 4096) continue;
        const r = agents.model_features_site(model, ids.ptr, t_count, 10, n_layers - 1, n_layers - 1, 0, feats.ptr);
        if (r <= 0) continue;
        const d_in: usize = @intCast(r);

        var hdr: [16]u8 = undefined;
        std.mem.writeInt(u32, hdr[0..4], @intCast(d_in), .little);
        std.mem.writeInt(u32, hdr[4..8], @intCast(t_count), .little);
        std.mem.writeInt(u32, hdr[8..12], correct, .little);
        std.mem.writeInt(u32, hdr[12..16], n_options, .little);
        try file.writeStreamingAll(io, &hdr);
        try file.writeStreamingAll(io, std.mem.sliceAsBytes(feats[0 .. t_count * d_in]));
        count += 1;
        if (count % 500 == 0) std.debug.print("capture_host: {d} examples\n", .{count});
    }
    std.debug.print("capture_host: captured {d} examples -> {s}\n", .{ count, out_path });
}

test "platos row-major SVD and Procrustes recover a known affine map" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    const x = try matrix(a, 6, 3);
    @memcpy(x.data, &[_]f64{ 0, 0, 0, 1, 2, 3, -2, 1, 4, 3, -1, 2, -1, -3, 0, 2, 4, -2 });
    const y = try matrix(a, 6, 3);
    for (0..6) |r| {
        y.data[r * 3] = 2.5 * x.data[r * 3 + 1] + 4;
        y.data[r * 3 + 1] = -2.5 * x.data[r * 3] - 3;
        y.data[r * 3 + 2] = 2.5 * x.data[r * 3 + 2] + 7;
    }
    const cx = try centerFit(a, x, 6);
    const cy = try centerFit(a, y, 6);
    const r = try rotate(a, cx.fit, cy.fit);
    const map = try affine(a, r, cx.mean, cy.mean, @sqrt(sumSquares(cy.fit) / sumSquares(cx.fit)));
    const actual = try applyAffine(a, x, map);
    for (actual.data, y.data) |v, expected| try std.testing.expectApproxEqAbs(expected, v, 1e-8);
}

test "platos PCA and ridge preserve a synthetic paired subspace" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    const x = try matrix(a, 6, 3);
    @memcpy(x.data, &[_]f64{ 0, 0, 0, 1, 2, 0, -2, 1, 0, 3, -1, 0, -1, -3, 0, 2, 4, 0 });
    const y = try matrix(a, 6, 3);
    for (0..6) |r| {
        y.data[r * 3] = 2 * x.data[r * 3 + 1] + 4;
        y.data[r * 3 + 1] = -2 * x.data[r * 3] - 3;
        y.data[r * 3 + 2] = 7;
    }
    const cx = try centerFit(a, x, 6);
    const cy = try centerFit(a, y, 6);
    const sx = try svd(a, cx.fit);
    const sy = try svd(a, cy.fit);
    for ([_]Method{ .{ .name = "pca", .rank = 2 }, .{ .name = "ridge", .ridge = 1e-9 } }) |method| {
        const fitted = try fitMapping(a, cx.fit, cy.fit, sx, sy, method);
        const map = try affine(a, fitted.weight, cx.mean, cy.mean, fitted.scale);
        const actual = try applyAffine(a, x, map);
        for (actual.data, y.data) |v, expected| try std.testing.expectApproxEqAbs(expected, v, 1e-6);
    }
}

test "platos capture callback copies only the terminal token" {
    var values: [2 * PLATO_DIM]f32 = @splat(0);
    var seen: [2]bool = @splat(false);
    const source: [PLATO_DIM]f32 = @splat(3);
    terminal_features = &values;
    terminal_seen = &seen;
    terminal_token = 4;
    defer {
        terminal_features = &.{};
        terminal_seen = &.{};
    }
    captureTerminal(10, 1, 3, PLATO_DIM, &source);
    try std.testing.expect(!seen[1]);
    captureTerminal(10, 1, 4, PLATO_DIM, &source);
    try std.testing.expect(seen[1] and !seen[0]);
    try std.testing.expectEqual(@as(f32, 3), values[PLATO_DIM]);
}
