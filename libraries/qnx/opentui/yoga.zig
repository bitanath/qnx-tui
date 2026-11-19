const __root = @This();
pub const __builtin = @import("std").zig.c_translation.builtins;
pub const __helpers = @import("std").zig.c_translation.helpers;
pub const _GCC_ATTR_ALIGN_64t = c_int;
pub const _GCC_ATTR_ALIGN_u64t = c_uint;
pub const _Int64t = _GCC_ATTR_ALIGN_64t;
pub const _Uint64t = _GCC_ATTR_ALIGN_u64t;
pub const _GCC_ATTR_ALIGN_u32t = c_uint;
pub const _GCC_ATTR_ALIGN_32t = c_int;
pub const _Uint32t = _GCC_ATTR_ALIGN_u32t;
pub const _Int32t = _GCC_ATTR_ALIGN_32t;
pub const _GCC_ATTR_ALIGN_16t = c_int;
pub const _GCC_ATTR_ALIGN_u16t = c_uint;
pub const _Int16t = _GCC_ATTR_ALIGN_16t;
pub const _Uint16t = _GCC_ATTR_ALIGN_u16t;
pub const _GCC_ATTR_ALIGN_8t = c_int;
pub const _GCC_ATTR_ALIGN_u8t = c_uint;
pub const _Int8t = _GCC_ATTR_ALIGN_8t;
pub const _Uint8t = _GCC_ATTR_ALIGN_u8t;
pub const _Uintptrt = _Uint64t;
pub const _Intptrt = _Int64t;
pub const _Size32t = _Uint32t;
pub const _Size64t = _Uint64t;
pub const _Ssize32t = _Int32t;
pub const _Ssize64t = _Int64t;
pub const _Sizet = _Uint64t;
pub const _Ssizet = _Int64t;
pub const _Ptrdifft = c_long;
pub const _Longlong = c_longlong;
pub const _ULonglong = c_ulonglong;
pub const _Maxalignt = extern struct {
    __ll: c_longlong = 0,
    __ld: c_longdouble = 0,
};
pub const struct___va_list_1 = extern struct {
    unnamed_0: ?*anyopaque = null,
    unnamed_1: ?*anyopaque = null,
    unnamed_2: ?*anyopaque = null,
    unnamed_3: c_int = 0,
    unnamed_4: c_int = 0,
};
pub const __builtin_va_list = struct___va_list_1;
pub const __gnuc_va_list = __builtin_va_list;
pub const __NTO_va_list = __gnuc_va_list;
pub const __jmpbufalign = c_ulong;
pub const _Uintptr64t = _Uint64t;
pub const _Uintptr32t = _Uint32t;
pub const _Intptr64t = _Int64t;
pub const _Intptr32t = _Int32t;
pub const _Paddr64t = _Uint64t;
pub const _Paddr32t = _Uint32t;
pub const _Paddrt = _Paddr64t;
pub const _Time32t = _Uint32t;
pub const _Time64t = _Int64t;
pub const _Timet = _Time64t;
pub const struct___iovec32 = extern struct {
    _iov_base: _Uintptr32t = 0,
    _iov_len: _Size32t = 0,
};
pub const struct___iovec64 = extern struct {
    _iov_base: _Uintptr64t = 0,
    _iov_len: _Size64t = 0,
};
const union_unnamed_2 = extern union {
    __count: c_uint,
};
pub const struct__sync_mutex = extern struct {
    __u: union_unnamed_2 = @import("std").mem.zeroes(union_unnamed_2),
    __owner: c_uint = 0,
};
const union_unnamed_3 = extern union {
    __clockid: c_int,
};
pub const struct__sync_cond = extern struct {
    __u: union_unnamed_3 = @import("std").mem.zeroes(union_unnamed_3),
    __owner: c_uint = 0,
};
const union_unnamed_4 = extern union {
    __count: c_uint,
    __fd: c_int,
};
pub const struct__sync_sem = extern struct {
    __u: union_unnamed_4 = @import("std").mem.zeroes(union_unnamed_4),
    __owner: c_uint = 0,
};
const union_unnamed_5 = extern union {
    __count: c_uint,
};
pub const struct__sync_rwlock = extern struct {
    __u: union_unnamed_5 = @import("std").mem.zeroes(union_unnamed_5),
    __owner: c_uint = 0,
};
pub const __exitfunc_t = fn (?*anyopaque) callconv(.c) void;
pub const __entryfunc_t = fn (?*anyopaque, ?*const fn (?*anyopaque) callconv(.c) ?*anyopaque) callconv(.c) void;
pub const _Intleast8t = _Int8t;
pub const _Uintleast8t = _Uint8t;
pub const _Intfast8t = _Int8t;
pub const _Uintfast8t = _Uint8t;
pub const _Intleast16t = _Int16t;
pub const _Uintleast16t = _Uint16t;
pub const _Intfast16t = _Int16t;
pub const _Uintfast16t = _Uint16t;
pub const _Intleast32t = _Int32t;
pub const _Uintleast32t = _Uint32t;
pub const _Intfast32t = _Int32t;
pub const _Uintfast32t = _Uint32t;
pub const _Intleast64t = _Int64t;
pub const _Uintleast64t = _Uint64t;
pub const _Intfast64t = _Int64t;
pub const _Uintfast64t = _Uint64t;
pub const _Intmaxt = _Int64t;
pub const _Uintmaxt = _Uint64t;
pub const _Wchart = c_uint;
pub const _Wintt = _Int32t;
pub const struct__Mbstatet = extern struct {
    _Wchar: _Wchart = 0,
    _Byte: c_ushort = 0,
    _State: c_ushort = 0,
};
pub const _Mbstatet = struct__Mbstatet;
pub const _Offt = _Int64t;
pub const _Off64t = _Int64t;
pub const struct__Fpost = extern struct {
    _Off: _Off64t = 0,
    _Wstate: _Mbstatet = @import("std").mem.zeroes(_Mbstatet),
};
pub const _Fpost = struct__Fpost;
pub const _int8 = _Int8t;
pub const _int16 = _Int16t;
pub const _int32 = _Int32t;
pub const _int64 = _Int64t;
pub const _intptr = _Intptrt;
pub const _uint8 = _Uint8t;
pub const _uint16 = _Uint16t;
pub const _uint32 = _Uint32t;
pub const _uint64 = _Uint64t;
pub const _uintptr = _Uintptrt;
pub const uintptr32_t = _Uintptr32t;
pub const uintptr64_t = _Uintptr64t;
pub const intleast8_t = _Intleast8t;
pub const uintleast8_t = _Uintleast8t;
pub const intfast8_t = _Intfast8t;
pub const uintfast8_t = _Uintfast8t;
pub const intleast16_t = _Intleast16t;
pub const uintleast16_t = _Uintleast16t;
pub const intfast16_t = _Intfast16t;
pub const uintfast16_t = _Uintfast16t;
pub const intleast32_t = _Intleast32t;
pub const uintleast32_t = _Uintleast32t;
pub const intfast32_t = _Intfast32t;
pub const uintfast32_t = _Uintfast32t;
pub const intleast64_t = _Intleast64t;
pub const uintleast64_t = _Uintleast64t;
pub const intfast64_t = _Intfast64t;
pub const uintfast64_t = _Uintfast64t;
pub const int_least8_t = _Intleast8t;
pub const uint_least8_t = _Uintleast8t;
pub const int_fast8_t = _Intfast8t;
pub const uint_fast8_t = _Uintfast8t;
pub const int_least16_t = _Intleast16t;
pub const uint_least16_t = _Uintleast16t;
pub const int_fast16_t = _Intfast16t;
pub const uint_fast16_t = _Uintfast16t;
pub const int_least32_t = _Intleast32t;
pub const uint_least32_t = _Uintleast32t;
pub const int_fast32_t = _Intfast32t;
pub const uint_fast32_t = _Uintfast32t;
pub const int_least64_t = _Intleast64t;
pub const uint_least64_t = _Uintleast64t;
pub const int_fast64_t = _Intfast64t;
pub const uint_fast64_t = _Uintfast64t;
pub const intmax_t = _Intmaxt;
pub const uintmax_t = _Uintmaxt;
pub const va_list = __NTO_va_list;
pub const _Sysch_t = u8;
pub const char16_t = c_ushort;
pub const char32_t = c_uint;
pub extern fn _Locksyslock(__lockno: c_int) void;
pub extern fn _Unlocksyslock(__lockno: c_int) void;
pub const rsize_t = _Sizet;
pub const ptrdiff_t = _Ptrdifft;
pub const wchar_t = _Wchart;
pub const max_align_t = _Maxalignt;
pub const YGAlignAuto: c_int = 0;
pub const YGAlignFlexStart: c_int = 1;
pub const YGAlignCenter: c_int = 2;
pub const YGAlignFlexEnd: c_int = 3;
pub const YGAlignStretch: c_int = 4;
pub const YGAlignBaseline: c_int = 5;
pub const YGAlignSpaceBetween: c_int = 6;
pub const YGAlignSpaceAround: c_int = 7;
pub const YGAlignSpaceEvenly: c_int = 8;
pub const YGAlignStart: c_int = 9;
pub const YGAlignEnd: c_int = 10;
pub const enum_YGAlign = c_uint;
pub const YGAlign = enum_YGAlign;
pub extern fn YGAlignToString(YGAlign) [*c]const u8;
pub const YGBoxSizingBorderBox: c_int = 0;
pub const YGBoxSizingContentBox: c_int = 1;
pub const enum_YGBoxSizing = c_uint;
pub const YGBoxSizing = enum_YGBoxSizing;
pub extern fn YGBoxSizingToString(YGBoxSizing) [*c]const u8;
pub const YGDimensionWidth: c_int = 0;
pub const YGDimensionHeight: c_int = 1;
pub const enum_YGDimension = c_uint;
pub const YGDimension = enum_YGDimension;
pub extern fn YGDimensionToString(YGDimension) [*c]const u8;
pub const YGDirectionInherit: c_int = 0;
pub const YGDirectionLTR: c_int = 1;
pub const YGDirectionRTL: c_int = 2;
pub const enum_YGDirection = c_uint;
pub const YGDirection = enum_YGDirection;
pub extern fn YGDirectionToString(YGDirection) [*c]const u8;
pub const YGDisplayFlex: c_int = 0;
pub const YGDisplayNone: c_int = 1;
pub const YGDisplayContents: c_int = 2;
pub const YGDisplayGrid: c_int = 3;
pub const enum_YGDisplay = c_uint;
pub const YGDisplay = enum_YGDisplay;
pub extern fn YGDisplayToString(YGDisplay) [*c]const u8;
pub const YGEdgeLeft: c_int = 0;
pub const YGEdgeTop: c_int = 1;
pub const YGEdgeRight: c_int = 2;
pub const YGEdgeBottom: c_int = 3;
pub const YGEdgeStart: c_int = 4;
pub const YGEdgeEnd: c_int = 5;
pub const YGEdgeHorizontal: c_int = 6;
pub const YGEdgeVertical: c_int = 7;
pub const YGEdgeAll: c_int = 8;
pub const enum_YGEdge = c_uint;
pub const YGEdge = enum_YGEdge;
pub extern fn YGEdgeToString(YGEdge) [*c]const u8;
pub const YGErrataNone: c_int = 0;
pub const YGErrataStretchFlexBasis: c_int = 1;
pub const YGErrataAbsolutePositionWithoutInsetsExcludesPadding: c_int = 2;
pub const YGErrataAbsolutePercentAgainstInnerSize: c_int = 4;
pub const YGErrataMinSizeUndefinedInsteadOfAuto: c_int = 8;
pub const YGErrataFlexFirstPassUsesRunningTotals: c_int = 16;
pub const YGErrataAll: c_int = 2147483647;
pub const YGErrataClassic: c_int = 2147483646;
pub const enum_YGErrata = c_uint;
pub const YGErrata = enum_YGErrata;
pub extern fn YGErrataToString(YGErrata) [*c]const u8;
pub const YGExperimentalFeatureWebFlexBasis: c_int = 0;
pub const YGExperimentalFeatureFixFlexBasisFitContent: c_int = 1;
pub const enum_YGExperimentalFeature = c_uint;
pub const YGExperimentalFeature = enum_YGExperimentalFeature;
pub extern fn YGExperimentalFeatureToString(YGExperimentalFeature) [*c]const u8;
pub const YGFlexDirectionColumn: c_int = 0;
pub const YGFlexDirectionColumnReverse: c_int = 1;
pub const YGFlexDirectionRow: c_int = 2;
pub const YGFlexDirectionRowReverse: c_int = 3;
pub const enum_YGFlexDirection = c_uint;
pub const YGFlexDirection = enum_YGFlexDirection;
pub extern fn YGFlexDirectionToString(YGFlexDirection) [*c]const u8;
pub const YGGridTrackTypeAuto: c_int = 0;
pub const YGGridTrackTypePoints: c_int = 1;
pub const YGGridTrackTypePercent: c_int = 2;
pub const YGGridTrackTypeFr: c_int = 3;
pub const YGGridTrackTypeMinmax: c_int = 4;
pub const enum_YGGridTrackType = c_uint;
pub const YGGridTrackType = enum_YGGridTrackType;
pub extern fn YGGridTrackTypeToString(YGGridTrackType) [*c]const u8;
pub const YGGutterColumn: c_int = 0;
pub const YGGutterRow: c_int = 1;
pub const YGGutterAll: c_int = 2;
pub const enum_YGGutter = c_uint;
pub const YGGutter = enum_YGGutter;
pub extern fn YGGutterToString(YGGutter) [*c]const u8;
pub const YGJustifyAuto: c_int = 0;
pub const YGJustifyFlexStart: c_int = 1;
pub const YGJustifyCenter: c_int = 2;
pub const YGJustifyFlexEnd: c_int = 3;
pub const YGJustifySpaceBetween: c_int = 4;
pub const YGJustifySpaceAround: c_int = 5;
pub const YGJustifySpaceEvenly: c_int = 6;
pub const YGJustifyStretch: c_int = 7;
pub const YGJustifyStart: c_int = 8;
pub const YGJustifyEnd: c_int = 9;
pub const enum_YGJustify = c_uint;
pub const YGJustify = enum_YGJustify;
pub extern fn YGJustifyToString(YGJustify) [*c]const u8;
pub const YGLogLevelError: c_int = 0;
pub const YGLogLevelWarn: c_int = 1;
pub const YGLogLevelInfo: c_int = 2;
pub const YGLogLevelDebug: c_int = 3;
pub const YGLogLevelVerbose: c_int = 4;
pub const YGLogLevelFatal: c_int = 5;
pub const enum_YGLogLevel = c_uint;
pub const YGLogLevel = enum_YGLogLevel;
pub extern fn YGLogLevelToString(YGLogLevel) [*c]const u8;
pub const YGMeasureModeUndefined: c_int = 0;
pub const YGMeasureModeExactly: c_int = 1;
pub const YGMeasureModeAtMost: c_int = 2;
pub const enum_YGMeasureMode = c_uint;
pub const YGMeasureMode = enum_YGMeasureMode;
pub extern fn YGMeasureModeToString(YGMeasureMode) [*c]const u8;
pub const YGNodeTypeDefault: c_int = 0;
pub const YGNodeTypeText: c_int = 1;
pub const enum_YGNodeType = c_uint;
pub const YGNodeType = enum_YGNodeType;
pub extern fn YGNodeTypeToString(YGNodeType) [*c]const u8;
pub const YGOverflowVisible: c_int = 0;
pub const YGOverflowHidden: c_int = 1;
pub const YGOverflowScroll: c_int = 2;
pub const enum_YGOverflow = c_uint;
pub const YGOverflow = enum_YGOverflow;
pub extern fn YGOverflowToString(YGOverflow) [*c]const u8;
pub const YGPositionTypeStatic: c_int = 0;
pub const YGPositionTypeRelative: c_int = 1;
pub const YGPositionTypeAbsolute: c_int = 2;
pub const enum_YGPositionType = c_uint;
pub const YGPositionType = enum_YGPositionType;
pub extern fn YGPositionTypeToString(YGPositionType) [*c]const u8;
pub const YGUnitUndefined: c_int = 0;
pub const YGUnitPoint: c_int = 1;
pub const YGUnitPercent: c_int = 2;
pub const YGUnitAuto: c_int = 3;
pub const YGUnitMaxContent: c_int = 4;
pub const YGUnitFitContent: c_int = 5;
pub const YGUnitStretch: c_int = 6;
pub const enum_YGUnit = c_uint;
pub const YGUnit = enum_YGUnit;
pub extern fn YGUnitToString(YGUnit) [*c]const u8;
pub const YGWrapNoWrap: c_int = 0;
pub const YGWrapWrap: c_int = 1;
pub const YGWrapWrapReverse: c_int = 2;
pub const enum_YGWrap = c_uint;
pub const YGWrap = enum_YGWrap;
pub extern fn YGWrapToString(YGWrap) [*c]const u8;
pub const struct_YGNode = opaque {
    pub const YGNodeClone = __root.YGNodeClone;
    pub const YGNodeFree = __root.YGNodeFree;
    pub const YGNodeFreeRecursive = __root.YGNodeFreeRecursive;
    pub const YGNodeFinalize = __root.YGNodeFinalize;
    pub const YGNodeReset = __root.YGNodeReset;
    pub const YGNodeCalculateLayout = __root.YGNodeCalculateLayout;
    pub const YGNodeGetHasNewLayout = __root.YGNodeGetHasNewLayout;
    pub const YGNodeSetHasNewLayout = __root.YGNodeSetHasNewLayout;
    pub const YGNodeIsDirty = __root.YGNodeIsDirty;
    pub const YGNodeMarkDirty = __root.YGNodeMarkDirty;
    pub const YGNodeSetDirtiedFunc = __root.YGNodeSetDirtiedFunc;
    pub const YGNodeGetDirtiedFunc = __root.YGNodeGetDirtiedFunc;
    pub const YGNodeInsertChild = __root.YGNodeInsertChild;
    pub const YGNodeSwapChild = __root.YGNodeSwapChild;
    pub const YGNodeRemoveChild = __root.YGNodeRemoveChild;
    pub const YGNodeRemoveAllChildren = __root.YGNodeRemoveAllChildren;
    pub const YGNodeSetChildren = __root.YGNodeSetChildren;
    pub const YGNodeGetChild = __root.YGNodeGetChild;
    pub const YGNodeGetChildCount = __root.YGNodeGetChildCount;
    pub const YGNodeGetOwner = __root.YGNodeGetOwner;
    pub const YGNodeGetParent = __root.YGNodeGetParent;
    pub const YGNodeSetConfig = __root.YGNodeSetConfig;
    pub const YGNodeGetConfig = __root.YGNodeGetConfig;
    pub const YGNodeSetContext = __root.YGNodeSetContext;
    pub const YGNodeGetContext = __root.YGNodeGetContext;
    pub const YGNodeSetMeasureFunc = __root.YGNodeSetMeasureFunc;
    pub const YGNodeHasMeasureFunc = __root.YGNodeHasMeasureFunc;
    pub const YGNodeSetMinContentMeasureFunc = __root.YGNodeSetMinContentMeasureFunc;
    pub const YGNodeHasMinContentMeasureFunc = __root.YGNodeHasMinContentMeasureFunc;
    pub const YGNodeSetMinContentWidth = __root.YGNodeSetMinContentWidth;
    pub const YGNodeSetMinContentHeight = __root.YGNodeSetMinContentHeight;
    pub const YGNodeGetMinContentWidth = __root.YGNodeGetMinContentWidth;
    pub const YGNodeGetMinContentHeight = __root.YGNodeGetMinContentHeight;
    pub const YGNodeSetBaselineFunc = __root.YGNodeSetBaselineFunc;
    pub const YGNodeHasBaselineFunc = __root.YGNodeHasBaselineFunc;
    pub const YGNodeSetIsReferenceBaseline = __root.YGNodeSetIsReferenceBaseline;
    pub const YGNodeIsReferenceBaseline = __root.YGNodeIsReferenceBaseline;
    pub const YGNodeSetNodeType = __root.YGNodeSetNodeType;
    pub const YGNodeGetNodeType = __root.YGNodeGetNodeType;
    pub const YGNodeSetAlwaysFormsContainingBlock = __root.YGNodeSetAlwaysFormsContainingBlock;
    pub const YGNodeGetAlwaysFormsContainingBlock = __root.YGNodeGetAlwaysFormsContainingBlock;
    pub const YGNodeLayoutGetLeft = __root.YGNodeLayoutGetLeft;
    pub const YGNodeLayoutGetTop = __root.YGNodeLayoutGetTop;
    pub const YGNodeLayoutGetRight = __root.YGNodeLayoutGetRight;
    pub const YGNodeLayoutGetBottom = __root.YGNodeLayoutGetBottom;
    pub const YGNodeLayoutGetWidth = __root.YGNodeLayoutGetWidth;
    pub const YGNodeLayoutGetHeight = __root.YGNodeLayoutGetHeight;
    pub const YGNodeLayoutGetDirection = __root.YGNodeLayoutGetDirection;
    pub const YGNodeLayoutGetHadOverflow = __root.YGNodeLayoutGetHadOverflow;
    pub const YGNodeLayoutGetMargin = __root.YGNodeLayoutGetMargin;
    pub const YGNodeLayoutGetBorder = __root.YGNodeLayoutGetBorder;
    pub const YGNodeLayoutGetPadding = __root.YGNodeLayoutGetPadding;
    pub const YGNodeLayoutGetRawHeight = __root.YGNodeLayoutGetRawHeight;
    pub const YGNodeLayoutGetRawWidth = __root.YGNodeLayoutGetRawWidth;
    pub const YGNodeCopyStyle = __root.YGNodeCopyStyle;
    pub const YGNodeStyleSetDirection = __root.YGNodeStyleSetDirection;
    pub const YGNodeStyleGetDirection = __root.YGNodeStyleGetDirection;
    pub const YGNodeStyleSetFlexDirection = __root.YGNodeStyleSetFlexDirection;
    pub const YGNodeStyleGetFlexDirection = __root.YGNodeStyleGetFlexDirection;
    pub const YGNodeStyleSetJustifyContent = __root.YGNodeStyleSetJustifyContent;
    pub const YGNodeStyleGetJustifyContent = __root.YGNodeStyleGetJustifyContent;
    pub const YGNodeStyleSetJustifyItems = __root.YGNodeStyleSetJustifyItems;
    pub const YGNodeStyleGetJustifyItems = __root.YGNodeStyleGetJustifyItems;
    pub const YGNodeStyleSetJustifySelf = __root.YGNodeStyleSetJustifySelf;
    pub const YGNodeStyleGetJustifySelf = __root.YGNodeStyleGetJustifySelf;
    pub const YGNodeStyleSetAlignContent = __root.YGNodeStyleSetAlignContent;
    pub const YGNodeStyleGetAlignContent = __root.YGNodeStyleGetAlignContent;
    pub const YGNodeStyleSetAlignItems = __root.YGNodeStyleSetAlignItems;
    pub const YGNodeStyleGetAlignItems = __root.YGNodeStyleGetAlignItems;
    pub const YGNodeStyleSetAlignSelf = __root.YGNodeStyleSetAlignSelf;
    pub const YGNodeStyleGetAlignSelf = __root.YGNodeStyleGetAlignSelf;
    pub const YGNodeStyleSetPositionType = __root.YGNodeStyleSetPositionType;
    pub const YGNodeStyleGetPositionType = __root.YGNodeStyleGetPositionType;
    pub const YGNodeStyleSetFlexWrap = __root.YGNodeStyleSetFlexWrap;
    pub const YGNodeStyleGetFlexWrap = __root.YGNodeStyleGetFlexWrap;
    pub const YGNodeStyleSetOverflow = __root.YGNodeStyleSetOverflow;
    pub const YGNodeStyleGetOverflow = __root.YGNodeStyleGetOverflow;
    pub const YGNodeStyleSetDisplay = __root.YGNodeStyleSetDisplay;
    pub const YGNodeStyleGetDisplay = __root.YGNodeStyleGetDisplay;
    pub const YGNodeStyleSetFlex = __root.YGNodeStyleSetFlex;
    pub const YGNodeStyleGetFlex = __root.YGNodeStyleGetFlex;
    pub const YGNodeStyleSetFlexGrow = __root.YGNodeStyleSetFlexGrow;
    pub const YGNodeStyleGetFlexGrow = __root.YGNodeStyleGetFlexGrow;
    pub const YGNodeStyleSetFlexShrink = __root.YGNodeStyleSetFlexShrink;
    pub const YGNodeStyleGetFlexShrink = __root.YGNodeStyleGetFlexShrink;
    pub const YGNodeStyleSetFlexBasis = __root.YGNodeStyleSetFlexBasis;
    pub const YGNodeStyleSetFlexBasisPercent = __root.YGNodeStyleSetFlexBasisPercent;
    pub const YGNodeStyleSetFlexBasisAuto = __root.YGNodeStyleSetFlexBasisAuto;
    pub const YGNodeStyleSetFlexBasisMaxContent = __root.YGNodeStyleSetFlexBasisMaxContent;
    pub const YGNodeStyleSetFlexBasisFitContent = __root.YGNodeStyleSetFlexBasisFitContent;
    pub const YGNodeStyleSetFlexBasisStretch = __root.YGNodeStyleSetFlexBasisStretch;
    pub const YGNodeStyleGetFlexBasis = __root.YGNodeStyleGetFlexBasis;
    pub const YGNodeStyleSetPosition = __root.YGNodeStyleSetPosition;
    pub const YGNodeStyleSetPositionPercent = __root.YGNodeStyleSetPositionPercent;
    pub const YGNodeStyleGetPosition = __root.YGNodeStyleGetPosition;
    pub const YGNodeStyleSetPositionAuto = __root.YGNodeStyleSetPositionAuto;
    pub const YGNodeStyleSetMargin = __root.YGNodeStyleSetMargin;
    pub const YGNodeStyleSetMarginPercent = __root.YGNodeStyleSetMarginPercent;
    pub const YGNodeStyleSetMarginAuto = __root.YGNodeStyleSetMarginAuto;
    pub const YGNodeStyleGetMargin = __root.YGNodeStyleGetMargin;
    pub const YGNodeStyleSetPadding = __root.YGNodeStyleSetPadding;
    pub const YGNodeStyleSetPaddingPercent = __root.YGNodeStyleSetPaddingPercent;
    pub const YGNodeStyleGetPadding = __root.YGNodeStyleGetPadding;
    pub const YGNodeStyleSetBorder = __root.YGNodeStyleSetBorder;
    pub const YGNodeStyleGetBorder = __root.YGNodeStyleGetBorder;
    pub const YGNodeStyleSetGap = __root.YGNodeStyleSetGap;
    pub const YGNodeStyleSetGapPercent = __root.YGNodeStyleSetGapPercent;
    pub const YGNodeStyleGetGap = __root.YGNodeStyleGetGap;
    pub const YGNodeStyleSetBoxSizing = __root.YGNodeStyleSetBoxSizing;
    pub const YGNodeStyleGetBoxSizing = __root.YGNodeStyleGetBoxSizing;
    pub const YGNodeStyleSetWidth = __root.YGNodeStyleSetWidth;
    pub const YGNodeStyleSetWidthPercent = __root.YGNodeStyleSetWidthPercent;
    pub const YGNodeStyleSetWidthAuto = __root.YGNodeStyleSetWidthAuto;
    pub const YGNodeStyleSetWidthMaxContent = __root.YGNodeStyleSetWidthMaxContent;
    pub const YGNodeStyleSetWidthFitContent = __root.YGNodeStyleSetWidthFitContent;
    pub const YGNodeStyleSetWidthStretch = __root.YGNodeStyleSetWidthStretch;
    pub const YGNodeStyleGetWidth = __root.YGNodeStyleGetWidth;
    pub const YGNodeStyleSetHeight = __root.YGNodeStyleSetHeight;
    pub const YGNodeStyleSetHeightPercent = __root.YGNodeStyleSetHeightPercent;
    pub const YGNodeStyleSetHeightAuto = __root.YGNodeStyleSetHeightAuto;
    pub const YGNodeStyleSetHeightMaxContent = __root.YGNodeStyleSetHeightMaxContent;
    pub const YGNodeStyleSetHeightFitContent = __root.YGNodeStyleSetHeightFitContent;
    pub const YGNodeStyleSetHeightStretch = __root.YGNodeStyleSetHeightStretch;
    pub const YGNodeStyleGetHeight = __root.YGNodeStyleGetHeight;
    pub const YGNodeStyleSetMinWidth = __root.YGNodeStyleSetMinWidth;
    pub const YGNodeStyleSetMinWidthPercent = __root.YGNodeStyleSetMinWidthPercent;
    pub const YGNodeStyleSetMinWidthMaxContent = __root.YGNodeStyleSetMinWidthMaxContent;
    pub const YGNodeStyleSetMinWidthFitContent = __root.YGNodeStyleSetMinWidthFitContent;
    pub const YGNodeStyleSetMinWidthStretch = __root.YGNodeStyleSetMinWidthStretch;
    pub const YGNodeStyleGetMinWidth = __root.YGNodeStyleGetMinWidth;
    pub const YGNodeStyleSetMinHeight = __root.YGNodeStyleSetMinHeight;
    pub const YGNodeStyleSetMinHeightPercent = __root.YGNodeStyleSetMinHeightPercent;
    pub const YGNodeStyleSetMinHeightMaxContent = __root.YGNodeStyleSetMinHeightMaxContent;
    pub const YGNodeStyleSetMinHeightFitContent = __root.YGNodeStyleSetMinHeightFitContent;
    pub const YGNodeStyleSetMinHeightStretch = __root.YGNodeStyleSetMinHeightStretch;
    pub const YGNodeStyleGetMinHeight = __root.YGNodeStyleGetMinHeight;
    pub const YGNodeStyleSetMaxWidth = __root.YGNodeStyleSetMaxWidth;
    pub const YGNodeStyleSetMaxWidthPercent = __root.YGNodeStyleSetMaxWidthPercent;
    pub const YGNodeStyleSetMaxWidthMaxContent = __root.YGNodeStyleSetMaxWidthMaxContent;
    pub const YGNodeStyleSetMaxWidthFitContent = __root.YGNodeStyleSetMaxWidthFitContent;
    pub const YGNodeStyleSetMaxWidthStretch = __root.YGNodeStyleSetMaxWidthStretch;
    pub const YGNodeStyleGetMaxWidth = __root.YGNodeStyleGetMaxWidth;
    pub const YGNodeStyleSetMaxHeight = __root.YGNodeStyleSetMaxHeight;
    pub const YGNodeStyleSetMaxHeightPercent = __root.YGNodeStyleSetMaxHeightPercent;
    pub const YGNodeStyleSetMaxHeightMaxContent = __root.YGNodeStyleSetMaxHeightMaxContent;
    pub const YGNodeStyleSetMaxHeightFitContent = __root.YGNodeStyleSetMaxHeightFitContent;
    pub const YGNodeStyleSetMaxHeightStretch = __root.YGNodeStyleSetMaxHeightStretch;
    pub const YGNodeStyleGetMaxHeight = __root.YGNodeStyleGetMaxHeight;
    pub const YGNodeStyleSetAspectRatio = __root.YGNodeStyleSetAspectRatio;
    pub const YGNodeStyleGetAspectRatio = __root.YGNodeStyleGetAspectRatio;
    pub const YGNodeStyleSetGridColumnStart = __root.YGNodeStyleSetGridColumnStart;
    pub const YGNodeStyleSetGridColumnStartAuto = __root.YGNodeStyleSetGridColumnStartAuto;
    pub const YGNodeStyleSetGridColumnStartSpan = __root.YGNodeStyleSetGridColumnStartSpan;
    pub const YGNodeStyleGetGridColumnStart = __root.YGNodeStyleGetGridColumnStart;
    pub const YGNodeStyleSetGridColumnEnd = __root.YGNodeStyleSetGridColumnEnd;
    pub const YGNodeStyleSetGridColumnEndAuto = __root.YGNodeStyleSetGridColumnEndAuto;
    pub const YGNodeStyleSetGridColumnEndSpan = __root.YGNodeStyleSetGridColumnEndSpan;
    pub const YGNodeStyleGetGridColumnEnd = __root.YGNodeStyleGetGridColumnEnd;
    pub const YGNodeStyleSetGridRowStart = __root.YGNodeStyleSetGridRowStart;
    pub const YGNodeStyleSetGridRowStartAuto = __root.YGNodeStyleSetGridRowStartAuto;
    pub const YGNodeStyleSetGridRowStartSpan = __root.YGNodeStyleSetGridRowStartSpan;
    pub const YGNodeStyleGetGridRowStart = __root.YGNodeStyleGetGridRowStart;
    pub const YGNodeStyleSetGridRowEnd = __root.YGNodeStyleSetGridRowEnd;
    pub const YGNodeStyleSetGridRowEndAuto = __root.YGNodeStyleSetGridRowEndAuto;
    pub const YGNodeStyleSetGridRowEndSpan = __root.YGNodeStyleSetGridRowEndSpan;
    pub const YGNodeStyleGetGridRowEnd = __root.YGNodeStyleGetGridRowEnd;
    pub const YGNodeStyleSetGridTemplateColumnsCount = __root.YGNodeStyleSetGridTemplateColumnsCount;
    pub const YGNodeStyleSetGridTemplateColumn = __root.YGNodeStyleSetGridTemplateColumn;
    pub const YGNodeStyleSetGridTemplateColumnMinMax = __root.YGNodeStyleSetGridTemplateColumnMinMax;
    pub const YGNodeStyleSetGridTemplateRowsCount = __root.YGNodeStyleSetGridTemplateRowsCount;
    pub const YGNodeStyleSetGridTemplateRow = __root.YGNodeStyleSetGridTemplateRow;
    pub const YGNodeStyleSetGridTemplateRowMinMax = __root.YGNodeStyleSetGridTemplateRowMinMax;
    pub const YGNodeStyleSetGridAutoColumnsCount = __root.YGNodeStyleSetGridAutoColumnsCount;
    pub const YGNodeStyleSetGridAutoColumn = __root.YGNodeStyleSetGridAutoColumn;
    pub const YGNodeStyleSetGridAutoColumnMinMax = __root.YGNodeStyleSetGridAutoColumnMinMax;
    pub const YGNodeStyleSetGridAutoRowsCount = __root.YGNodeStyleSetGridAutoRowsCount;
    pub const YGNodeStyleSetGridAutoRow = __root.YGNodeStyleSetGridAutoRow;
    pub const YGNodeStyleSetGridAutoRowMinMax = __root.YGNodeStyleSetGridAutoRowMinMax;
    pub const otYogaNodeFree = __root.otYogaNodeFree;
    pub const otYogaNodeReset = __root.otYogaNodeReset;
    pub const otYogaNodeStorageBytes = __root.otYogaNodeStorageBytes;
    pub const otYogaNodeCopyStyle = __root.otYogaNodeCopyStyle;
    pub const otYogaNodeInsertChild = __root.otYogaNodeInsertChild;
    pub const otYogaNodeMoveChild = __root.otYogaNodeMoveChild;
    pub const otYogaNodeRemoveChild = __root.otYogaNodeRemoveChild;
    pub const otYogaNodeRemoveChildAt = __root.otYogaNodeRemoveChildAt;
    pub const otYogaNodeRemoveAllChildren = __root.otYogaNodeRemoveAllChildren;
    pub const otYogaNodeCalculateLayout = __root.otYogaNodeCalculateLayout;
    pub const otYogaNodeMarkDirty = __root.otYogaNodeMarkDirty;
    pub const otYogaNodeSetMeasureFunc = __root.otYogaNodeSetMeasureFunc;
    pub const otYogaNodeInvalidateMeasure = __root.otYogaNodeInvalidateMeasure;
    pub const otYogaNodeForgetMeasurements = __root.otYogaNodeForgetMeasurements;
    pub const otYogaNodeGetComputedLayout = __root.otYogaNodeGetComputedLayout;
    pub const otYogaNodeLayoutGetEdge = __root.otYogaNodeLayoutGetEdge;
    pub const otYogaNodeStyleSetEnum = __root.otYogaNodeStyleSetEnum;
    pub const otYogaNodeStyleGetEnum = __root.otYogaNodeStyleGetEnum;
    pub const otYogaNodeStyleSetFloat = __root.otYogaNodeStyleSetFloat;
    pub const otYogaNodeStyleGetFloat = __root.otYogaNodeStyleGetFloat;
    pub const otYogaNodeStyleSetBorder = __root.otYogaNodeStyleSetBorder;
    pub const otYogaNodeStyleGetBorder = __root.otYogaNodeStyleGetBorder;
    pub const otYogaNodeStyleSetValue = __root.otYogaNodeStyleSetValue;
    pub const otYogaNodeStyleSetDimension = __root.otYogaNodeStyleSetDimension;
    pub const otYogaNodeStyleSetPositions = __root.otYogaNodeStyleSetPositions;
    pub const otYogaNodeStyleGetValue = __root.otYogaNodeStyleGetValue;
    pub const otYogaNodeSetFlag = __root.otYogaNodeSetFlag;
    pub const otYogaTestContentsChildCount = __root.otYogaTestContentsChildCount;
};
pub const YGNodeRef = ?*struct_YGNode;
pub const YGNodeConstRef = ?*const struct_YGNode;
pub const struct_YGConfig = opaque {
    pub const YGConfigFree = __root.YGConfigFree;
    pub const YGConfigSetUseWebDefaults = __root.YGConfigSetUseWebDefaults;
    pub const YGConfigGetUseWebDefaults = __root.YGConfigGetUseWebDefaults;
    pub const YGConfigSetPointScaleFactor = __root.YGConfigSetPointScaleFactor;
    pub const YGConfigGetPointScaleFactor = __root.YGConfigGetPointScaleFactor;
    pub const YGConfigSetErrata = __root.YGConfigSetErrata;
    pub const YGConfigGetErrata = __root.YGConfigGetErrata;
    pub const YGConfigSetLogger = __root.YGConfigSetLogger;
    pub const YGConfigSetContext = __root.YGConfigSetContext;
    pub const YGConfigGetContext = __root.YGConfigGetContext;
    pub const YGConfigSetExperimentalFeatureEnabled = __root.YGConfigSetExperimentalFeatureEnabled;
    pub const YGConfigIsExperimentalFeatureEnabled = __root.YGConfigIsExperimentalFeatureEnabled;
    pub const YGConfigSetCloneNodeFunc = __root.YGConfigSetCloneNodeFunc;
    pub const YGNodeNewWithConfig = __root.YGNodeNewWithConfig;
    pub const otYogaConfigSetRoundsPositionsFromAbsoluteEdges = __root.otYogaConfigSetRoundsPositionsFromAbsoluteEdges;
    pub const otYogaNodeCreate = __root.otYogaNodeCreate;
    pub const otYogaTestLogMessage = __root.otYogaTestLogMessage;
};
pub const YGConfigRef = ?*struct_YGConfig;
pub const YGConfigConstRef = ?*const struct_YGConfig;
pub extern fn YGConfigNew() YGConfigRef;
pub extern fn YGConfigFree(config: YGConfigRef) void;
pub extern fn YGConfigGetDefault() YGConfigConstRef;
pub extern fn YGConfigSetUseWebDefaults(config: YGConfigRef, enabled: bool) void;
pub extern fn YGConfigGetUseWebDefaults(config: YGConfigConstRef) bool;
pub extern fn YGConfigSetPointScaleFactor(config: YGConfigRef, pixelsInPoint: f32) void;
pub extern fn YGConfigGetPointScaleFactor(config: YGConfigConstRef) f32;
pub extern fn YGConfigSetErrata(config: YGConfigRef, errata: YGErrata) void;
pub extern fn YGConfigGetErrata(config: YGConfigConstRef) YGErrata;
pub const YGLogger = ?*const fn (config: YGConfigConstRef, node: YGNodeConstRef, level: YGLogLevel, format: [*c]const u8, args: va_list) callconv(.c) c_int;
pub extern fn YGConfigSetLogger(config: YGConfigRef, logger: YGLogger) void;
pub extern fn YGConfigSetContext(config: YGConfigRef, context: ?*anyopaque) void;
pub extern fn YGConfigGetContext(config: YGConfigConstRef) ?*anyopaque;
pub const YGCloneNodeFunc = ?*const fn (oldNode: YGNodeConstRef, owner: YGNodeConstRef, childIndex: usize) callconv(.c) YGNodeRef;
pub extern fn YGConfigSetExperimentalFeatureEnabled(config: YGConfigRef, feature: YGExperimentalFeature, enabled: bool) void;
pub extern fn YGConfigIsExperimentalFeatureEnabled(config: YGConfigConstRef, feature: YGExperimentalFeature) bool;
pub extern fn YGConfigSetCloneNodeFunc(config: YGConfigRef, callback: YGCloneNodeFunc) void;
pub extern fn YGNodeNew() YGNodeRef;
pub extern fn YGNodeNewWithConfig(config: YGConfigConstRef) YGNodeRef;
pub extern fn YGNodeClone(node: YGNodeConstRef) YGNodeRef;
pub extern fn YGNodeFree(node: YGNodeRef) void;
pub extern fn YGNodeFreeRecursive(node: YGNodeRef) void;
pub extern fn YGNodeFinalize(node: YGNodeRef) void;
pub extern fn YGNodeReset(node: YGNodeRef) void;
pub extern fn YGNodeCalculateLayout(node: YGNodeRef, availableWidth: f32, availableHeight: f32, ownerDirection: YGDirection) void;
pub extern fn YGNodeGetHasNewLayout(node: YGNodeConstRef) bool;
pub extern fn YGNodeSetHasNewLayout(node: YGNodeRef, hasNewLayout: bool) void;
pub extern fn YGNodeIsDirty(node: YGNodeConstRef) bool;
pub extern fn YGNodeMarkDirty(node: YGNodeRef) void;
pub const YGDirtiedFunc = ?*const fn (node: YGNodeConstRef) callconv(.c) void;
pub extern fn YGNodeSetDirtiedFunc(node: YGNodeRef, dirtiedFunc: YGDirtiedFunc) void;
pub extern fn YGNodeGetDirtiedFunc(node: YGNodeConstRef) YGDirtiedFunc;
pub extern fn YGNodeInsertChild(node: YGNodeRef, child: YGNodeRef, index: usize) void;
pub extern fn YGNodeSwapChild(node: YGNodeRef, child: YGNodeRef, index: usize) void;
pub extern fn YGNodeRemoveChild(node: YGNodeRef, child: YGNodeRef) void;
pub extern fn YGNodeRemoveAllChildren(node: YGNodeRef) void;
pub extern fn YGNodeSetChildren(owner: YGNodeRef, children: [*c]const YGNodeRef, count: usize) void;
pub extern fn YGNodeGetChild(node: YGNodeRef, index: usize) YGNodeRef;
pub extern fn YGNodeGetChildCount(node: YGNodeConstRef) usize;
pub extern fn YGNodeGetOwner(node: YGNodeRef) YGNodeRef;
pub extern fn YGNodeGetParent(node: YGNodeRef) YGNodeRef;
pub extern fn YGNodeSetConfig(node: YGNodeRef, config: YGConfigRef) void;
pub extern fn YGNodeGetConfig(node: YGNodeRef) YGConfigConstRef;
pub extern fn YGNodeSetContext(node: YGNodeRef, context: ?*anyopaque) void;
pub extern fn YGNodeGetContext(node: YGNodeConstRef) ?*anyopaque;
pub const struct_YGSize = extern struct {
    width: f32 align(2) = 0,
    height: f32 align(2) = 0,
};
pub const YGSize = struct_YGSize;
pub const YGMeasureFunc = ?*const fn (node: YGNodeConstRef, width: f32, widthMode: YGMeasureMode, height: f32, heightMode: YGMeasureMode) callconv(.c) YGSize;
pub extern fn YGNodeSetMeasureFunc(node: YGNodeRef, measureFunc: YGMeasureFunc) void;
pub extern fn YGNodeHasMeasureFunc(node: YGNodeConstRef) bool;
pub const YGMinContentMeasureFunc = ?*const fn (node: YGNodeConstRef, width: f32, widthMode: YGMeasureMode, height: f32, heightMode: YGMeasureMode) callconv(.c) YGSize;
pub extern fn YGNodeSetMinContentMeasureFunc(node: YGNodeRef, minContentMeasureFunc: YGMinContentMeasureFunc) void;
pub extern fn YGNodeHasMinContentMeasureFunc(node: YGNodeConstRef) bool;
pub extern fn YGNodeSetMinContentWidth(node: YGNodeRef, minContentWidth: f32) void;
pub extern fn YGNodeSetMinContentHeight(node: YGNodeRef, minContentHeight: f32) void;
pub extern fn YGNodeGetMinContentWidth(node: YGNodeConstRef) f32;
pub extern fn YGNodeGetMinContentHeight(node: YGNodeConstRef) f32;
pub const YGBaselineFunc = ?*const fn (node: YGNodeConstRef, width: f32, height: f32) callconv(.c) f32;
pub extern fn YGNodeSetBaselineFunc(node: YGNodeRef, baselineFunc: YGBaselineFunc) void;
pub extern fn YGNodeHasBaselineFunc(node: YGNodeConstRef) bool;
pub extern fn YGNodeSetIsReferenceBaseline(node: YGNodeRef, isReferenceBaseline: bool) void;
pub extern fn YGNodeIsReferenceBaseline(node: YGNodeConstRef) bool;
pub extern fn YGNodeSetNodeType(node: YGNodeRef, nodeType: YGNodeType) void;
pub extern fn YGNodeGetNodeType(node: YGNodeConstRef) YGNodeType;
pub extern fn YGNodeSetAlwaysFormsContainingBlock(node: YGNodeRef, alwaysFormsContainingBlock: bool) void;
pub extern fn YGNodeGetAlwaysFormsContainingBlock(node: YGNodeConstRef) bool;
pub extern fn YGNodeCanUseCachedMeasurement(widthMode: YGMeasureMode, availableWidth: f32, heightMode: YGMeasureMode, availableHeight: f32, lastWidthMode: YGMeasureMode, lastAvailableWidth: f32, lastHeightMode: YGMeasureMode, lastAvailableHeight: f32, lastComputedWidth: f32, lastComputedHeight: f32, marginRow: f32, marginColumn: f32, config: YGConfigRef) bool;
pub extern fn YGNodeLayoutGetLeft(node: YGNodeConstRef) f32;
pub extern fn YGNodeLayoutGetTop(node: YGNodeConstRef) f32;
pub extern fn YGNodeLayoutGetRight(node: YGNodeConstRef) f32;
pub extern fn YGNodeLayoutGetBottom(node: YGNodeConstRef) f32;
pub extern fn YGNodeLayoutGetWidth(node: YGNodeConstRef) f32;
pub extern fn YGNodeLayoutGetHeight(node: YGNodeConstRef) f32;
pub extern fn YGNodeLayoutGetDirection(node: YGNodeConstRef) YGDirection;
pub extern fn YGNodeLayoutGetHadOverflow(node: YGNodeConstRef) bool;
pub extern fn YGNodeLayoutGetMargin(node: YGNodeConstRef, edge: YGEdge) f32;
pub extern fn YGNodeLayoutGetBorder(node: YGNodeConstRef, edge: YGEdge) f32;
pub extern fn YGNodeLayoutGetPadding(node: YGNodeConstRef, edge: YGEdge) f32;
pub extern fn YGNodeLayoutGetRawHeight(node: YGNodeConstRef) f32;
pub extern fn YGNodeLayoutGetRawWidth(node: YGNodeConstRef) f32;
pub extern fn __fpclassifyd(f64) c_int;
pub extern fn __fpclassifyf(f32) c_int;
pub extern fn __fpclassifyl(c_longdouble) c_int;
pub extern fn __isfinitef(f32) c_int;
pub extern fn __isfinite(f64) c_int;
pub extern fn __isfinitel(c_longdouble) c_int;
pub extern fn __isinff(f32) c_int;
pub extern fn __isinf(f64) c_int;
pub extern fn __isinfl(c_longdouble) c_int;
pub extern fn __isnormalf(f32) c_int;
pub extern fn __isnormal(f64) c_int;
pub extern fn __isnormall(c_longdouble) c_int;
pub extern fn __signbit(f64) c_int;
pub extern fn __signbitf(f32) c_int;
pub extern fn __signbitl(c_longdouble) c_int;
pub fn __inline_isnan(__x: f64) callconv(.c) c_int {
    _ = &__x;
    return @intFromBool(__x != __x);
}
pub fn __inline_isnanf(__x: f32) callconv(.c) c_int {
    _ = &__x;
    return @intFromBool(__x != __x);
}
pub fn __inline_isnanl(__x: c_longdouble) callconv(.c) c_int {
    _ = &__x;
    return @intFromBool(__x != __x);
}
pub const double_t = f64;
pub const float_t = f32;
pub extern var signgam: c_int;
pub extern fn acos(f64) f64;
pub extern fn asin(f64) f64;
pub extern fn atan(f64) f64;
pub extern fn atan2(f64, f64) f64;
pub extern fn cos(f64) f64;
pub extern fn sin(f64) f64;
pub extern fn tan(f64) f64;
pub extern fn cosh(f64) f64;
pub extern fn sinh(f64) f64;
pub extern fn tanh(f64) f64;
pub extern fn exp(f64) f64;
pub extern fn frexp(f64, [*c]c_int) f64;
pub extern fn ldexp(f64, c_int) f64;
pub extern fn log(f64) f64;
pub extern fn log10(f64) f64;
pub extern fn modf(f64, [*c]f64) f64;
pub extern fn pow(f64, f64) f64;
pub extern fn sqrt(f64) f64;
pub extern fn ceil(f64) f64;
pub extern fn fabs(f64) f64;
pub extern fn floor(f64) f64;
pub extern fn fmod(f64, f64) f64;
pub extern fn j0(f64) f64;
pub extern fn j1(f64) f64;
pub extern fn jn(c_int, f64) f64;
pub extern fn scalb(f64, f64) f64;
pub extern fn y0(f64) f64;
pub extern fn y1(f64) f64;
pub extern fn yn(c_int, f64) f64;
pub extern fn acosh(f64) f64;
pub extern fn asinh(f64) f64;
pub extern fn atanh(f64) f64;
pub extern fn cbrt(f64) f64;
pub extern fn erf(f64) f64;
pub extern fn erfc(f64) f64;
pub extern fn expm1(f64) f64;
pub extern fn hypot(f64, f64) f64;
pub extern fn ilogb(f64) c_int;
pub extern fn lgamma(f64) f64;
pub extern fn log1p(f64) f64;
pub extern fn logb(f64) f64;
pub extern fn nextafter(f64, f64) f64;
pub extern fn remainder(f64, f64) f64;
pub extern fn rint(f64) f64;
pub extern fn j0f(f32) f32;
pub extern fn j1f(f32) f32;
pub extern fn jnf(c_int, f32) f32;
pub extern fn y0f(f32) f32;
pub extern fn y1f(f32) f32;
pub extern fn ynf(c_int, f32) f32;
pub extern fn lgamma_r(f64, [*c]c_int) f64;
pub extern fn lgammaf_r(f32, [*c]c_int) f32;
pub extern fn lgammal_r(c_longdouble, [*c]c_int) c_longdouble;
pub extern fn sincos(f64, [*c]f64, [*c]f64) void;
pub extern fn sincosf(f32, [*c]f32, [*c]f32) void;
pub extern fn sincosl(c_longdouble, [*c]c_longdouble, [*c]c_longdouble) void;
pub extern fn acosf(f32) f32;
pub extern fn acosl(c_longdouble) c_longdouble;
pub extern fn asinf(f32) f32;
pub extern fn asinl(c_longdouble) c_longdouble;
pub extern fn atanf(f32) f32;
pub extern fn atanl(c_longdouble) c_longdouble;
pub extern fn atan2f(f32, f32) f32;
pub extern fn atan2l(c_longdouble, c_longdouble) c_longdouble;
pub extern fn cosf(f32) f32;
pub extern fn cosl(c_longdouble) c_longdouble;
pub extern fn sinf(f32) f32;
pub extern fn sinl(c_longdouble) c_longdouble;
pub extern fn tanf(f32) f32;
pub extern fn tanl(c_longdouble) c_longdouble;
pub extern fn acoshf(f32) f32;
pub extern fn acoshl(c_longdouble) c_longdouble;
pub extern fn asinhf(f32) f32;
pub extern fn asinhl(c_longdouble) c_longdouble;
pub extern fn atanhf(f32) f32;
pub extern fn atanhl(c_longdouble) c_longdouble;
pub extern fn coshf(f32) f32;
pub extern fn coshl(c_longdouble) c_longdouble;
pub extern fn sinhf(f32) f32;
pub extern fn sinhl(c_longdouble) c_longdouble;
pub extern fn tanhf(f32) f32;
pub extern fn tanhl(c_longdouble) c_longdouble;
pub extern fn expf(f32) f32;
pub extern fn expl(c_longdouble) c_longdouble;
pub extern fn exp2(f64) f64;
pub extern fn exp2f(f32) f32;
pub extern fn exp2l(c_longdouble) c_longdouble;
pub extern fn expm1f(f32) f32;
pub extern fn expm1l(c_longdouble) c_longdouble;
pub extern fn frexpf(f32, [*c]c_int) f32;
pub extern fn frexpl(c_longdouble, [*c]c_int) c_longdouble;
pub extern fn ilogbf(f32) c_int;
pub extern fn ilogbl(c_longdouble) c_int;
pub extern fn ldexpf(f32, c_int) f32;
pub extern fn ldexpl(c_longdouble, c_int) c_longdouble;
pub extern fn logf(f32) f32;
pub extern fn logl(c_longdouble) c_longdouble;
pub extern fn log10f(f32) f32;
pub extern fn log10l(c_longdouble) c_longdouble;
pub extern fn log1pf(f32) f32;
pub extern fn log1pl(c_longdouble) c_longdouble;
pub extern fn log2(f64) f64;
pub extern fn log2f(f32) f32;
pub extern fn log2l(c_longdouble) c_longdouble;
pub extern fn logbf(f32) f32;
pub extern fn logbl(c_longdouble) c_longdouble;
pub extern fn modff(f32, [*c]f32) f32;
pub extern fn modfl(c_longdouble, [*c]c_longdouble) c_longdouble;
pub extern fn scalbn(f64, c_int) f64;
pub extern fn scalbnf(f32, c_int) f32;
pub extern fn scalbnl(c_longdouble, c_int) c_longdouble;
pub extern fn scalbln(f64, c_long) f64;
pub extern fn scalblnf(f32, c_long) f32;
pub extern fn scalblnl(c_longdouble, c_long) c_longdouble;
pub extern fn cbrtf(f32) f32;
pub extern fn cbrtl(c_longdouble) c_longdouble;
pub extern fn fabsf(f32) f32;
pub extern fn fabsl(c_longdouble) c_longdouble;
pub extern fn hypotf(f32, f32) f32;
pub extern fn hypotl(c_longdouble, c_longdouble) c_longdouble;
pub extern fn powf(f32, f32) f32;
pub extern fn powl(c_longdouble, c_longdouble) c_longdouble;
pub extern fn sqrtf(f32) f32;
pub extern fn sqrtl(c_longdouble) c_longdouble;
pub extern fn erff(f32) f32;
pub extern fn erfl(c_longdouble) c_longdouble;
pub extern fn erfcf(f32) f32;
pub extern fn erfcl(c_longdouble) c_longdouble;
pub extern fn lgammaf(f32) f32;
pub extern fn lgammal(c_longdouble) c_longdouble;
pub extern fn tgamma(f64) f64;
pub extern fn tgammaf(f32) f32;
pub extern fn tgammal(c_longdouble) c_longdouble;
pub extern fn ceilf(f32) f32;
pub extern fn ceill(c_longdouble) c_longdouble;
pub extern fn floorf(f32) f32;
pub extern fn floorl(c_longdouble) c_longdouble;
pub extern fn nearbyint(f64) f64;
pub extern fn nearbyintf(f32) f32;
pub extern fn nearbyintl(c_longdouble) c_longdouble;
pub extern fn rintf(f32) f32;
pub extern fn rintl(c_longdouble) c_longdouble;
pub extern fn lrint(f64) c_long;
pub extern fn lrintf(f32) c_long;
pub extern fn lrintl(c_longdouble) c_long;
pub extern fn llrint(f64) c_longlong;
pub extern fn llrintf(f32) c_longlong;
pub extern fn llrintl(c_longdouble) c_longlong;
pub extern fn round(f64) f64;
pub extern fn roundf(f32) f32;
pub extern fn roundl(c_longdouble) c_longdouble;
pub extern fn lround(f64) c_long;
pub extern fn lroundf(f32) c_long;
pub extern fn lroundl(c_longdouble) c_long;
pub extern fn llround(f64) c_longlong;
pub extern fn llroundf(f32) c_longlong;
pub extern fn llroundl(c_longdouble) c_longlong;
pub extern fn trunc(f64) f64;
pub extern fn truncf(f32) f32;
pub extern fn truncl(c_longdouble) c_longdouble;
pub extern fn fmodf(f32, f32) f32;
pub extern fn fmodl(c_longdouble, c_longdouble) c_longdouble;
pub extern fn remainderf(f32, f32) f32;
pub extern fn remainderl(c_longdouble, c_longdouble) c_longdouble;
pub extern fn remquo(f64, f64, [*c]c_int) f64;
pub extern fn remquof(f32, f32, [*c]c_int) f32;
pub extern fn remquol(c_longdouble, c_longdouble, [*c]c_int) c_longdouble;
pub extern fn copysign(f64, f64) f64;
pub extern fn copysignf(f32, f32) f32;
pub extern fn copysignl(c_longdouble, c_longdouble) c_longdouble;
pub extern fn nan([*c]const u8) f64;
pub extern fn nanf([*c]const u8) f32;
pub extern fn nanl([*c]const u8) c_longdouble;
pub extern fn nextafterf(f32, f32) f32;
pub extern fn nextafterl(c_longdouble, c_longdouble) c_longdouble;
pub extern fn nexttoward(f64, c_longdouble) f64;
pub extern fn nexttowardf(f32, c_longdouble) f32;
pub extern fn nexttowardl(c_longdouble, c_longdouble) c_longdouble;
pub extern fn fdim(f64, f64) f64;
pub extern fn fdimf(f32, f32) f32;
pub extern fn fdiml(c_longdouble, c_longdouble) c_longdouble;
pub extern fn fmax(f64, f64) f64;
pub extern fn fmaxf(f32, f32) f32;
pub extern fn fmaxl(c_longdouble, c_longdouble) c_longdouble;
pub extern fn fmin(f64, f64) f64;
pub extern fn fminf(f32, f32) f32;
pub extern fn fminl(c_longdouble, c_longdouble) c_longdouble;
pub extern fn fma(f64, f64, f64) f64;
pub extern fn fmaf(f32, f32, f32) f32;
pub extern fn fmal(c_longdouble, c_longdouble, c_longdouble) c_longdouble;
pub extern fn gamma(f64) f64;
pub extern fn gamma_r(f64, [*c]c_int) f64;
pub extern fn gammaf(f32) f32;
pub extern fn gammaf_r(f32, [*c]c_int) f32;
pub extern fn drem(f64, f64) f64;
pub extern fn dremf(f32, f32) f32;
pub extern fn significand(f64) f64;
pub extern fn significandf(f32) f32;
pub extern fn finite(f64) c_int;
pub extern fn finitef(f32) c_int;
pub extern fn isnanf(f32) c_int;
pub extern fn isinff(f32) c_int;
pub extern fn scalbf(f32, f32) f32;
pub const struct_YGValue = extern struct {
    value: f32 align(2) = 0,
    unit: YGUnit align(2) = @import("std").mem.zeroes(YGUnit),
};
pub const YGValue = struct_YGValue;
pub extern const YGValueAuto: YGValue;
pub extern const YGValueUndefined: YGValue;
pub extern const YGValueZero: YGValue;
pub extern fn YGFloatIsUndefined(value: f32) bool;
pub extern fn YGNodeCopyStyle(dstNode: YGNodeRef, srcNode: YGNodeConstRef) void;
pub extern fn YGNodeStyleSetDirection(node: YGNodeRef, direction: YGDirection) void;
pub extern fn YGNodeStyleGetDirection(node: YGNodeConstRef) YGDirection;
pub extern fn YGNodeStyleSetFlexDirection(node: YGNodeRef, flexDirection: YGFlexDirection) void;
pub extern fn YGNodeStyleGetFlexDirection(node: YGNodeConstRef) YGFlexDirection;
pub extern fn YGNodeStyleSetJustifyContent(node: YGNodeRef, justifyContent: YGJustify) void;
pub extern fn YGNodeStyleGetJustifyContent(node: YGNodeConstRef) YGJustify;
pub extern fn YGNodeStyleSetJustifyItems(node: YGNodeRef, justifyItems: YGJustify) void;
pub extern fn YGNodeStyleGetJustifyItems(node: YGNodeConstRef) YGJustify;
pub extern fn YGNodeStyleSetJustifySelf(node: YGNodeRef, justifySelf: YGJustify) void;
pub extern fn YGNodeStyleGetJustifySelf(node: YGNodeConstRef) YGJustify;
pub extern fn YGNodeStyleSetAlignContent(node: YGNodeRef, alignContent: YGAlign) void;
pub extern fn YGNodeStyleGetAlignContent(node: YGNodeConstRef) YGAlign;
pub extern fn YGNodeStyleSetAlignItems(node: YGNodeRef, alignItems: YGAlign) void;
pub extern fn YGNodeStyleGetAlignItems(node: YGNodeConstRef) YGAlign;
pub extern fn YGNodeStyleSetAlignSelf(node: YGNodeRef, alignSelf: YGAlign) void;
pub extern fn YGNodeStyleGetAlignSelf(node: YGNodeConstRef) YGAlign;
pub extern fn YGNodeStyleSetPositionType(node: YGNodeRef, positionType: YGPositionType) void;
pub extern fn YGNodeStyleGetPositionType(node: YGNodeConstRef) YGPositionType;
pub extern fn YGNodeStyleSetFlexWrap(node: YGNodeRef, flexWrap: YGWrap) void;
pub extern fn YGNodeStyleGetFlexWrap(node: YGNodeConstRef) YGWrap;
pub extern fn YGNodeStyleSetOverflow(node: YGNodeRef, overflow: YGOverflow) void;
pub extern fn YGNodeStyleGetOverflow(node: YGNodeConstRef) YGOverflow;
pub extern fn YGNodeStyleSetDisplay(node: YGNodeRef, display: YGDisplay) void;
pub extern fn YGNodeStyleGetDisplay(node: YGNodeConstRef) YGDisplay;
pub extern fn YGNodeStyleSetFlex(node: YGNodeRef, flex: f32) void;
pub extern fn YGNodeStyleGetFlex(node: YGNodeConstRef) f32;
pub extern fn YGNodeStyleSetFlexGrow(node: YGNodeRef, flexGrow: f32) void;
pub extern fn YGNodeStyleGetFlexGrow(node: YGNodeConstRef) f32;
pub extern fn YGNodeStyleSetFlexShrink(node: YGNodeRef, flexShrink: f32) void;
pub extern fn YGNodeStyleGetFlexShrink(node: YGNodeConstRef) f32;
pub extern fn YGNodeStyleSetFlexBasis(node: YGNodeRef, flexBasis: f32) void;
pub extern fn YGNodeStyleSetFlexBasisPercent(node: YGNodeRef, flexBasis: f32) void;
pub extern fn YGNodeStyleSetFlexBasisAuto(node: YGNodeRef) void;
pub extern fn YGNodeStyleSetFlexBasisMaxContent(node: YGNodeRef) void;
pub extern fn YGNodeStyleSetFlexBasisFitContent(node: YGNodeRef) void;
pub extern fn YGNodeStyleSetFlexBasisStretch(node: YGNodeRef) void;
pub extern fn YGNodeStyleGetFlexBasis(node: YGNodeConstRef) YGValue;
pub extern fn YGNodeStyleSetPosition(node: YGNodeRef, edge: YGEdge, position: f32) void;
pub extern fn YGNodeStyleSetPositionPercent(node: YGNodeRef, edge: YGEdge, position: f32) void;
pub extern fn YGNodeStyleGetPosition(node: YGNodeConstRef, edge: YGEdge) YGValue;
pub extern fn YGNodeStyleSetPositionAuto(node: YGNodeRef, edge: YGEdge) void;
pub extern fn YGNodeStyleSetMargin(node: YGNodeRef, edge: YGEdge, margin: f32) void;
pub extern fn YGNodeStyleSetMarginPercent(node: YGNodeRef, edge: YGEdge, margin: f32) void;
pub extern fn YGNodeStyleSetMarginAuto(node: YGNodeRef, edge: YGEdge) void;
pub extern fn YGNodeStyleGetMargin(node: YGNodeConstRef, edge: YGEdge) YGValue;
pub extern fn YGNodeStyleSetPadding(node: YGNodeRef, edge: YGEdge, padding: f32) void;
pub extern fn YGNodeStyleSetPaddingPercent(node: YGNodeRef, edge: YGEdge, padding: f32) void;
pub extern fn YGNodeStyleGetPadding(node: YGNodeConstRef, edge: YGEdge) YGValue;
pub extern fn YGNodeStyleSetBorder(node: YGNodeRef, edge: YGEdge, border: f32) void;
pub extern fn YGNodeStyleGetBorder(node: YGNodeConstRef, edge: YGEdge) f32;
pub extern fn YGNodeStyleSetGap(node: YGNodeRef, gutter: YGGutter, gapLength: f32) void;
pub extern fn YGNodeStyleSetGapPercent(node: YGNodeRef, gutter: YGGutter, gapLength: f32) void;
pub extern fn YGNodeStyleGetGap(node: YGNodeConstRef, gutter: YGGutter) YGValue;
pub extern fn YGNodeStyleSetBoxSizing(node: YGNodeRef, boxSizing: YGBoxSizing) void;
pub extern fn YGNodeStyleGetBoxSizing(node: YGNodeConstRef) YGBoxSizing;
pub extern fn YGNodeStyleSetWidth(node: YGNodeRef, width: f32) void;
pub extern fn YGNodeStyleSetWidthPercent(node: YGNodeRef, width: f32) void;
pub extern fn YGNodeStyleSetWidthAuto(node: YGNodeRef) void;
pub extern fn YGNodeStyleSetWidthMaxContent(node: YGNodeRef) void;
pub extern fn YGNodeStyleSetWidthFitContent(node: YGNodeRef) void;
pub extern fn YGNodeStyleSetWidthStretch(node: YGNodeRef) void;
pub extern fn YGNodeStyleGetWidth(node: YGNodeConstRef) YGValue;
pub extern fn YGNodeStyleSetHeight(node: YGNodeRef, height: f32) void;
pub extern fn YGNodeStyleSetHeightPercent(node: YGNodeRef, height: f32) void;
pub extern fn YGNodeStyleSetHeightAuto(node: YGNodeRef) void;
pub extern fn YGNodeStyleSetHeightMaxContent(node: YGNodeRef) void;
pub extern fn YGNodeStyleSetHeightFitContent(node: YGNodeRef) void;
pub extern fn YGNodeStyleSetHeightStretch(node: YGNodeRef) void;
pub extern fn YGNodeStyleGetHeight(node: YGNodeConstRef) YGValue;
pub extern fn YGNodeStyleSetMinWidth(node: YGNodeRef, minWidth: f32) void;
pub extern fn YGNodeStyleSetMinWidthPercent(node: YGNodeRef, minWidth: f32) void;
pub extern fn YGNodeStyleSetMinWidthMaxContent(node: YGNodeRef) void;
pub extern fn YGNodeStyleSetMinWidthFitContent(node: YGNodeRef) void;
pub extern fn YGNodeStyleSetMinWidthStretch(node: YGNodeRef) void;
pub extern fn YGNodeStyleGetMinWidth(node: YGNodeConstRef) YGValue;
pub extern fn YGNodeStyleSetMinHeight(node: YGNodeRef, minHeight: f32) void;
pub extern fn YGNodeStyleSetMinHeightPercent(node: YGNodeRef, minHeight: f32) void;
pub extern fn YGNodeStyleSetMinHeightMaxContent(node: YGNodeRef) void;
pub extern fn YGNodeStyleSetMinHeightFitContent(node: YGNodeRef) void;
pub extern fn YGNodeStyleSetMinHeightStretch(node: YGNodeRef) void;
pub extern fn YGNodeStyleGetMinHeight(node: YGNodeConstRef) YGValue;
pub extern fn YGNodeStyleSetMaxWidth(node: YGNodeRef, maxWidth: f32) void;
pub extern fn YGNodeStyleSetMaxWidthPercent(node: YGNodeRef, maxWidth: f32) void;
pub extern fn YGNodeStyleSetMaxWidthMaxContent(node: YGNodeRef) void;
pub extern fn YGNodeStyleSetMaxWidthFitContent(node: YGNodeRef) void;
pub extern fn YGNodeStyleSetMaxWidthStretch(node: YGNodeRef) void;
pub extern fn YGNodeStyleGetMaxWidth(node: YGNodeConstRef) YGValue;
pub extern fn YGNodeStyleSetMaxHeight(node: YGNodeRef, maxHeight: f32) void;
pub extern fn YGNodeStyleSetMaxHeightPercent(node: YGNodeRef, maxHeight: f32) void;
pub extern fn YGNodeStyleSetMaxHeightMaxContent(node: YGNodeRef) void;
pub extern fn YGNodeStyleSetMaxHeightFitContent(node: YGNodeRef) void;
pub extern fn YGNodeStyleSetMaxHeightStretch(node: YGNodeRef) void;
pub extern fn YGNodeStyleGetMaxHeight(node: YGNodeConstRef) YGValue;
pub extern fn YGNodeStyleSetAspectRatio(node: YGNodeRef, aspectRatio: f32) void;
pub extern fn YGNodeStyleGetAspectRatio(node: YGNodeConstRef) f32;
pub extern fn YGNodeStyleSetGridColumnStart(node: YGNodeRef, gridColumnStart: c_int) void;
pub extern fn YGNodeStyleSetGridColumnStartAuto(node: YGNodeRef) void;
pub extern fn YGNodeStyleSetGridColumnStartSpan(node: YGNodeRef, span: c_int) void;
pub extern fn YGNodeStyleGetGridColumnStart(node: YGNodeConstRef) c_int;
pub extern fn YGNodeStyleSetGridColumnEnd(node: YGNodeRef, gridColumnEnd: c_int) void;
pub extern fn YGNodeStyleSetGridColumnEndAuto(node: YGNodeRef) void;
pub extern fn YGNodeStyleSetGridColumnEndSpan(node: YGNodeRef, span: c_int) void;
pub extern fn YGNodeStyleGetGridColumnEnd(node: YGNodeConstRef) c_int;
pub extern fn YGNodeStyleSetGridRowStart(node: YGNodeRef, gridRowStart: c_int) void;
pub extern fn YGNodeStyleSetGridRowStartAuto(node: YGNodeRef) void;
pub extern fn YGNodeStyleSetGridRowStartSpan(node: YGNodeRef, span: c_int) void;
pub extern fn YGNodeStyleGetGridRowStart(node: YGNodeConstRef) c_int;
pub extern fn YGNodeStyleSetGridRowEnd(node: YGNodeRef, gridRowEnd: c_int) void;
pub extern fn YGNodeStyleSetGridRowEndAuto(node: YGNodeRef) void;
pub extern fn YGNodeStyleSetGridRowEndSpan(node: YGNodeRef, span: c_int) void;
pub extern fn YGNodeStyleGetGridRowEnd(node: YGNodeConstRef) c_int;
pub extern fn YGNodeStyleSetGridTemplateColumnsCount(node: YGNodeRef, count: usize) void;
pub extern fn YGNodeStyleSetGridTemplateColumn(node: YGNodeRef, index: usize, @"type": YGGridTrackType, value: f32) void;
pub extern fn YGNodeStyleSetGridTemplateColumnMinMax(node: YGNodeRef, index: usize, minType: YGGridTrackType, minValue: f32, maxType: YGGridTrackType, maxValue: f32) void;
pub extern fn YGNodeStyleSetGridTemplateRowsCount(node: YGNodeRef, count: usize) void;
pub extern fn YGNodeStyleSetGridTemplateRow(node: YGNodeRef, index: usize, @"type": YGGridTrackType, value: f32) void;
pub extern fn YGNodeStyleSetGridTemplateRowMinMax(node: YGNodeRef, index: usize, minType: YGGridTrackType, minValue: f32, maxType: YGGridTrackType, maxValue: f32) void;
pub extern fn YGNodeStyleSetGridAutoColumnsCount(node: YGNodeRef, count: usize) void;
pub extern fn YGNodeStyleSetGridAutoColumn(node: YGNodeRef, index: usize, @"type": YGGridTrackType, value: f32) void;
pub extern fn YGNodeStyleSetGridAutoColumnMinMax(node: YGNodeRef, index: usize, minType: YGGridTrackType, minValue: f32, maxType: YGGridTrackType, maxValue: f32) void;
pub extern fn YGNodeStyleSetGridAutoRowsCount(node: YGNodeRef, count: usize) void;
pub extern fn YGNodeStyleSetGridAutoRow(node: YGNodeRef, index: usize, @"type": YGGridTrackType, value: f32) void;
pub extern fn YGNodeStyleSetGridAutoRowMinMax(node: YGNodeRef, index: usize, minType: YGGridTrackType, minValue: f32, maxType: YGGridTrackType, maxValue: f32) void;
pub extern fn YGRoundValueToPixelGrid(value: f64, pointScaleFactor: f64, forceCeil: bool, forceFloor: bool) f32;
pub const OT_YOGA_OK: c_int = 0;
pub const OT_YOGA_INVALID_ARGUMENT: c_int = 1;
pub const OT_YOGA_OUT_OF_MEMORY: c_int = 2;
pub const OT_YOGA_EXCEPTION: c_int = 3;
pub const OT_YOGA_POISONED: c_int = 4;
pub const OT_YOGA_BUSY: c_int = 5;
pub const OT_YOGA_DEPTH_LIMIT: c_int = 6;
const enum_unnamed_6 = c_uint;
pub const OTYogaLayout = extern struct {
    left: f32 align(2) = 0,
    top: f32 align(2) = 0,
    right: f32 align(2) = 0,
    bottom: f32 align(2) = 0,
    width: f32 align(2) = 0,
    height: f32 align(2) = 0,
};
pub extern fn otYogaConfigCreate(out: [*c]YGConfigRef) u32;
pub extern fn otYogaConfigSetRoundsPositionsFromAbsoluteEdges(config: YGConfigRef, enabled: u32) void;
pub extern fn otYogaFormatLog(out: [*c]u8, capacity: u32, format: [*c]const u8, args: va_list) c_int;
pub extern fn otYogaNodeCreate(config: YGConfigConstRef, out: [*c]YGNodeRef) u32;
pub extern fn otYogaNodeFree(node: YGNodeRef) u32;
pub extern fn otYogaNodeReset(node: YGNodeRef) u32;
pub extern fn otYogaNodeStorageBytes(node: YGNodeConstRef) u64;
pub extern fn otYogaNodeCopyStyle(node: YGNodeRef, source: YGNodeConstRef) u32;
pub extern fn otYogaNodeInsertChild(node: YGNodeRef, child: YGNodeRef, index: u32) u32;
pub extern fn otYogaNodeMoveChild(parent: YGNodeRef, child: YGNodeRef, final_index: u32) u32;
pub extern fn otYogaNodeRemoveChild(node: YGNodeRef, child: YGNodeRef) u32;
pub extern fn otYogaNodeRemoveChildAt(node: YGNodeRef, child: YGNodeRef, index: u32) void;
pub extern fn otYogaNodeRemoveAllChildren(node: YGNodeRef) u32;
pub extern fn otYogaNodeCalculateLayout(node: YGNodeRef, width: f32, height: f32, direction: u32) u32;
pub extern fn otYogaNodeMarkDirty(node: YGNodeRef) u32;
pub extern fn otYogaNodeSetMeasureFunc(node: YGNodeRef, callback: YGMeasureFunc, height_cap_only_clamps: u32) u32;
pub extern fn otYogaNodeInvalidateMeasure(node: YGNodeRef) void;
pub extern fn otYogaNodeForgetMeasurements(node: YGNodeRef) void;
pub extern fn otYogaNodeGetComputedLayout(node: YGNodeConstRef, out: [*c]OTYogaLayout, content: [*c]f32) u32;
pub extern fn otYogaNodeLayoutGetEdge(node: YGNodeConstRef, kind: u32, edge: u32, out: [*c]f32) u32;
pub extern fn otYogaNodeStyleSetEnum(node: YGNodeRef, kind: u32, value: u32) u32;
pub extern fn otYogaNodeStyleGetEnum(node: YGNodeConstRef, kind: u32, out: [*c]u32) u32;
pub extern fn otYogaNodeStyleSetFloat(node: YGNodeRef, kind: u32, value: f32) u32;
pub extern fn otYogaNodeStyleGetFloat(node: YGNodeConstRef, kind: u32, out: [*c]f32) u32;
pub extern fn otYogaNodeStyleSetBorder(node: YGNodeRef, edge: u32, value: f32) u32;
pub extern fn otYogaNodeStyleGetBorder(node: YGNodeConstRef, edge: u32, out: [*c]f32) u32;
pub extern fn otYogaNodeStyleSetValue(node: YGNodeRef, kind: u32, edge: u32, unit: u32, value: f32) u32;
pub extern fn otYogaNodeStyleSetDimension(node: YGNodeRef, kind: u32, unit: u32, value: f32, disable_flex_shrink: u32) u32;
pub extern fn otYogaNodeStyleSetPositions(node: YGNodeRef, edge_mask: u32, units: [*c]const u32, values: [*c]const f32) u32;
pub extern fn otYogaNodeStyleGetValue(node: YGNodeConstRef, kind: u32, edge: u32, out: [*c]u64) u32;
pub extern fn otYogaNodeSetFlag(node: YGNodeRef, kind: u32, value: u32) u32;
pub extern fn otYogaTestFailAfter(allocations: i64) void;
pub extern fn otYogaTestAllocationCount() u64;
pub extern fn otYogaTestContentsChildCount(node: YGNodeConstRef) u32;
pub extern fn otYogaTestLogMessage(config: YGConfigConstRef, message: [*c]const u8) void;
pub extern fn otYogaTestTakeRoundedNodes() u32;
pub extern fn otYogaTestTakeListVisits() u32;
pub extern fn otYogaTestSetListMemo(mode: u32) void;
pub const OTYogaCacheAxis = extern struct {
    mode: u32 align(2) = 0,
    last_mode: u32 align(2) = 0,
    available: f32 align(2) = 0,
    last_available: f32 align(2) = 0,
    computed: f32 align(2) = 0,
    margin: f32 align(2) = 0,
    pub const otYogaTestCacheMeasurement = __root.otYogaTestCacheMeasurement;
    pub const otYogaTestLargerHeightCap = __root.otYogaTestLargerHeightCap;
};
pub extern fn otYogaTestCacheMeasurement(width: [*c]const OTYogaCacheAxis, height: [*c]const OTYogaCacheAxis, point_scale: f32, axis_references: [*c]u32, rounding_count: [*c]u32) u32;
pub extern fn otYogaTestLargerHeightCap(width: [*c]const OTYogaCacheAxis, height: [*c]const OTYogaCacheAxis) u32;

