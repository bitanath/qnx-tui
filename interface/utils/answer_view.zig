const table_spec = @import("table_spec.zig");
const TableSpec = table_spec.TableSpec;

pub const MetaItem = struct { key: []const u8, value: []const u8 };

pub const SearchResult = struct {
    id: []const u8,
    type: []const u8,
    score: f64,
    when: []const u8,
    title: []const u8,
    snippet: []const u8,
};

pub const MatrixView = struct {
    row_labels: []const []const u8,
    col_labels: []const []const u8,
    data: []const []const f64,
};

pub const TranscriptLine = struct {
    speaker: []const u8,
    text: []const u8,
    at: ?f64 = null,
    end: ?f64 = null,
    inferred: bool = false,
};

pub const AnswerDetail = struct {
    meta: []const MetaItem,
    body: ?[]const u8 = null,
    transcript: ?[]const TranscriptLine = null,
};

pub const AnswerView = struct {
    title: []const u8,
    markdown: ?[]const u8 = null,
    table: ?TableSpec = null,
    results: ?[]const SearchResult = null,
    detail: ?AnswerDetail = null,
    matrix: ?MatrixView = null,
    tables: ?[]const TableSpec = null,
    pending: ?[]const u8 = null,
};
