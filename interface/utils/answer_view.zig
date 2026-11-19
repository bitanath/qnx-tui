//! Port of Queen's `tui/src/utils/answer-view.ts` — the shapes the answer modal renders.

const table_spec = @import("table_spec.zig");
const TableSpec = table_spec.TableSpec;

pub const MetaItem = struct { key: []const u8, value: []const u8 };

/// One `/search` hit, pre-shaped for the result cards.
pub const SearchResult = struct {
    id: []const u8,
    type: []const u8,
    score: f64,
    when: []const u8,
    title: []const u8,
    snippet: []const u8,
};

/// A numeric matrix (loadings) for the factors modal.
pub const MatrixView = struct {
    row_labels: []const []const u8,
    col_labels: []const []const u8,
    data: []const []const f64,
};

/// One transcript utterance; `at`/`end` are ms.
pub const TranscriptLine = struct {
    speaker: []const u8,
    text: []const u8,
    at: ?f64 = null,
    end: ?f64 = null,
    inferred: bool = false,
};

/// Structured drill-down detail for one entity.
pub const AnswerDetail = struct {
    meta: []const MetaItem,
    body: ?[]const u8 = null,
    transcript: ?[]const TranscriptLine = null,
};

/// What the answer modal should render.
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