pub const __VERSION__ = "Aro aro-zig";
pub const __Aro__ = "";
pub const __STDC__ = @as(c_int, 1);
pub const __STDC_HOSTED__ = @as(c_int, 1);
pub const __STDC_UTF_16__ = @as(c_int, 1);
pub const __STDC_UTF_32__ = @as(c_int, 1);
pub const __STDC_EMBED_NOT_FOUND__ = @as(c_int, 0);
pub const __STDC_EMBED_FOUND__ = @as(c_int, 1);
pub const __STDC_EMBED_EMPTY__ = @as(c_int, 2);
pub const __STDC_VERSION__ = @as(c_long, 201710);
pub const __GNUC__ = @as(c_int, 4);
pub const __GNUC_MINOR__ = @as(c_int, 2);
pub const __GNUC_PATCHLEVEL__ = @as(c_int, 1);
pub const __ARO_EMULATE_NO__ = @as(c_int, 0);
pub const __ARO_EMULATE_CLANG__ = @as(c_int, 1);
pub const __ARO_EMULATE_GCC__ = @as(c_int, 2);
pub const __ARO_EMULATE_MSVC__ = @as(c_int, 3);
pub const __ARO_EMULATE__ = __ARO_EMULATE_CLANG__;
pub inline fn __building_module(x: anytype) @TypeOf(@as(c_int, 0)) {
    _ = &x;
    return @as(c_int, 0);
}
pub const TARGET_OS_WIN32 = @as(c_int, 0);
pub const TARGET_OS_WINDOWS = @as(c_int, 0);
pub const TARGET_OS_LINUX = @as(c_int, 0);
pub const TARGET_OS_UNIX = @as(c_int, 0);
pub const TARGET_OS_MAC = @as(c_int, 0);
pub const TARGET_OS_OSX = @as(c_int, 0);
pub const TARGET_OS_IPHONE = @as(c_int, 0);
pub const TARGET_OS_IOS = @as(c_int, 0);
pub const TARGET_OS_TV = @as(c_int, 0);
pub const TARGET_OS_WATCH = @as(c_int, 0);
pub const TARGET_OS_VISION = @as(c_int, 0);
pub const TARGET_OS_DRIVERKIT = @as(c_int, 0);
pub const TARGET_OS_MACCATALYST = @as(c_int, 0);
pub const TARGET_OS_SIMULATOR = @as(c_int, 0);
pub const TARGET_OS_EMBEDDED = @as(c_int, 0);
pub const TARGET_OS_NANO = @as(c_int, 0);
pub const TARGET_IPHONE_SIMULATOR = @as(c_int, 0);
pub const TARGET_OS_UIKITFORMAC = @as(c_int, 0);
pub const TARGET_OS_UEFI = @as(c_int, 0);
pub const __aarch64__ = @as(c_int, 1);
pub const __ARM_64BIT_STATE = @as(c_int, 1);
pub const __ARM_ARCH_ISA_A64 = @as(c_int, 1);
pub const __ARM_FEATURE_CLZ = @as(c_int, 1);
pub const __ARM_FEATURE_FMA = @as(c_int, 1);
pub const __ARM_FEATURE_LDREX = @as(c_int, 0xf);
pub const __ARM_FEATURE_IDIV = @as(c_int, 1);
pub const __ARM_FEATURE_DIV = @as(c_int, 1);
pub const __ARM_STATE_ZA = @as(c_int, 1);
pub const __ARM_STATE_ZT0 = @as(c_int, 1);
pub const __ARM_ALIGN_MAX_STACK_PWR = @as(c_int, 16);
pub const __ARM_FEATURE_NUMERIC_MAXMIN = @as(c_int, 1);
pub const __ARM_FEATURE_DIRECTED_ROUNDING = @as(c_int, 1);
pub inline fn __ARM_ACLE_VERSION(year: anytype, quarter: anytype, patch: anytype) @TypeOf(((@as(c_int, 100) * year) + (@as(c_int, 10) * quarter)) + patch) {
    _ = &year;
    _ = &quarter;
    _ = &patch;
    return ((@as(c_int, 100) * year) + (@as(c_int, 10) * quarter)) + patch;
}
pub const __ARM_ACLE = __helpers.promoteIntLiteral(c_int, 202420, .decimal);
pub const __ARM_ARCH = @as(c_int, 8);
pub const __ARM_ARCH_PROFILE = @as(c_int, 65);
pub const __AARCH64EL__ = @as(c_int, 1);
pub const __AARCH64_CMODEL_SMALL__ = @as(c_int, 1);
pub const __ARM_FP = @as(c_int, 14);
pub const __ARM_NEON = @as(c_int, 1);
pub const __ARM_NEON_FP = @as(c_int, 0xE);
pub const __ARM_FEATURE_UNALIGNED = @as(c_int, 1);
pub const __ARM_SIZEOF_MINIMAL_ENUM = @as(c_int, 4);
pub const __ARM_SIZEOF_WCHAR_T = @as(c_int, 4);
pub const _LP64 = @as(c_int, 1);
pub const __LP64__ = @as(c_int, 1);
pub const __FLOAT128__ = @as(c_int, 1);
pub const __ORDER_LITTLE_ENDIAN__ = @as(c_int, 1234);
pub const __ORDER_BIG_ENDIAN__ = @as(c_int, 4321);
pub const __ORDER_PDP_ENDIAN__ = @as(c_int, 3412);
pub const __BYTE_ORDER__ = __ORDER_LITTLE_ENDIAN__;
pub const __LITTLE_ENDIAN__ = @as(c_int, 1);
pub const __ELF__ = @as(c_int, 1);
pub const __ATOMIC_RELAXED = @as(c_int, 0);
pub const __ATOMIC_CONSUME = @as(c_int, 1);
pub const __ATOMIC_ACQUIRE = @as(c_int, 2);
pub const __ATOMIC_RELEASE = @as(c_int, 3);
pub const __ATOMIC_ACQ_REL = @as(c_int, 4);
pub const __ATOMIC_SEQ_CST = @as(c_int, 5);
pub const __ATOMIC_BOOL_LOCK_FREE = @as(c_int, 1);
pub const __ATOMIC_CHAR_LOCK_FREE = @as(c_int, 1);
pub const __ATOMIC_CHAR16_T_LOCK_FREE = @as(c_int, 1);
pub const __ATOMIC_CHAR32_T_LOCK_FREE = @as(c_int, 1);
pub const __ATOMIC_WCHAR_T_LOCK_FREE = @as(c_int, 1);
pub const __ATOMIC_WINT_T_LOCK_FREE = @as(c_int, 1);
pub const __ATOMIC_SHORT_LOCK_FREE = @as(c_int, 1);
pub const __ATOMIC_INT_LOCK_FREE = @as(c_int, 1);
pub const __ATOMIC_LONG_LOCK_FREE = @as(c_int, 1);
pub const __ATOMIC_LLONG_LOCK_FREE = @as(c_int, 1);
pub const __ATOMIC_POINTER_LOCK_FREE = @as(c_int, 1);
pub const __CHAR_UNSIGNED__ = @as(c_int, 1);
pub const __WCHAR_UNSIGNED__ = @as(c_int, 1);
pub const __CHAR_BIT__ = @as(c_int, 8);
pub const __BOOL_WIDTH__ = @as(c_int, 8);
pub const __SCHAR_MAX__ = @as(c_int, 0x7f);
pub const __SCHAR_WIDTH__ = @as(c_int, 8);
pub const __SHRT_MAX__ = @as(c_int, 0x7fff);
pub const __SHRT_WIDTH__ = @as(c_int, 16);
pub const __INT_MAX__ = __helpers.promoteIntLiteral(c_int, 0x7fffffff, .hex);
pub const __INT_WIDTH__ = @as(c_int, 32);
pub const __LONG_MAX__ = __helpers.promoteIntLiteral(c_long, 0x7fffffffffffffff, .hex);
pub const __LONG_WIDTH__ = @as(c_int, 64);
pub const __LONG_LONG_MAX__ = @as(c_longlong, 0x7fffffffffffffff);
pub const __LONG_LONG_WIDTH__ = @as(c_int, 64);
pub const __WCHAR_MAX__ = __helpers.promoteIntLiteral(c_uint, 0xffffffff, .hex);
pub const __WCHAR_WIDTH__ = @as(c_int, 32);
pub const __WINT_MAX__ = __helpers.promoteIntLiteral(c_int, 0x7fffffff, .hex);
pub const __WINT_WIDTH__ = @as(c_int, 32);
pub const __INTMAX_MAX__ = __helpers.promoteIntLiteral(c_long, 0x7fffffffffffffff, .hex);
pub const __INTMAX_WIDTH__ = @as(c_int, 64);
pub const __SIZE_MAX__ = __helpers.promoteIntLiteral(c_ulong, 0xffffffffffffffff, .hex);
pub const __SIZE_WIDTH__ = @as(c_int, 64);
pub const __UINTMAX_MAX__ = __helpers.promoteIntLiteral(c_ulong, 0xffffffffffffffff, .hex);
pub const __UINTMAX_WIDTH__ = @as(c_int, 64);
pub const __PTRDIFF_MAX__ = __helpers.promoteIntLiteral(c_long, 0x7fffffffffffffff, .hex);
pub const __PTRDIFF_WIDTH__ = @as(c_int, 64);
pub const __INTPTR_MAX__ = __helpers.promoteIntLiteral(c_long, 0x7fffffffffffffff, .hex);
pub const __INTPTR_WIDTH__ = @as(c_int, 64);
pub const __UINTPTR_MAX__ = __helpers.promoteIntLiteral(c_ulong, 0xffffffffffffffff, .hex);
pub const __UINTPTR_WIDTH__ = @as(c_int, 64);
pub const __SIG_ATOMIC_MAX__ = __helpers.promoteIntLiteral(c_int, 0x7fffffff, .hex);
pub const __SIG_ATOMIC_WIDTH__ = @as(c_int, 32);
pub const __BITINT_MAXWIDTH__ = __helpers.promoteIntLiteral(c_int, 65535, .decimal);
pub const __SIZEOF_FLOAT__ = @as(c_int, 4);
pub const __SIZEOF_DOUBLE__ = @as(c_int, 8);
pub const __SIZEOF_LONG_DOUBLE__ = @as(c_int, 16);
pub const __SIZEOF_SHORT__ = @as(c_int, 2);
pub const __SIZEOF_INT__ = @as(c_int, 4);
pub const __SIZEOF_LONG__ = @as(c_int, 8);
pub const __SIZEOF_LONG_LONG__ = @as(c_int, 8);
pub const __SIZEOF_POINTER__ = @as(c_int, 8);
pub const __SIZEOF_PTRDIFF_T__ = @as(c_int, 8);
pub const __SIZEOF_SIZE_T__ = @as(c_int, 8);
pub const __SIZEOF_WCHAR_T__ = @as(c_int, 4);
pub const __SIZEOF_WINT_T__ = @as(c_int, 4);
pub const __SIZEOF_INT128__ = @as(c_int, 16);
pub const __INTPTR_TYPE__ = c_long;
pub const __UINTPTR_TYPE__ = c_ulong;
pub const __INTMAX_TYPE__ = c_long;
pub const __INTMAX_C_SUFFIX__ = @compileError("unable to translate macro: undefined identifier `L`");
// <builtin>:139:9
pub const __INTMAX_C = __helpers.L_SUFFIX;
pub const __UINTMAX_TYPE__ = c_ulong;
pub const __UINTMAX_C_SUFFIX__ = @compileError("unable to translate macro: undefined identifier `UL`");
// <builtin>:142:9
pub const __UINTMAX_C = __helpers.UL_SUFFIX;
pub const __PTRDIFF_TYPE__ = c_long;
pub const __SIZE_TYPE__ = c_ulong;
pub const __WCHAR_TYPE__ = c_uint;
pub const __WINT_TYPE__ = c_int;
pub const __CHAR16_TYPE__ = c_ushort;
pub const __CHAR32_TYPE__ = c_uint;
pub const __INT8_TYPE__ = i8;
pub const __INT8_FMTd__ = "hhd";
pub const __INT8_FMTi__ = "hhi";
pub const __INT8_C_SUFFIX__ = "";
pub inline fn __INT8_C(c: anytype) @TypeOf(c) {
    _ = &c;
    return c;
}
pub const __INT16_TYPE__ = c_short;
pub const __INT16_FMTd__ = "hd";
pub const __INT16_FMTi__ = "hi";
pub const __INT16_C_SUFFIX__ = "";
pub inline fn __INT16_C(c: anytype) @TypeOf(c) {
    _ = &c;
    return c;
}
pub const __INT32_TYPE__ = c_int;
pub const __INT32_FMTd__ = "d";
pub const __INT32_FMTi__ = "i";
pub const __INT32_C_SUFFIX__ = "";
pub inline fn __INT32_C(c: anytype) @TypeOf(c) {
    _ = &c;
    return c;
}
pub const __INT64_TYPE__ = c_long;
pub const __INT64_FMTd__ = "ld";
pub const __INT64_FMTi__ = "li";
pub const __INT64_C_SUFFIX__ = @compileError("unable to translate macro: undefined identifier `L`");
// <builtin>:168:9
pub const __INT64_C = __helpers.L_SUFFIX;
pub const __UINT8_TYPE__ = u8;
pub const __UINT8_FMTo__ = "hho";
pub const __UINT8_FMTu__ = "hhu";
pub const __UINT8_FMTx__ = "hhx";
pub const __UINT8_FMTX__ = "hhX";
pub const __UINT8_C_SUFFIX__ = "";
pub inline fn __UINT8_C(c: anytype) @TypeOf(c) {
    _ = &c;
    return c;
}
pub const __UINT8_MAX__ = @as(c_int, 0xff);
pub const __INT8_MAX__ = @as(c_int, 0x7f);
pub const __UINT16_TYPE__ = c_ushort;
pub const __UINT16_FMTo__ = "ho";
pub const __UINT16_FMTu__ = "hu";
pub const __UINT16_FMTx__ = "hx";
pub const __UINT16_FMTX__ = "hX";
pub const __UINT16_C_SUFFIX__ = "";
pub inline fn __UINT16_C(c: anytype) @TypeOf(c) {
    _ = &c;
    return c;
}
pub const __UINT16_MAX__ = __helpers.promoteIntLiteral(c_int, 0xffff, .hex);
pub const __INT16_MAX__ = @as(c_int, 0x7fff);
pub const __UINT32_TYPE__ = c_uint;
pub const __UINT32_FMTo__ = "o";
pub const __UINT32_FMTu__ = "u";
pub const __UINT32_FMTx__ = "x";
pub const __UINT32_FMTX__ = "X";
pub const __UINT32_C_SUFFIX__ = @compileError("unable to translate macro: undefined identifier `U`");
// <builtin>:193:9
pub const __UINT32_C = __helpers.U_SUFFIX;
pub const __UINT32_MAX__ = __helpers.promoteIntLiteral(c_uint, 0xffffffff, .hex);
pub const __INT32_MAX__ = __helpers.promoteIntLiteral(c_int, 0x7fffffff, .hex);
pub const __UINT64_TYPE__ = c_ulong;
pub const __UINT64_FMTo__ = "lo";
pub const __UINT64_FMTu__ = "lu";
pub const __UINT64_FMTx__ = "lx";
pub const __UINT64_FMTX__ = "lX";
pub const __UINT64_C_SUFFIX__ = @compileError("unable to translate macro: undefined identifier `UL`");
// <builtin>:202:9
pub const __UINT64_C = __helpers.UL_SUFFIX;
pub const __UINT64_MAX__ = __helpers.promoteIntLiteral(c_ulong, 0xffffffffffffffff, .hex);
pub const __INT64_MAX__ = __helpers.promoteIntLiteral(c_long, 0x7fffffffffffffff, .hex);
pub const __INT_LEAST8_TYPE__ = i8;
pub const __INT_LEAST8_MAX__ = @as(c_int, 0x7f);
pub const __INT_LEAST8_WIDTH__ = @as(c_int, 8);
pub const INT_LEAST8_FMTd__ = "hhd";
pub const INT_LEAST8_FMTi__ = "hhi";
pub const __UINT_LEAST8_TYPE__ = u8;
pub const __UINT_LEAST8_MAX__ = @as(c_int, 0xff);
pub const UINT_LEAST8_FMTo__ = "hho";
pub const UINT_LEAST8_FMTu__ = "hhu";
pub const UINT_LEAST8_FMTx__ = "hhx";
pub const UINT_LEAST8_FMTX__ = "hhX";
pub const __INT_FAST8_TYPE__ = i8;
pub const __INT_FAST8_MAX__ = @as(c_int, 0x7f);
pub const __INT_FAST8_WIDTH__ = @as(c_int, 8);
pub const INT_FAST8_FMTd__ = "hhd";
pub const INT_FAST8_FMTi__ = "hhi";
pub const __UINT_FAST8_TYPE__ = u8;
pub const __UINT_FAST8_MAX__ = @as(c_int, 0xff);
pub const UINT_FAST8_FMTo__ = "hho";
pub const UINT_FAST8_FMTu__ = "hhu";
pub const UINT_FAST8_FMTx__ = "hhx";
pub const UINT_FAST8_FMTX__ = "hhX";
pub const __INT_LEAST16_TYPE__ = c_short;
pub const __INT_LEAST16_MAX__ = @as(c_int, 0x7fff);
pub const __INT_LEAST16_WIDTH__ = @as(c_int, 16);
pub const INT_LEAST16_FMTd__ = "hd";
pub const INT_LEAST16_FMTi__ = "hi";
pub const __UINT_LEAST16_TYPE__ = c_ushort;
pub const __UINT_LEAST16_MAX__ = __helpers.promoteIntLiteral(c_int, 0xffff, .hex);
pub const UINT_LEAST16_FMTo__ = "ho";
pub const UINT_LEAST16_FMTu__ = "hu";
pub const UINT_LEAST16_FMTx__ = "hx";
pub const UINT_LEAST16_FMTX__ = "hX";
pub const __INT_FAST16_TYPE__ = c_short;
pub const __INT_FAST16_MAX__ = @as(c_int, 0x7fff);
pub const __INT_FAST16_WIDTH__ = @as(c_int, 16);
pub const INT_FAST16_FMTd__ = "hd";
pub const INT_FAST16_FMTi__ = "hi";
pub const __UINT_FAST16_TYPE__ = c_ushort;
pub const __UINT_FAST16_MAX__ = __helpers.promoteIntLiteral(c_int, 0xffff, .hex);
pub const UINT_FAST16_FMTo__ = "ho";
pub const UINT_FAST16_FMTu__ = "hu";
pub const UINT_FAST16_FMTx__ = "hx";
pub const UINT_FAST16_FMTX__ = "hX";
pub const __INT_LEAST32_TYPE__ = c_int;
pub const __INT_LEAST32_MAX__ = __helpers.promoteIntLiteral(c_int, 0x7fffffff, .hex);
pub const __INT_LEAST32_WIDTH__ = @as(c_int, 32);
pub const INT_LEAST32_FMTd__ = "d";
pub const INT_LEAST32_FMTi__ = "i";
pub const __UINT_LEAST32_TYPE__ = c_uint;
pub const __UINT_LEAST32_MAX__ = __helpers.promoteIntLiteral(c_uint, 0xffffffff, .hex);
pub const UINT_LEAST32_FMTo__ = "o";
pub const UINT_LEAST32_FMTu__ = "u";
pub const UINT_LEAST32_FMTx__ = "x";
pub const UINT_LEAST32_FMTX__ = "X";
pub const __INT_FAST32_TYPE__ = c_int;
pub const __INT_FAST32_MAX__ = __helpers.promoteIntLiteral(c_int, 0x7fffffff, .hex);
pub const __INT_FAST32_WIDTH__ = @as(c_int, 32);
pub const INT_FAST32_FMTd__ = "d";
pub const INT_FAST32_FMTi__ = "i";
pub const __UINT_FAST32_TYPE__ = c_uint;
pub const __UINT_FAST32_MAX__ = __helpers.promoteIntLiteral(c_uint, 0xffffffff, .hex);
pub const UINT_FAST32_FMTo__ = "o";
pub const UINT_FAST32_FMTu__ = "u";
pub const UINT_FAST32_FMTx__ = "x";
pub const UINT_FAST32_FMTX__ = "X";
pub const __INT_LEAST64_TYPE__ = c_long;
pub const __INT_LEAST64_MAX__ = __helpers.promoteIntLiteral(c_long, 0x7fffffffffffffff, .hex);
pub const __INT_LEAST64_WIDTH__ = @as(c_int, 64);
pub const INT_LEAST64_FMTd__ = "ld";
pub const INT_LEAST64_FMTi__ = "li";
pub const __UINT_LEAST64_TYPE__ = c_ulong;
pub const __UINT_LEAST64_MAX__ = __helpers.promoteIntLiteral(c_ulong, 0xffffffffffffffff, .hex);
pub const UINT_LEAST64_FMTo__ = "lo";
pub const UINT_LEAST64_FMTu__ = "lu";
pub const UINT_LEAST64_FMTx__ = "lx";
pub const UINT_LEAST64_FMTX__ = "lX";
pub const __INT_FAST64_TYPE__ = c_long;
pub const __INT_FAST64_MAX__ = __helpers.promoteIntLiteral(c_long, 0x7fffffffffffffff, .hex);
pub const __INT_FAST64_WIDTH__ = @as(c_int, 64);
pub const INT_FAST64_FMTd__ = "ld";
pub const INT_FAST64_FMTi__ = "li";
pub const __UINT_FAST64_TYPE__ = c_ulong;
pub const __UINT_FAST64_MAX__ = __helpers.promoteIntLiteral(c_ulong, 0xffffffffffffffff, .hex);
pub const UINT_FAST64_FMTo__ = "lo";
pub const UINT_FAST64_FMTu__ = "lu";
pub const UINT_FAST64_FMTx__ = "lx";
pub const UINT_FAST64_FMTX__ = "lX";
pub const __FLT16_DENORM_MIN__ = @as(f16, 5.96046447753906250000000000000000000e-8);
pub const __FLT16_HAS_DENORM__ = @as(c_int, 1);
pub const __FLT16_DIG__ = @as(c_int, 3);
pub const __FLT16_DECIMAL_DIG__ = @as(c_int, 5);
pub const __FLT16_EPSILON__ = @as(f16, 9.76562500000000000000000000000000000e-4);
pub const __FLT16_HAS_INFINITY__ = @as(c_int, 1);
pub const __FLT16_HAS_QUIET_NAN__ = @as(c_int, 1);
pub const __FLT16_MANT_DIG__ = @as(c_int, 11);
pub const __FLT16_MAX_10_EXP__ = @as(c_int, 4);
pub const __FLT16_MAX_EXP__ = @as(c_int, 16);
pub const __FLT16_MAX__ = @as(f16, 6.55040000000000000000000000000000000e+4);
pub const __FLT16_MIN_10_EXP__ = -@as(c_int, 4);
pub const __FLT16_MIN_EXP__ = -@as(c_int, 13);
pub const __FLT16_MIN__ = @as(f16, 6.10351562500000000000000000000000000e-5);
pub const __FLT_DENORM_MIN__ = @as(f32, 1.40129846432481707092372958328991613e-45);
pub const __FLT_HAS_DENORM__ = @as(c_int, 1);
pub const __FLT_DIG__ = @as(c_int, 6);
pub const __FLT_DECIMAL_DIG__ = @as(c_int, 9);
pub const __FLT_EPSILON__ = @as(f32, 1.19209289550781250000000000000000000e-7);
pub const __FLT_HAS_INFINITY__ = @as(c_int, 1);
pub const __FLT_HAS_QUIET_NAN__ = @as(c_int, 1);
pub const __FLT_MANT_DIG__ = @as(c_int, 24);
pub const __FLT_MAX_10_EXP__ = @as(c_int, 38);
pub const __FLT_MAX_EXP__ = @as(c_int, 128);
pub const __FLT_MAX__ = @as(f32, 3.40282346638528859811704183484516925e+38);
pub const __FLT_MIN_10_EXP__ = -@as(c_int, 37);
pub const __FLT_MIN_EXP__ = -@as(c_int, 125);
pub const __FLT_MIN__ = @as(f32, 1.17549435082228750796873653722224568e-38);
pub const __DBL_DENORM_MIN__ = @as(f64, 4.9406564584124654e-324);
pub const __DBL_HAS_DENORM__ = @as(c_int, 1);
pub const __DBL_DIG__ = @as(c_int, 15);
pub const __DBL_DECIMAL_DIG__ = @as(c_int, 17);
pub const __DBL_EPSILON__ = @as(f64, 2.2204460492503131e-16);
pub const __DBL_HAS_INFINITY__ = @as(c_int, 1);
pub const __DBL_HAS_QUIET_NAN__ = @as(c_int, 1);
pub const __DBL_MANT_DIG__ = @as(c_int, 53);
pub const __DBL_MAX_10_EXP__ = @as(c_int, 308);
pub const __DBL_MAX_EXP__ = @as(c_int, 1024);
pub const __DBL_MAX__ = @as(f64, 1.7976931348623157e+308);
pub const __DBL_MIN_10_EXP__ = -@as(c_int, 307);
pub const __DBL_MIN_EXP__ = -@as(c_int, 1021);
pub const __DBL_MIN__ = @as(f64, 2.2250738585072014e-308);
pub const __LDBL_DENORM_MIN__ = @as(c_longdouble, 6.47517511943802511092443895822764655e-4966);
pub const __LDBL_HAS_DENORM__ = @as(c_int, 1);
pub const __LDBL_DIG__ = @as(c_int, 33);
pub const __LDBL_DECIMAL_DIG__ = @as(c_int, 36);
pub const __LDBL_EPSILON__ = @as(c_longdouble, 1.92592994438723585305597794258492732e-34);
pub const __LDBL_HAS_INFINITY__ = @as(c_int, 1);
pub const __LDBL_HAS_QUIET_NAN__ = @as(c_int, 1);
pub const __LDBL_MANT_DIG__ = @as(c_int, 113);
pub const __LDBL_MAX_10_EXP__ = @as(c_int, 4932);
pub const __LDBL_MAX_EXP__ = @as(c_int, 16384);
pub const __LDBL_MAX__ = @as(c_longdouble, 1.18973149535723176508575932662800702e+4932);
pub const __LDBL_MIN_10_EXP__ = -@as(c_int, 4931);
pub const __LDBL_MIN_EXP__ = -@as(c_int, 16381);
pub const __LDBL_MIN__ = @as(c_longdouble, 3.36210314311209350626267781732175260e-4932);
pub const __FLT_EVAL_METHOD__ = @as(c_int, 0);
pub const __FLT_RADIX__ = @as(c_int, 2);
pub const __DECIMAL_DIG__ = @as(c_int, 36);
pub const __SSP_STRONG__ = @as(c_int, 3);
pub const __FLT128_MAX_10_EXP__ = @as(c_int, 4932);
pub const __GCC_IEC_559_COMPLEX = @as(c_int, 2);
pub const __USER_LABEL_PREFIX__ = @as(c_int, 1);
pub const __GCC_HAVE_SYNC_COMPARE_AND_SWAP_2 = @as(c_int, 1);
pub const __GCC_HAVE_SYNC_COMPARE_AND_SWAP_4 = @as(c_int, 1);
pub const __GCC_HAVE_SYNC_COMPARE_AND_SWAP_8 = @as(c_int, 1);
pub const __GCC_ATOMIC_CHAR_LOCK_FREE = @as(c_int, 2);
pub const __GCC_IEC_559 = @as(c_int, 2);
pub const __FLT32X_DECIMAL_DIG__ = @as(c_int, 17);
pub const __FLT64_DECIMAL_DIG__ = @as(c_int, 17);
pub const __GCC_ATOMIC_CHAR32_T_LOCK_FREE = @as(c_int, 2);
pub const __SIG_ATOMIC_TYPE__ = c_int;
pub const __PRAGMA_PACK_PUSH_POP__ = @as(c_int, 1);
pub const __LANGUAGE_C = @as(c_int, 1);
pub const __FINITE_MATH_ONLY__ = @as(c_int, 0);
pub const __FLT32X_MAX_EXP__ = @as(c_int, 1024);
pub const __GCC_HAVE_SYNC_COMPARE_AND_SWAP_1 = @as(c_int, 1);
pub const __FLT32_HAS_DENORM__ = @as(c_int, 1);
pub const __FLT32_MAX_10_EXP__ = @as(c_int, 38);
pub const __FLT64X_MAX_10_EXP__ = @as(c_int, 4932);
pub const __FLT64_NORM_MAX__ = @as(f64, 1.79769313486231570814527423731704357e+308);
pub const __LDBL_IS_IEC_60559__ = @as(c_int, 2);
pub const __FLT64X_IS_IEC_60559__ = @as(c_int, 2);
pub const __FLT64X_HAS_QUIET_NAN__ = @as(c_int, 1);
pub const __FLT128_DENORM_MIN__ = @as(f128, 6.47517511943802511092443895822764655e-4966);
pub const __FLT_EVAL_METHOD_TS_18661_3__ = @as(c_int, 0);
pub const __FLT32X_IS_IEC_60559__ = @as(c_int, 2);
pub const __FLT128_MANT_DIG__ = @as(c_int, 113);
pub const __WCHAR_MIN__ = @as(c_uint, 0);
pub const __GCC_ATOMIC_POINTER_LOCK_FREE = @as(c_int, 2);
pub const __FLT32X_MANT_DIG__ = @as(c_int, 53);
pub const __QNXNTO__ = @as(c_int, 1);
pub const __FLT64X_EPSILON__ = @as(c_longdouble, 1.92592994438723585305597794258492732e-34);
pub const __FLT32_DIG__ = @as(c_int, 6);
pub const __FLT32_IS_IEC_60559__ = @as(c_int, 2);
pub const __DBL_IS_IEC_60559__ = @as(c_int, 2);
pub const __FLT64X_DENORM_MIN__ = @as(c_longdouble, 6.47517511943802511092443895822764655e-4966);
pub const __FP_FAST_FMA = @as(c_int, 1);
pub const __FLT32X_HAS_INFINITY__ = @as(c_int, 1);
pub const __FLT64_EPSILON__ = @as(f64, 2.22044604925031308084726333618164062e-16);
pub const __FLT128_IS_IEC_60559__ = @as(c_int, 2);
pub const __FLT64_MANT_DIG__ = @as(c_int, 53);
pub const __FLT64X_MANT_DIG__ = @as(c_int, 113);
pub const __pie__ = @as(c_int, 2);
pub const __FLT64_MAX_10_EXP__ = @as(c_int, 308);
pub const __HAVE_SPECULATION_SAFE_VALUE = @as(c_int, 1);
pub const __FLT64X_HAS_INFINITY__ = @as(c_int, 1);
pub const __FLT32X_HAS_DENORM__ = @as(c_int, 1);
pub const __FLT128_HAS_INFINITY__ = @as(c_int, 1);
pub const __QNX__ = @as(c_int, 800);
pub const __FLT32_MAX__ = @as(f32, 3.40282346638528859811704183484516925e+38);
pub const __GCC_ATOMIC_LONG_LOCK_FREE = @as(c_int, 2);
pub const __FLT32_HAS_QUIET_NAN__ = @as(c_int, 1);
pub const __ARM_ALIGN_MAX_PWR = @as(c_int, 28);
pub const __FLT32_MAX_EXP__ = @as(c_int, 128);
pub const __ARM_FP16_FORMAT_IEEE = @as(c_int, 1);
pub const __FP_FAST_FMAF32x = @as(c_int, 1);
pub const __PIE__ = @as(c_int, 2);
pub const __GCC_HAVE_DWARF2_CFI_ASM = @as(c_int, 1);
pub const __ARM_FP16_ARGS = @as(c_int, 1);
pub const __FP_FAST_FMAF = @as(c_int, 1);
pub const __FLT128_NORM_MAX__ = @as(f128, 1.18973149535723176508575932662800702e+4932);
pub const __FLT64_DENORM_MIN__ = @as(f64, 4.94065645841246544176568792868221372e-324);
pub const __unix__ = @as(c_int, 1);
pub const __FLT64X_NORM_MAX__ = @as(c_longdouble, 1.18973149535723176508575932662800702e+4932);
pub const __FLT_EVAL_METHOD_C99__ = @as(c_int, 0);
pub const __FLT32X_EPSILON__ = @as(f64, 2.22044604925031308084726333618164062e-16);
pub const __FLT64X_DECIMAL_DIG__ = @as(c_int, 36);
pub const __REGISTER_PREFIX__ = @as(c_int, 1);
pub const __GXX_ABI_VERSION = @as(c_int, 1017);
pub const __NO_INLINE__ = @as(c_int, 1);
pub const __DEC_EVAL_METHOD__ = @as(c_int, 2);
pub const __GCC_ATOMIC_INT_LOCK_FREE = @as(c_int, 2);
pub const __FLT128_MAX_EXP__ = @as(c_int, 16384);
pub const __FLT32_MANT_DIG__ = @as(c_int, 24);
pub const __FLOAT_WORD_ORDER__ = __ORDER_LITTLE_ENDIAN__;
pub const __BIGGEST_ALIGNMENT__ = @as(c_int, 16);
pub const __FLT128_HAS_DENORM__ = @as(c_int, 1);
pub const __FLT128_DIG__ = @as(c_int, 33);
pub const __FLT128_MIN__ = @as(f128, 3.36210314311209350626267781732175260e-4932);
pub const _LANGUAGE_C = @as(c_int, 1);
pub const __FLT_IS_IEC_60559__ = @as(c_int, 2);
pub const __FLT64X_DIG__ = @as(c_int, 33);
pub const __GCC_ASM_FLAG_OUTPUTS__ = @as(c_int, 1);
pub const __GCC_ATOMIC_TEST_AND_SET_TRUEVAL = @as(c_int, 1);
pub const __LITTLEENDIAN__ = @as(c_int, 1);
pub const __ARM_PCS_AAPCS64 = @as(c_int, 1);
pub const __GCC_ATOMIC_WCHAR_T_LOCK_FREE = @as(c_int, 2);
pub const __FLT64_IS_IEC_60559__ = @as(c_int, 2);
pub const __FLT16_IS_IEC_60559__ = @as(c_int, 2);
pub const __GCC_CONSTRUCTIVE_SIZE = @as(c_int, 64);
pub const __FLT64_DIG__ = @as(c_int, 15);
pub const __FLT64X_HAS_DENORM__ = @as(c_int, 1);
pub const __unix = @as(c_int, 1);
pub const __FLT32X_HAS_QUIET_NAN__ = @as(c_int, 1);
pub const __PRAGMA_REDEFINE_EXTNAME = @as(c_int, 1);
pub const __FLT16_NORM_MAX__ = @as(f16, 6.55040000000000000000000000000000000e+4);
pub const __FLT32_DENORM_MIN__ = @as(f32, 1.40129846432481707092372958328991613e-45);
pub const __FLT128_MAX__ = @as(f128, 1.18973149535723176508575932662800702e+4932);
pub const __FLT64_HAS_QUIET_NAN__ = @as(c_int, 1);
pub const __FLT32X_DIG__ = @as(c_int, 15);
pub const __FLT64_HAS_INFINITY__ = @as(c_int, 1);
pub const __FLT64X_MAX__ = @as(c_longdouble, 1.18973149535723176508575932662800702e+4932);
pub const __pic__ = @as(c_int, 2);
pub const __ARM_ARCH_8A = @as(c_int, 1);
pub const __FLT32_DECIMAL_DIG__ = @as(c_int, 9);
pub const __FLT_NORM_MAX__ = @as(f32, 3.40282346638528859811704183484516925e+38);
pub const __FLT32_HAS_INFINITY__ = @as(c_int, 1);
pub const __FLT64X_MAX_EXP__ = @as(c_int, 16384);
pub const __GCC_ATOMIC_CHAR16_T_LOCK_FREE = @as(c_int, 2);
pub const __FP_FAST_FMAF32 = @as(c_int, 1);
pub const __FLT32_NORM_MAX__ = @as(f32, 3.40282346638528859811704183484516925e+38);
pub const __GCC_ATOMIC_BOOL_LOCK_FREE = @as(c_int, 2);
pub const __FLT64_MAX__ = @as(f64, 1.79769313486231570814527423731704357e+308);
pub const __FP_FAST_FMAF64 = @as(c_int, 1);
pub const __FLT32X_MAX_10_EXP__ = @as(c_int, 308);
pub const __FLT64_MAX_EXP__ = @as(c_int, 1024);
pub const __FLT128_HAS_QUIET_NAN__ = @as(c_int, 1);
pub const __FLT64X_MIN__ = @as(c_longdouble, 3.36210314311209350626267781732175260e-4932);
pub const __FLT64_HAS_DENORM__ = @as(c_int, 1);
pub const __FLT32_EPSILON__ = @as(f32, 1.19209289550781250000000000000000000e-7);
pub const __FLT32X_MAX__ = @as(f64, 1.79769313486231570814527423731704357e+308);
pub const __GCC_DESTRUCTIVE_SIZE = @as(c_int, 256);
pub const __FLT32X_MIN__ = @as(f64, 2.22507385850720138309023271733240406e-308);
pub const __PIC__ = @as(c_int, 2);
pub const __FLT32X_NORM_MAX__ = @as(f64, 1.79769313486231570814527423731704357e+308);
pub const __GNU_INDIRECT_FUNCTION__ = @as(c_int, 1);
pub const __FLT64_MIN__ = @as(f64, 2.22507385850720138309023271733240406e-308);
pub const __FLT32X_DENORM_MIN__ = @as(f64, 4.94065645841246544176568792868221372e-324);
pub const __FLT32_MIN__ = @as(f32, 1.17549435082228750796873653722224568e-38);
pub const __GCC_HAVE_SYNC_COMPARE_AND_SWAP_16 = @as(c_int, 1);
pub const __FLT128_EPSILON__ = @as(f128, 1.92592994438723585305597794258492732e-34);
pub const __FLT128_DECIMAL_DIG__ = @as(c_int, 36);
pub const __GCC_ATOMIC_LLONG_LOCK_FREE = @as(c_int, 2);
pub const __LDBL_NORM_MAX__ = @as(c_longdouble, 1.18973149535723176508575932662800702e+4932);
pub const __GCC_ATOMIC_SHORT_LOCK_FREE = @as(c_int, 2);
pub const _STDINT_H_INCLUDED = "";
pub const _STDINT_H_DECLARED = "";
pub const __PLATFORM_H_INCLUDED = "";
pub const __NTOHDR_H_INCLUDED = "";
pub inline fn _NTO_HDR_PIECE_(x: anytype) @TypeOf(x) {
    _ = &x;
    return x;
}
pub const _NTO_CPU_HDR_DIR_ = @compileError("unable to translate macro: undefined identifier `aarch64`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/ntohdr.h:33:10
pub const _NTO_HDR_ = @compileError("unable to translate C expr: unexpected token '<'");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/ntohdr.h:49:17
pub const _NTO_CPU_HDR_ = @compileError("unable to translate C expr: unexpected token '<'");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/ntohdr.h:57:11
pub const _NTO_DIR_CPU_HDR_ = @compileError("unable to translate C expr: unexpected token '<'");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/ntohdr.h:65:16
pub const __COMPILER_GNU_H_INCLUDED = "";
pub const _WCMAX = __WCHAR_MAX__;
pub const _WCMIN = __WCHAR_MIN__;
pub const __CDEFS_H_INCLUDED = "";
pub const _SYS_CDEFS_H_INCLUDED = "";
pub const _EXTERN_C = "";
pub const _END_EXTERN_C = "";
pub const _C_LIB_DECL = "";
pub const _END_C_LIB_DECL = "";
pub const __BEGIN_DECLS = "";
pub const __END_DECLS = "";
pub const _CSTD = "";
pub inline fn __P(protos: anytype) @TypeOf(protos) {
    _ = &protos;
    return protos;
}
pub const __CONCAT = @compileError("unable to translate C expr: unexpected token '##'");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/cdefs.h:76:13
pub const __STRING = @compileError("unable to translate C expr: unexpected token ''");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/cdefs.h:77:13
pub const __const = @compileError("unable to translate C expr: unexpected token 'const'");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/cdefs.h:79:13
pub const __signed = c_int;
pub const __volatile = @compileError("unable to translate C expr: unexpected token 'volatile'");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/cdefs.h:81:13
pub const __restrict = @compileError("unable to translate C expr: unexpected token 'restrict'");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/cdefs.h:92:11
pub const __dead = @compileError("unable to translate macro: undefined identifier `__noreturn__`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/cdefs.h:148:10
pub const __pure = @compileError("unable to translate macro: undefined identifier `__pure__`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/cdefs.h:149:10
pub const __HAVE_WEAK_ALIAS = "";
pub const __WEAK_ALIAS = @compileError("unable to translate macro: undefined identifier `__weak__`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/cdefs.h:154:10
pub const __HAVE_LINK_ALIAS = "";
pub const __LINK_ALIAS = @compileError("unable to translate macro: undefined identifier `__alias__`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/cdefs.h:156:10
pub const __HAVE_CODE_ALIAS = "";
pub const __CODE_ALIAS = @compileError("unable to translate C expr: unexpected token '__asm__'");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/cdefs.h:158:10
pub const _Restrict = @compileError("unable to translate C expr: unexpected token '__restrict'");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/cdefs.h:173:9
pub const _Restrict_arr = @compileError("unable to translate C expr: unexpected token '__restrict'");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/cdefs.h:176:10
pub const __INT_BITS__ = __CHAR_BIT__ * __SIZEOF_INT__;
pub const __PTR_BITS__ = __CHAR_BIT__ * __SIZEOF_POINTER__;
pub const __LONG_BITS__ = __CHAR_BIT__ * __SIZEOF_LONG__;
pub const __LONGDOUBLE_BITS__ = __CHAR_BIT__ * __SIZEOF_LONG_DOUBLE__;
pub const __SIZE_BITS__ = __CHAR_BIT__ * __SIZEOF_SIZE_T__;
pub const __INT64_ALIGN = "";
pub const _GCC_PTRDIFF_T = "";
pub const _GCC_SIZE_T = "";
pub const _GCC_WCHAR_T = "";
pub const __EXT = "";
pub const __GNUC_VA_LIST = "";
pub const __NTO_va_start_stdarg = @compileError("unable to translate macro: undefined identifier `__builtin_va_start`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/compiler_gnu.h:190:9
pub const __NTO_va_arg = @compileError("unable to translate macro: undefined identifier `__builtin_va_arg`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/compiler_gnu.h:191:9
pub const __NTO_va_end = @compileError("unable to translate macro: undefined identifier `__builtin_va_end`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/compiler_gnu.h:192:9
pub const __NTO_va_copy = @compileError("unable to translate macro: undefined identifier `__builtin_va_copy`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/compiler_gnu.h:193:9
pub const __ALIAS_ATTRIBUTE = @compileError("unable to translate C expr: unexpected token '__asm'");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/compiler_gnu.h:198:9
pub inline fn __ALIAS(name: anytype, args: anytype, func: anytype) @TypeOf(name ++ args ++ __ALIAS_ATTRIBUTE(func)) {
    _ = &name;
    _ = &args;
    _ = &func;
    return name ++ args ++ __ALIAS_ATTRIBUTE(func);
}
pub const __NTO_FORTIFY_LEVEL = @as(c_int, 0);
pub inline fn __bconst(n: anytype) @TypeOf(__builtin.constant_p(n)) {
    _ = &n;
    return __builtin.constant_p(n);
}
pub const __BOS_TYPE_OUTER = @as(c_int, 0);
pub const __BOS_TYPE_INNER = @as(c_int, 1);
pub const __BOS_TYPE_DEFAULT = __BOS_TYPE_OUTER;
pub const __BOS_UNKNOWN = __helpers.cast(_Sizet, -@as(c_int, 1));
pub inline fn __bos_default(ptr: anytype) @TypeOf(__builtin.object_size(ptr, __BOS_TYPE_DEFAULT)) {
    _ = &ptr;
    return __builtin.object_size(ptr, __BOS_TYPE_DEFAULT);
}
pub inline fn __bos_outer(ptr: anytype) @TypeOf(__builtin.object_size(ptr, __BOS_TYPE_OUTER)) {
    _ = &ptr;
    return __builtin.object_size(ptr, __BOS_TYPE_OUTER);
}
pub inline fn __bos(ptr: anytype) @TypeOf(__bos_default(ptr)) {
    _ = &ptr;
    return __bos_default(ptr);
}
pub inline fn __bos0(ptr: anytype) @TypeOf(__bos_outer(ptr)) {
    _ = &ptr;
    return __bos_outer(ptr);
}
pub inline fn __ERROR_ATTRIBUTE(msg: anytype) void {
    _ = &msg;
    return;
}
pub inline fn __WARNING_ATTRIBUTE(msg: anytype) void {
    _ = &msg;
    return;
}
pub const __ERRORDECL = @compileError("unable to translate C expr: unexpected token 'extern'");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/compiler_gnu.h:264:10
pub const __ARTIFICIAL = @compileError("unable to translate macro: undefined identifier `__artificial__`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/compiler_gnu.h:269:11
pub const __ALWAYS_INLINE = @compileError("unable to translate macro: undefined identifier `always_inline`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/compiler_gnu.h:279:10
pub const __FORTIFY_FUNCTION = __ALWAYS_INLINE ++ __ARTIFICIAL;
pub const __LINKER_WARNING = @compileError("unable to translate C expr: unexpected token '__asm__'");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/compiler_gnu.h:288:10
pub inline fn __likely(x: anytype) @TypeOf(__builtin.expect(!!(x != 0), @as(c_int, 1))) {
    _ = &x;
    return __builtin.expect(!!(x != 0), @as(c_int, 1));
}
pub inline fn __unlikely(x: anytype) @TypeOf(__builtin.expect(!!(x != 0), @as(c_int, 0))) {
    _ = &x;
    return __builtin.expect(!!(x != 0), @as(c_int, 0));
}
pub const __OBJ_BOUNDED_MEMBER_PTR = @compileError("unable to translate macro: undefined identifier `__builtin_offsetof`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/compiler_gnu.h:311:9
pub inline fn __LINT(__expr: anytype) void {
    _ = &__expr;
    return;
}
pub inline fn __FLEXARY(__type: anytype, __name: anytype) @TypeOf(__type ++ __name[@as(usize, @intCast(@as(c_int, 1)))]) {
    _ = &__type;
    _ = &__name;
    return __type ++ __name[@as(usize, @intCast(@as(c_int, 1)))];
}
pub inline fn __PAYLOAD_OF(obj: anytype, hdr_member: anytype) ?*anyopaque {
    _ = &obj;
    _ = &hdr_member;
    return __helpers.cast(?*anyopaque, __OBJ_BOUNDED_MEMBER_PTR(obj, hdr_member) + @as(c_int, 1));
}
pub const _AARCH_PLATFORM_H_INCLUDED = "";
pub const __JMPBUFSIZE = @as(c_int, 32) * @as(c_int, 2);
pub inline fn _BITFIELD64B(__start_bit: anytype, __value: anytype) @TypeOf(__helpers.cast(_Uint64t, __value) << (@as(c_int, 63) - __start_bit)) {
    _ = &__start_bit;
    _ = &__value;
    return __helpers.cast(_Uint64t, __value) << (@as(c_int, 63) - __start_bit);
}
pub inline fn _BITFIELD32B(__start_bit: anytype, __value: anytype) @TypeOf(__value << (@as(c_int, 31) - __start_bit)) {
    _ = &__start_bit;
    _ = &__value;
    return __value << (@as(c_int, 31) - __start_bit);
}
pub inline fn _BITFIELD16B(__start_bit: anytype, __value: anytype) @TypeOf(__value << (@as(c_int, 15) - __start_bit)) {
    _ = &__start_bit;
    _ = &__value;
    return __value << (@as(c_int, 15) - __start_bit);
}
pub inline fn _BITFIELD8B(__start_bit: anytype, __value: anytype) @TypeOf(__value << (@as(c_int, 7) - __start_bit)) {
    _ = &__start_bit;
    _ = &__value;
    return __value << (@as(c_int, 7) - __start_bit);
}
pub inline fn _BITFIELD64L(__start_bit: anytype, __value: anytype) @TypeOf(__helpers.cast(_Uint64t, __value) << __start_bit) {
    _ = &__start_bit;
    _ = &__value;
    return __helpers.cast(_Uint64t, __value) << __start_bit;
}
pub inline fn _BITFIELD32L(__start_bit: anytype, __value: anytype) @TypeOf(__value << __start_bit) {
    _ = &__start_bit;
    _ = &__value;
    return __value << __start_bit;
}
pub inline fn _BITFIELD16L(__start_bit: anytype, __value: anytype) @TypeOf(__value << __start_bit) {
    _ = &__start_bit;
    _ = &__value;
    return __value << __start_bit;
}
pub inline fn _BITFIELD8L(__start_bit: anytype, __value: anytype) @TypeOf(__value << __start_bit) {
    _ = &__start_bit;
    _ = &__value;
    return __value << __start_bit;
}
pub inline fn _ONEBIT64B(__start_bit: anytype) @TypeOf(_BITFIELD64B(__start_bit, @as(c_uint, 1))) {
    _ = &__start_bit;
    return _BITFIELD64B(__start_bit, @as(c_uint, 1));
}
pub inline fn _ONEBIT32B(__start_bit: anytype) @TypeOf(_BITFIELD32B(__start_bit, @as(c_uint, 1))) {
    _ = &__start_bit;
    return _BITFIELD32B(__start_bit, @as(c_uint, 1));
}
pub inline fn _ONEBIT16B(__start_bit: anytype) @TypeOf(_BITFIELD16B(__start_bit, @as(c_uint, 1))) {
    _ = &__start_bit;
    return _BITFIELD16B(__start_bit, @as(c_uint, 1));
}
pub inline fn _ONEBIT8B(__start_bit: anytype) @TypeOf(_BITFIELD8B(__start_bit, @as(c_uint, 1))) {
    _ = &__start_bit;
    return _BITFIELD8B(__start_bit, @as(c_uint, 1));
}
pub inline fn _ONEBIT64L(__start_bit: anytype) @TypeOf(_BITFIELD64L(__start_bit, @as(c_uint, 1))) {
    _ = &__start_bit;
    return _BITFIELD64L(__start_bit, @as(c_uint, 1));
}
pub inline fn _ONEBIT32L(__start_bit: anytype) @TypeOf(_BITFIELD32L(__start_bit, @as(c_uint, 1))) {
    _ = &__start_bit;
    return _BITFIELD32L(__start_bit, @as(c_uint, 1));
}
pub inline fn _ONEBIT16L(__start_bit: anytype) @TypeOf(_BITFIELD16L(__start_bit, @as(c_uint, 1))) {
    _ = &__start_bit;
    return _BITFIELD16L(__start_bit, @as(c_uint, 1));
}
pub inline fn _ONEBIT8L(__start_bit: anytype) @TypeOf(_BITFIELD8L(__start_bit, @as(c_uint, 1))) {
    _ = &__start_bit;
    return _BITFIELD8L(__start_bit, @as(c_uint, 1));
}
pub const __EXT_ANSIC_199012 = "";
pub const __EXT_ANSIC_199409 = "";
pub const __EXT_ANSIC_199901 = "";
pub const __STDC_ISO_10646__ = @as(c_long, 200009);
pub const __STDC_IEC_559__ = @as(c_int, 1);
pub const __STDC_IEC_559_COMPLEX__ = @as(c_int, 1);
pub const __EXT_ANSIC_201112 = "";
pub const __EXT_POSIX1_198808 = "";
pub const __EXT_POSIX1_199009 = "";
pub const __EXT_POSIX1_199309 = "";
pub const __EXT_POSIX1_199506 = "";
pub const __EXT_POSIX1_200112 = "";
pub const __EXT_POSIX1_200809 = "";
pub const __EXT_POSIX2 = "";
pub const __EXT_PCDOS = "";
pub const __EXT_QNX = "";
pub const __EXT_BSD = "";
pub const __EXT_XOPEN_EX = "";
pub const __EXT_UNIX_MISC = "";
pub const __EXT_MATH_199001 = "";
pub inline fn __ALIASATTR(__n: anytype) @TypeOf(__ALIAS_ATTRIBUTE(__n)) {
    _ = &__n;
    return __ALIAS_ATTRIBUTE(__n);
}
pub const __OFF_BITS__ = @as(c_int, 64);
pub const _LARGEFILE64_SOURCE = @as(c_int, 1);
pub inline fn __ALIAS64(__n: anytype) void {
    _ = &__n;
    return;
}
pub inline fn __ALIAS64ELSE(__n: anytype, __m: anytype) @TypeOf(__ALIASATTR(__m)) {
    _ = &__n;
    _ = &__m;
    return __ALIASATTR(__m);
}
pub const __EXT_LF64ALIAS = "";
pub inline fn __ALIASOFF(__n: anytype) @TypeOf(__ALIASATTR(__n)) {
    _ = &__n;
    return __ALIASATTR(__n);
}
pub inline fn __ALIASOFFELSE(__n: anytype, __m: anytype) @TypeOf(__ALIASATTR(__n)) {
    _ = &__n;
    _ = &__m;
    return __ALIASATTR(__n);
}
pub const __EXT_LF64SRC = "";
pub const _INT32 = c_int;
pub const _UINT32 = c_uint;
pub const __SSIZE_T = _Ssizet;
pub const __ERRNO_T = c_int;
pub const _LLONG_MAX = @as(c_longlong, 0x7fffffffffffffff);
pub const _ULLONG_MAX = @as(c_ulonglong, 0xffffffffffffffff);
pub const __PADDR_BITS__ = @as(c_int, 64);
pub const __TARGET_NTO_H_INCLUDED = "";
pub const _NULL = __helpers.cast(?*anyopaque, @as(c_int, 0));
pub const __ID_T = _INT32;
pub const __PRIID = @compileError("unable to translate macro: undefined identifier `PRId32`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:45:9
pub const __CID_T = _UINT32;
pub const __PRICID = @compileError("unable to translate macro: undefined identifier `PRIu32`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:49:9
pub const __PID_T = _INT32;
pub const __PRIPID = @compileError("unable to translate macro: undefined identifier `PRId32`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:53:9
pub const __PID64_T = _Int64t;
pub const __PRIPID64 = @compileError("unable to translate macro: undefined identifier `PRId64`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:57:9
pub const __UID_T = _INT32;
pub const __PRIUID = @compileError("unable to translate macro: undefined identifier `PRId32`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:61:9
pub const __GID_T = _INT32;
pub const __PRIGID = @compileError("unable to translate macro: undefined identifier `PRId32`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:65:9
pub const __PRIOFF = @compileError("unable to translate macro: undefined identifier `PRId64`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:98:9
pub const __INO_T = _Uint64t;
pub const __PRIINO = @compileError("unable to translate macro: undefined identifier `PRIu64`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:100:9
pub const __BLKCNT_T = _Uint64t;
pub const __FSBLKCNT_T = _Uint64t;
pub const __FSFILCNT_T = _Uint64t;
pub const __SOCKLEN_T = _Uint32t;
pub const __SA_FAMILY_T = _Uint8t;
pub const __PRIOFF64 = @compileError("unable to translate macro: undefined identifier `PRId64`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:124:9
pub const __INO64_T = _Uint64t;
pub const __PRIINO64 = @compileError("unable to translate macro: undefined identifier `PRIu64`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:128:9
pub const __BLKCNT64_T = _Uint64t;
pub const __FSBLKCNT64_T = _Uint64t;
pub const __FSFILCNT64_T = _Uint64t;
pub const __BLKSIZE_T = _Uint32t;
pub const __TIME32_MIN = @as(c_int, 0);
pub const __TIME32_MAX = __helpers.promoteIntLiteral(c_uint, 4294967295, .decimal);
pub const __TIME64_MIN = -@as(c_longlong, 9223372036854775807) - @as(c_int, 1);
pub const __TIME64_MAX = @as(c_longlong, 9223372036854775807);
pub const __PRITIME = @compileError("unable to translate macro: undefined identifier `PRId64`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:157:9
pub const __TIME_MIN = __TIME64_MIN;
pub const __TIME_MAX = __TIME64_MAX;
pub const __TIME_T = _Timet;
pub const __CLOCK_T = _Uint32t;
pub const __PRICLOCK = @compileError("unable to translate macro: undefined identifier `PRIu32`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:170:9
pub const __MODE_T = _Uint32t;
pub const __PRIMODE = @compileError("unable to translate macro: undefined identifier `PRIo32`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:174:9
pub const __DEV_T = _Uint32t;
pub const __PRIDEV = @compileError("unable to translate macro: undefined identifier `PRIu32`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:178:9
pub const __NLINK_T = _Uint32t;
pub const __TIMER_T = c_int;
pub const __CLOCKID_T = c_int;
pub const __PRICLOCKID = "d";
pub const __USECONDS_T = _Uint32t;
pub const __SUSECONDS_T = _Int32t;
pub const __KEY_T = _Uint32t;
pub const __PTHREAD_T = _Int32t;
pub const __PRIPTHREAD = @compileError("unable to translate macro: undefined identifier `PRId32`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:201:9
pub const __PRIPADDR = @compileError("unable to translate macro: undefined identifier `PRIx64`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:204:9
pub const __IOVEC_T = @compileError("unable to translate macro: undefined identifier `iovec`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:222:9
pub inline fn _FPOSOFF(fp: anytype) @TypeOf(fp._Off) {
    _ = &fp;
    return fp._Off;
}
pub const __SYNC_T = @compileError("unable to translate macro: undefined identifier `_sync`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:261:9
pub const __SYNC_ATTR_T = @compileError("unable to translate macro: undefined identifier `_sync_attr`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:317:9
pub const __PTHREAD_RWLOCKATTR_T = @compileError("unable to translate macro: undefined identifier `_sync_attr`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:328:9
pub const __TIMESPEC_DEF = @compileError("unable to translate macro: untranslatable usage of arg `__name`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:334:9
pub const __TIMESPEC = @compileError("unable to translate macro: undefined identifier `timespec`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:341:9
pub const __TIMESPEC_INTERNAL = @compileError("unable to translate macro: undefined identifier `__timespec`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:343:9
pub const __SCHED_PARAM_DEF = @compileError("unable to translate macro: untranslatable usage of arg `__name`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:350:9
pub const __sched_ss_low_priority = @compileError("unable to translate macro: undefined identifier `__ss_un`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:364:10
pub const __sched_ss_max_repl = @compileError("unable to translate macro: undefined identifier `__ss_un`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:365:10
pub const __sched_ss_repl_period = @compileError("unable to translate macro: undefined identifier `__ss_un`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:366:10
pub const __sched_ss_init_budget = @compileError("unable to translate macro: undefined identifier `__ss_un`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:367:10
pub const __SCHED_PARAM_INTERNAL = @compileError("unable to translate macro: undefined identifier `__sched_param`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:378:9
pub const __SCHED_PARAM_T = @compileError("unable to translate macro: undefined identifier `sched_param`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:383:9
pub const __PTHREAD_ATTR_SIZED = @compileError("unable to translate macro: untranslatable usage of arg `__sname`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:391:9
pub const __PTHREAD_ATTR_T = @compileError("unable to translate macro: undefined identifier `_thread_attr`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:404:9
pub const __PTHREAD_ATTR_T32 = @compileError("unable to translate macro: undefined identifier `_thread_attr32`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:405:9
pub const __PTHREAD_ATTR_T64 = @compileError("unable to translate macro: undefined identifier `_thread_attr64`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:406:9
pub const __FILE_T_DEF = @compileError("unable to translate macro: undefined identifier `_Filet`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:413:9
pub const __FILE_T = @compileError("unable to translate macro: undefined identifier `_Filet`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:437:9
pub const __STACK_T = __32_64_STACK_T(?*anyopaque, _Sizet);
pub const __32_64_STACK_T = @compileError("unable to translate macro: undefined identifier `ss_sp`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:446:9
pub const __SIGSET_T = _Uint64t;
pub const __UCONTEXT_T = @compileError("unable to translate macro: undefined identifier `__ucontext_t`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:457:9
pub const __PTHREAD_KEY_T = c_int;
pub const __PTHREAD_COND_T = struct__sync_cond;
pub const __PTHREAD_CONDATTR_T = @compileError("unable to translate macro: undefined identifier `_sync_attr`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:492:9
pub const __PTHREAD_MUTEX_T = struct__sync_mutex;
pub const __PTHREAD_RWLOCK_T = struct__sync_rwlock;
pub const __PTHREAD_MUTEXATTR_T = @compileError("unable to translate macro: undefined identifier `_sync_attr`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:501:9
pub const __PTHREAD_ONCE_T = @compileError("unable to translate macro: undefined identifier `_pthread_once`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:504:9
pub const __THRD_COND_T = struct__sync_cond;
pub const __THRD_THRD_T = _Int32t;
pub const __THRD_TSS_T = c_int;
pub const __THRD_MTX_T = struct__sync_mutex;
pub const __THRD_ONCE_T = @compileError("unable to translate macro: undefined identifier `_thrd_once`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:526:9
pub const __THRD_ONCE_INIT = @compileError("unable to translate C expr: unexpected token '{'");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:533:9
pub const _NTO_SYNC_NONRECURSIVE = __helpers.promoteIntLiteral(c_uint, 0x80000000, .hex);
pub const _NTO_SYNC_SHARED = __helpers.promoteIntLiteral(c_uint, 0x40000000, .hex);
pub const _NTO_SYNC_PRIOCEILING = __helpers.promoteIntLiteral(c_uint, 0x20000000, .hex);
pub const _NTO_SYNC_PRIONONE = __helpers.promoteIntLiteral(c_uint, 0x10000000, .hex);
pub const _NTO_SYNC_WAKEUP = __helpers.promoteIntLiteral(c_uint, 0x08000000, .hex);
pub const _NTO_SYNC_KFORCE = __helpers.promoteIntLiteral(c_uint, 0x04000000, .hex);
pub const _NTO_SYNC_ROBUST = __helpers.promoteIntLiteral(c_uint, 0x02000000, .hex);
pub const _NTO_SYNC_NOERRORCHECK = __helpers.promoteIntLiteral(c_uint, 0x01000000, .hex);
pub const _NTO_SYNC_COUNTMASK = __helpers.promoteIntLiteral(c_uint, 0x00ffffff, .hex);
pub const _NTO_SYNC_MUTEX_FREE = @as(c_uint, 0x00000000);
pub const _NTO_SYNC_WAITING = __helpers.promoteIntLiteral(c_uint, 0x80000000, .hex);
pub const _NTO_SYNC_OWNER_MASK = __helpers.promoteIntLiteral(c_uint, 0x7fffffff, .hex);
pub const _NTO_SYNC_INITIALIZER = __helpers.promoteIntLiteral(c_uint, 0xffffffff, .hex);
pub const _NTO_SYNC_DESTROYED = __helpers.promoteIntLiteral(c_uint, 0xfffffffe, .hex);
pub const _NTO_SYNC_NAMED_SEM = __helpers.promoteIntLiteral(c_uint, 0xfffffffd, .hex);
pub const _NTO_SYNC_SEM = __helpers.promoteIntLiteral(c_uint, 0xfffffffc, .hex);
pub const _NTO_SYNC_COND = __helpers.promoteIntLiteral(c_uint, 0xfffffffb, .hex);
pub const _NTO_SYNC_SPIN = __helpers.promoteIntLiteral(c_uint, 0xfffffffa, .hex);
pub const _NTO_SYNC_JOB = __helpers.promoteIntLiteral(c_uint, 0xfffffff9, .hex);
pub const _NTO_SYNC_BARRIER = __helpers.promoteIntLiteral(c_uint, 0xfffffff8, .hex);
pub const _NTO_SYNC_RWLOCK = __helpers.promoteIntLiteral(c_uint, 0xfffffff7, .hex);
pub const _NTO_SYNC_OWNERDEAD = __helpers.promoteIntLiteral(c_uint, 0xffffff00, .hex);
pub const _D0 = @as(c_int, 3);
pub const _DLONG = @as(c_int, 2);
pub const _LBIAS = @as(c_int, 0x3ffe);
pub const _LOFF = @as(c_int, 15);
pub const _DBIAS = @as(c_int, 0x3fe);
pub const _DOFF = @as(c_int, 4);
pub const _FBIAS = @as(c_int, 0x7e);
pub const _FOFF = @as(c_int, 7);
pub const _FRND = @as(c_int, 1);
pub const _BITS_BYTE = @as(c_int, 8);
pub const _C2 = @as(c_int, 1);
pub const _CSIGN = @as(c_int, 0);
pub const _MBMAX = @as(c_int, 8);
pub const _MAX_EXP_DIG = @as(c_int, 8);
pub const _MAX_INT_DIG = @as(c_int, 32);
pub const _MAX_SIG_DIG = @as(c_int, 48);
pub const __WINT_T = _Wintt;
pub const __MBSTATE_T = _Mbstatet;
pub const __OFF_T = _Offt;
pub const __OFF64_T = _Off64t;
pub const __FPOS_T = _Fpost;
pub const __CLOCKADJUST = @compileError("unable to translate macro: undefined identifier `tick_count`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/platform.h:485:9
pub const __ITIMER = @compileError("unable to translate macro: undefined identifier `nsec`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/platform.h:491:9
pub const __TIMER_INFO = @compileError("unable to translate macro: undefined identifier `_itimer`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/platform.h:497:9
pub const __SA_ACTION_FUNC_T = @compileError("unable to translate macro: undefined identifier `_siginfo`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/platform.h:510:9
pub const __PATH_MAX = @as(c_int, 1024);
pub const _INTMAXT = "";
pub inline fn INT8_C(__x: anytype) @TypeOf(__x) {
    _ = &__x;
    return __x;
}
pub inline fn INT16_C(__x: anytype) @TypeOf(__x) {
    _ = &__x;
    return __x;
}
pub inline fn INT32_C(__x: anytype) @TypeOf(__x) {
    _ = &__x;
    return __x;
}
pub inline fn UINT8_C(__x: anytype) @TypeOf(__x) {
    _ = &__x;
    return __x;
}
pub inline fn UINT16_C(__x: anytype) @TypeOf(__x) {
    _ = &__x;
    return __x;
}
pub const UINT32_C = __helpers.U_SUFFIX;
pub const INT64_C = __helpers.L_SUFFIX;
pub const UINT64_C = __helpers.UL_SUFFIX;
pub const INTMAX_C = __helpers.L_SUFFIX;
pub const UINTMAX_C = __helpers.UL_SUFFIX;
pub const _INT64_C = __helpers.L_SUFFIX;
pub const _UINT64_C = __helpers.UL_SUFFIX;
pub inline fn SIZE_C(__x: anytype) @TypeOf(UINT64_C(__x)) {
    _ = &__x;
    return UINT64_C(__x);
}
pub inline fn SSIZE_C(__x: anytype) @TypeOf(INT64_C(__x)) {
    _ = &__x;
    return INT64_C(__x);
}
pub const INT8_MIN = -@as(c_int, 0x7f) - @as(c_int, 1);
pub const INT16_MIN = -@as(c_int, 0x7fff) - @as(c_int, 1);
pub const INT32_MIN = -__helpers.promoteIntLiteral(c_int, 0x7fffffff, .hex) - @as(c_int, 1);
pub const INT64_MIN = _INT64_C(-__helpers.promoteIntLiteral(c_int, 0x7fffffffffffffff, .hex)) - _INT64_C(@as(c_int, 1));
pub const INT8_MAX = @as(c_int, 0x7f);
pub const INT16_MAX = @as(c_int, 0x7fff);
pub const INT32_MAX = __helpers.promoteIntLiteral(c_int, 0x7fffffff, .hex);
pub const INT64_MAX = _INT64_C(__helpers.promoteIntLiteral(c_int, 0x7fffffffffffffff, .hex));
pub const UINT8_MAX = @as(c_int, 0xff);
pub const UINT16_MAX = __helpers.promoteIntLiteral(c_int, 0xffff, .hex);
pub const UINT32_MAX = __helpers.promoteIntLiteral(c_uint, 0xffffffff, .hex);
pub const UINT64_MAX = _UINT64_C(__helpers.promoteIntLiteral(c_int, 0xffffffffffffffff, .hex));
pub const INTPTR_MIN = _INT64_C(-__helpers.promoteIntLiteral(c_int, 0x7fffffffffffffff, .hex)) - _INT64_C(@as(c_int, 1));
pub const INTPTR_MAX = _INT64_C(__helpers.promoteIntLiteral(c_int, 0x7fffffffffffffff, .hex));
pub const UINTPTR_MAX = _INT64_C(__helpers.promoteIntLiteral(c_int, 0xffffffffffffffff, .hex));
pub const SIZE_MAX = UINT64_MAX;
pub const PTRDIFF_MIN = INTPTR_MIN;
pub const PTRDIFF_MAX = INTPTR_MAX;
pub const INT_LEAST8_MIN = -@as(c_int, 0x7f) - @as(c_int, 1);
pub const INT_LEAST16_MIN = -@as(c_int, 0x7fff) - @as(c_int, 1);
pub const INT_LEAST32_MIN = -__helpers.promoteIntLiteral(c_int, 0x7fffffff, .hex) - @as(c_int, 1);
pub const INT_LEAST64_MIN = _INT64_C(-__helpers.promoteIntLiteral(c_int, 0x7fffffffffffffff, .hex)) - _INT64_C(@as(c_int, 1));
pub const INT_LEAST8_MAX = @as(c_int, 0x7f);
pub const INT_LEAST16_MAX = @as(c_int, 0x7fff);
pub const INT_LEAST32_MAX = __helpers.promoteIntLiteral(c_int, 0x7fffffff, .hex);
pub const INT_LEAST64_MAX = _INT64_C(__helpers.promoteIntLiteral(c_int, 0x7fffffffffffffff, .hex));
pub const UINT_LEAST8_MAX = @as(c_int, 0xff);
pub const UINT_LEAST16_MAX = __helpers.promoteIntLiteral(c_int, 0xffff, .hex);
pub const UINT_LEAST32_MAX = __helpers.promoteIntLiteral(c_uint, 0xffffffff, .hex);
pub const UINT_LEAST64_MAX = _UINT64_C(__helpers.promoteIntLiteral(c_int, 0xffffffffffffffff, .hex));
pub const INT_FAST8_MIN = -@as(c_int, 0x7f) - @as(c_int, 1);
pub const INT_FAST16_MIN = -@as(c_int, 0x7fff) - @as(c_int, 1);
pub const INT_FAST32_MIN = -__helpers.promoteIntLiteral(c_int, 0x7fffffff, .hex) - @as(c_int, 1);
pub const INT_FAST64_MIN = _INT64_C(-__helpers.promoteIntLiteral(c_int, 0x7fffffffffffffff, .hex)) - _INT64_C(@as(c_int, 1));
pub const INT_FAST8_MAX = @as(c_int, 0x7f);
pub const INT_FAST16_MAX = @as(c_int, 0x7fff);
pub const INT_FAST32_MAX = __helpers.promoteIntLiteral(c_int, 0x7fffffff, .hex);
pub const INT_FAST64_MAX = _INT64_C(__helpers.promoteIntLiteral(c_int, 0x7fffffffffffffff, .hex));
pub const UINT_FAST8_MAX = @as(c_int, 0xff);
pub const UINT_FAST16_MAX = __helpers.promoteIntLiteral(c_int, 0xffff, .hex);
pub const UINT_FAST32_MAX = __helpers.promoteIntLiteral(c_uint, 0xffffffff, .hex);
pub const UINT_FAST64_MAX = _UINT64_C(__helpers.promoteIntLiteral(c_int, 0xffffffffffffffff, .hex));
pub const INTMAX_MIN = _INT64_C(-__helpers.promoteIntLiteral(c_int, 0x7fffffffffffffff, .hex)) - _INT64_C(@as(c_int, 1));
pub const INTMAX_MAX = _INT64_C(__helpers.promoteIntLiteral(c_int, 0x7fffffffffffffff, .hex));
pub const UINTMAX_MAX = _UINT64_C(__helpers.promoteIntLiteral(c_int, 0xffffffffffffffff, .hex));
pub const SIG_ATOMIC_MIN = INT32_MIN;
pub const SIG_ATOMIC_MAX = INT32_MAX;
pub const WCHAR_MIN = _WCMIN;
pub const WCHAR_MAX = _WCMAX;
pub const WINT_MIN = INT32_MIN;
pub const WINT_MAX = INT32_MAX;
pub const _STDARG_H_INCLUDED = "";
pub inline fn va_start(__p1: anytype, __p2: anytype) @TypeOf(__NTO_va_start_stdarg(__p1, __p2)) {
    _ = &__p1;
    _ = &__p2;
    return __NTO_va_start_stdarg(__p1, __p2);
}
pub inline fn va_arg(__p1: anytype, __p2: anytype) @TypeOf(__NTO_va_arg(__p1, __p2)) {
    _ = &__p1;
    _ = &__p2;
    return __NTO_va_arg(__p1, __p2);
}
pub inline fn __va_arg(__p1: anytype, __p2: anytype) @TypeOf(__NTO_va_arg(__p1, __p2)) {
    _ = &__p1;
    _ = &__p2;
    return __NTO_va_arg(__p1, __p2);
}
pub inline fn va_end(__p1: anytype) @TypeOf(__NTO_va_end(__p1)) {
    _ = &__p1;
    return __NTO_va_end(__p1);
}
pub inline fn va_copy(__d: anytype, __s: anytype) @TypeOf(__NTO_va_copy(__d, __s)) {
    _ = &__d;
    _ = &__s;
    return __NTO_va_copy(__d, __s);
}
pub const _STDBOOL_H_INCLUDED = "";
pub const @"bool" = bool;
pub const @"false" = @as(c_int, 0);
pub const @"true" = @as(c_int, 1);
pub const __bool_true_false_are_defined = @as(c_int, 1);
pub const _STDDEF_H_INCLUDED = "";
pub const _STDDEF_H_DECLARED = "";
pub const _YVALS = "";
pub const _CLANG = @as(c_int, 0);
pub const _GCC43 = ((_CLANG != 0) or (@as(c_int, 4) < __GNUC__)) or ((@as(c_int, 4) == __GNUC__) and (@as(c_int, 3) <= __GNUC_MINOR__));
pub const _GCC44 = ((_CLANG != 0) or (@as(c_int, 4) < __GNUC__)) or ((@as(c_int, 4) == __GNUC__) and (@as(c_int, 4) <= __GNUC_MINOR__));
pub const _GCC45 = ((_CLANG != 0) or (@as(c_int, 4) < __GNUC__)) or ((@as(c_int, 4) == __GNUC__) and (@as(c_int, 5) <= __GNUC_MINOR__));
pub const _GCC46 = ((_CLANG != 0) or (@as(c_int, 4) < __GNUC__)) or ((@as(c_int, 4) == __GNUC__) and (@as(c_int, 6) <= __GNUC_MINOR__));
pub const _GCC47 = ((_CLANG != 0) or (@as(c_int, 4) < __GNUC__)) or ((@as(c_int, 4) == __GNUC__) and (@as(c_int, 7) <= __GNUC_MINOR__));
pub const _GCC48 = ((_CLANG != 0) or (@as(c_int, 4) < __GNUC__)) or ((@as(c_int, 4) == __GNUC__) and (@as(c_int, 8) <= __GNUC_MINOR__));
pub const _GCC49 = ((_CLANG != 0) or (@as(c_int, 4) < __GNUC__)) or ((@as(c_int, 4) == __GNUC__) and (@as(c_int, 9) <= __GNUC_MINOR__));
pub const _GCC0X = _GCC43;
pub const _C99 = @as(c_int, 1);
pub const _FPP_TYPE = @compileError("unable to translate macro: undefined identifier `_FPP_AARCH64`");
// /Users/bitan/.qnx800/target/qnx/usr/include/yvals.h:118:11
pub const _HAS_POSIX_C_LIB = @as(c_int, 1);
pub const _UNINITALIZED_IS_ZERO = @as(c_int, 1);
pub const _TERMINATION_CLEANUP = @as(c_int, 0);
pub const _ADD_POSIX = @as(c_int, 1);
pub const _DEFAULT_LOCFILE = "/usr/share/locale/locale.file";
pub const _RSIZE_MAX = __helpers.cast(_Sizet, -@as(c_int, 1)) >> @as(c_int, 1);
pub const _MULTI_THREAD = @as(c_int, 1);
pub const _GLOBAL_LOCALE = @as(c_int, 1);
pub const _FILE_OP_LOCKS = @as(c_int, 1);
pub const _COMPILER_TLS = @as(c_int, 0);
pub const _TLS_QUAL = "";
pub const _ADDED_C_LIB = @as(c_int, 1);
pub const _HAS_TR1 = @as(c_int, 0);
pub const _HAS_CPP0X = @as(c_int, 0);
pub const _HAS_C9X = @as(c_int, 1);
pub const _HAS_CHAR16_T_LANGUAGE_SUPPORT = @as(c_int, 0);
pub const _HAS_FIXED_POINT = @as(c_int, 0);
pub const _HAS_NOEXCEPT = @as(c_int, 0);
pub const _NOEXCEPT = "";
pub const _USE_EXISTING_SYSTEM_NAMES = @as(c_int, 1);
pub const _NO_LOCALES = @as(c_int, 0);
pub const _HAS_OPENCL = @as(c_int, 0);
pub const _PASTE = @compileError("unable to translate C expr: unexpected token '##'");
// /Users/bitan/.qnx800/target/qnx/usr/include/yvals.h:295:9
pub const _STATIC_CONST = @compileError("unable to translate C expr: unexpected token 'static'");
// /Users/bitan/.qnx800/target/qnx/usr/include/yvals.h:296:9
pub const _EXTERN_CONST = @compileError("unable to translate C expr: unexpected token 'const'");
// /Users/bitan/.qnx800/target/qnx/usr/include/yvals.h:299:9
pub const _EXTERN_CONST_DECL = @compileError("unable to translate C expr: unexpected token 'extern'");
// /Users/bitan/.qnx800/target/qnx/usr/include/yvals.h:300:9
pub const _EXTERN_CONST_DEF = @compileError("unable to translate C expr: unexpected token 'const'");
// /Users/bitan/.qnx800/target/qnx/usr/include/yvals.h:306:9
pub const _CDECL = "";
pub const _THROW_N = @compileError("unable to translate macro: undefined identifier `_THROW_NCEE`");
// /Users/bitan/.qnx800/target/qnx/usr/include/yvals.h:314:9
pub const _LONGLONG = c_longlong;
pub const _ULONGLONG = c_ulonglong;
pub const _ILONG = @as(c_int, 1);
pub const _FNAMAX = @as(c_int, 260);
pub const _FOPMAX = @as(c_int, 20);
pub const _TNAMAX = @as(c_int, 16);
pub inline fn _FD_NO(str: anytype) @TypeOf(str.*._Handle) {
    _ = &str;
    return str.*._Handle;
}
pub inline fn _FD_VALID(fd: anytype) @TypeOf(@as(c_int, 0) <= fd) {
    _ = &fd;
    return @as(c_int, 0) <= fd;
}
pub const _FD_INVALID = -@as(c_int, 1);
pub inline fn _SYSCH(x: anytype) @TypeOf(x) {
    _ = &x;
    return x;
}
pub const _SYSCH_T = "";
pub const _MEMBND = @as(c_uint, 4);
pub const _CPS = @as(c_int, 1000);
pub const _TBIAS = ((@as(c_int, 70) * @as(c_ulong, 365)) + @as(c_int, 17)) * __helpers.promoteIntLiteral(c_int, 86400, .decimal);
pub const _BEGIN_LOCK = @compileError("unable to translate macro: undefined identifier `_Lockit`");
// /Users/bitan/.qnx800/target/qnx/usr/include/yvals.h:472:10
pub const _END_LOCK = @compileError("unable to translate C expr: unexpected token '}'");
// /Users/bitan/.qnx800/target/qnx/usr/include/yvals.h:473:10
pub const _LOCK_LOCALE = @as(c_int, 0);
pub const _LOCK_MALLOC = @as(c_int, 1);
pub const _LOCK_STREAM = @as(c_int, 2);
pub const _LOCK_DEBUG = @as(c_int, 3);
pub const _MAX_LOCK = @as(c_int, 4);
pub const _STRINGIZEX = @compileError("unable to translate C expr: unexpected token ''");
// /Users/bitan/.qnx800/target/qnx/usr/include/yvals.h:495:9
pub inline fn _STRINGIZE(x: anytype) @TypeOf(_STRINGIZEX(x)) {
    _ = &x;
    return _STRINGIZEX(x);
}
pub const NULL = _NULL;
pub const offsetof = @compileError("unable to translate macro: undefined identifier `__builtin_offsetof`");
// /Users/bitan/.qnx800/target/qnx/usr/include/stddef.h:63:10
pub inline fn _PAYLOAD_OF(obj: anytype, hdr_member: anytype) @TypeOf(__PAYLOAD_OF(obj, hdr_member)) {
    _ = &obj;
    _ = &hdr_member;
    return __PAYLOAD_OF(obj, hdr_member);
}
pub const YG_EXTERN_C_BEGIN = "";
pub const YG_EXTERN_C_END = "";
pub const YG_DEPRECATED = @compileError("unable to translate macro: undefined identifier `deprecated`");
// opentui/packages/native/zig-deps/yoga/yoga/YGMacros.h:27:9
pub const YG_EXPORT = @compileError("unable to translate macro: undefined identifier `visibility`");
// opentui/packages/native/zig-deps/yoga/yoga/YGMacros.h:35:9
pub const YG_ENUM_BEGIN = @compileError("unable to translate macro: untranslatable usage of arg `name`");
// opentui/packages/native/zig-deps/yoga/yoga/YGMacros.h:53:9
pub inline fn YG_ENUM_END(name: anytype) @TypeOf(name) {
    _ = &name;
    return name;
}
pub inline fn YG_DEFINE_ENUM_FLAG_OPERATORS(name: anytype) void {
    _ = &name;
    return;
}
pub const YG_ENUM_DECL = @compileError("unable to translate macro: undefined identifier `ToString`");
// opentui/packages/native/zig-deps/yoga/yoga/YGMacros.h:99:9
pub const _MATH_H_INCLUDED = "";
pub const M_E = @as(f64, 2.7182818284590452354);
pub const M_LOG2E = @as(f64, 1.4426950408889634074);
pub const M_LOG10E = @as(f64, 0.43429448190325182765);
pub const M_LN2 = @as(f64, 0.69314718055994530942);
pub const M_LN10 = @as(f64, 2.30258509299404568402);
pub const M_PI = @as(f64, 3.14159265358979323846);
pub const M_PI_2 = @as(f64, 1.57079632679489661923);
pub const M_PI_4 = @as(f64, 0.78539816339744830962);
pub const M_1_PI = @as(f64, 0.31830988618379067154);
pub const M_2_PI = @as(f64, 0.63661977236758134308);
pub const M_2_SQRTPI = @as(f64, 1.12837916709551257390);
pub const M_SQRT2 = @as(f64, 1.41421356237309504880);
pub const M_SQRT1_2 = @as(f64, 0.70710678118654752440);
pub const MAXFLOAT = __helpers.cast(f32, @as(f64, 3.40282346638528860e+38));
pub const HUGE_VAL = @compileError("unable to translate macro: undefined identifier `__builtin_huge_val`");
// /Users/bitan/.qnx800/target/qnx/usr/include/math.h:44:9
pub const HUGE_VALF = __builtin.huge_valf();
pub const HUGE_VALL = @compileError("unable to translate macro: undefined identifier `__builtin_huge_vall`");
// /Users/bitan/.qnx800/target/qnx/usr/include/math.h:48:9
pub const INFINITY = __builtin.inff();
pub const NAN = __builtin.nanf("");
pub const FP_INFINITE = @as(c_int, 0x01);
pub const FP_NAN = @as(c_int, 0x02);
pub const FP_NORMAL = @as(c_int, 0x04);
pub const FP_SUBNORMAL = @as(c_int, 0x08);
pub const FP_ZERO = @as(c_int, 0x10);
pub const FP_ILOGB0 = -__INT_MAX__;
pub const FP_ILOGBNAN = __INT_MAX__;
pub const FP_FAST_FMAF = @as(c_int, 1);
pub const FP_FAST_FMA = @as(c_int, 1);
pub const FP_FAST_FMAL = @as(c_int, 1);
pub const MATH_ERRNO = @as(c_int, 1);
pub const MATH_ERREXCEPT = @as(c_int, 2);
pub const math_errhandling = MATH_ERREXCEPT;
pub inline fn __fp_generic(x: anytype, fnf: anytype, @"fn": anytype, fnl: anytype) @TypeOf(if (__helpers.cast(bool, __helpers.sizeof(x) == __helpers.sizeof(f32))) fnf(x) else if (__helpers.cast(bool, __helpers.sizeof(x) == __helpers.sizeof(f64))) @"fn"(x) else fnl(x)) {
    _ = &x;
    _ = &fnf;
    _ = &@"fn";
    _ = &fnl;
    return if (__helpers.cast(bool, __helpers.sizeof(x) == __helpers.sizeof(f32))) fnf(x) else if (__helpers.cast(bool, __helpers.sizeof(x) == __helpers.sizeof(f64))) @"fn"(x) else fnl(x);
}
pub inline fn fpclassify(x: anytype) @TypeOf(__fp_generic(x, __fpclassifyf, __fpclassifyd, __fpclassifyl)) {
    _ = &x;
    return __fp_generic(x, __fpclassifyf, __fpclassifyd, __fpclassifyl);
}
pub inline fn isfinite(x: anytype) @TypeOf(__fp_generic(x, __isfinitef, __isfinite, __isfinitel)) {
    _ = &x;
    return __fp_generic(x, __isfinitef, __isfinite, __isfinitel);
}
pub inline fn isinf(x: anytype) @TypeOf(__fp_generic(x, __isinff, __isinf, __isinfl)) {
    _ = &x;
    return __fp_generic(x, __isinff, __isinf, __isinfl);
}
pub inline fn isnan(x: anytype) @TypeOf(__fp_generic(x, __inline_isnanf, __inline_isnan, __inline_isnanl)) {
    _ = &x;
    return __fp_generic(x, __inline_isnanf, __inline_isnan, __inline_isnanl);
}
pub inline fn isnormal(x: anytype) @TypeOf(__fp_generic(x, __isnormalf, __isnormal, __isnormall)) {
    _ = &x;
    return __fp_generic(x, __isnormalf, __isnormal, __isnormall);
}
pub inline fn signbit(x: anytype) @TypeOf(__fp_generic(x, __signbitf, __signbit, __signbitl)) {
    _ = &x;
    return __fp_generic(x, __signbitf, __signbit, __signbitl);
}
pub const isgreater = @compileError("unable to translate macro: undefined identifier `__builtin_isgreater`");
// /Users/bitan/.qnx800/target/qnx/usr/include/math.h:82:9
pub const isgreaterequal = @compileError("unable to translate macro: undefined identifier `__builtin_isgreaterequal`");
// /Users/bitan/.qnx800/target/qnx/usr/include/math.h:83:9
pub const isless = @compileError("unable to translate macro: undefined identifier `__builtin_isless`");
// /Users/bitan/.qnx800/target/qnx/usr/include/math.h:84:9
pub const islessequal = @compileError("unable to translate macro: undefined identifier `__builtin_islessequal`");
// /Users/bitan/.qnx800/target/qnx/usr/include/math.h:85:9
pub const islessgreater = @compileError("unable to translate macro: undefined identifier `__builtin_islessgreater`");
// /Users/bitan/.qnx800/target/qnx/usr/include/math.h:86:9
pub const isunordered = @compileError("unable to translate macro: undefined identifier `__builtin_isunordered`");
// /Users/bitan/.qnx800/target/qnx/usr/include/math.h:87:9
pub const YGUndefined = NAN;
pub const OT_YOGA_LOG_BUFFER_SIZE = @as(c_int, 4096);
pub const OT_YOGA_DEPTH_MAX = @as(c_int, 256);
pub const OT_YOGA_NOEXCEPT = "";
pub const __iovec32 = struct___iovec32;
pub const __iovec64 = struct___iovec64;
pub const _sync_mutex = struct__sync_mutex;
pub const _sync_cond = struct__sync_cond;
pub const _sync_sem = struct__sync_sem;
pub const _sync_rwlock = struct__sync_rwlock;
pub const YGNode = struct_YGNode;
pub const YGConfig = struct_YGConfig;
