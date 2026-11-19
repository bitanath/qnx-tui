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
pub const ot_status = i32;
pub const struct_ot_context = opaque {
    pub const ot_scene_set_hooks = __root.ot_scene_set_hooks;
    pub const ot_scene_frame_step_with_geometry = __root.ot_scene_frame_step_with_geometry;
    pub const ot_scene_frame_get_paint_slots = __root.ot_scene_frame_get_paint_slots;
    pub const ot_scene_frame_cancel = __root.ot_scene_frame_cancel;
    pub const ot_scene_create_node = __root.ot_scene_create_node;
    pub const ot_scene_destroy_node = __root.ot_scene_destroy_node;
    pub const ot_scene_move_node = __root.ot_scene_move_node;
    pub const ot_scene_clear_children = __root.ot_scene_clear_children;
    pub const ot_scene_set_measure = __root.ot_scene_set_measure;
    pub const ot_scene_has_measure = __root.ot_scene_has_measure;
    pub const ot_scene_reaches_hooks = __root.ot_scene_reaches_hooks;
    pub const ot_scene_painted = __root.ot_scene_painted;
    pub const ot_scene_mark_dirty = __root.ot_scene_mark_dirty;
    pub const ot_scene_set_style = __root.ot_scene_set_style;
    pub const ot_scene_get_style = __root.ot_scene_get_style;
    pub const ot_scene_set_paint = __root.ot_scene_set_paint;
    pub const ot_scene_flush = __root.ot_scene_flush;
    pub const ot_scene_set_surface = __root.ot_scene_set_surface;
    pub const ot_scene_set_box_details = __root.ot_scene_set_box_details;
    pub const ot_scene_set_viewport = __root.ot_scene_set_viewport;
    pub const ot_scene_set_scroll = __root.ot_scene_set_scroll;
    pub const ot_scene_set_scroll_arrow = __root.ot_scene_set_scroll_arrow;
    pub const ot_scene_scroll_to = __root.ot_scene_scroll_to;
    pub const ot_scene_scroll_request = __root.ot_scene_scroll_request;
    pub const ot_scene_get_scroll = __root.ot_scene_get_scroll;
    pub const ot_scene_set_focus = __root.ot_scene_set_focus;
    pub const ot_scene_set_slider = __root.ot_scene_set_slider;
    pub const ot_scene_set_arrow = __root.ot_scene_set_arrow;
    pub const ot_scene_get_slider_thumb = __root.ot_scene_get_slider_thumb;
    pub const ot_scene_set_text = __root.ot_scene_set_text;
    pub const ot_scene_set_styled_text = __root.ot_scene_set_styled_text;
    pub const ot_scene_set_text_options = __root.ot_scene_set_text_options;
    pub const ot_scene_set_text_selection = __root.ot_scene_set_text_selection;
    pub const ot_scene_get_text_selection = __root.ot_scene_get_text_selection;
    pub const ot_scene_get_selected_text = __root.ot_scene_get_selected_text;
    pub const ot_scene_get_text = __root.ot_scene_get_text;
    pub const ot_scene_get_text_info = __root.ot_scene_get_text_info;
    pub const ot_scene_get_text_lines = __root.ot_scene_get_text_lines;
    pub const ot_scene_get_text_byte_at = __root.ot_scene_get_text_byte_at;
    pub const ot_scene_get_layout = __root.ot_scene_get_layout;
    pub const ot_scene_paint = __root.ot_scene_paint;
    pub const ot_scene_hit_test = __root.ot_scene_hit_test;
    pub const ot_scene_hit_test_excluding = __root.ot_scene_hit_test_excluding;
    pub const ot_scene_get_stats = __root.ot_scene_get_stats;
    pub const ot_scene_set_debug_flags = __root.ot_scene_set_debug_flags;
    pub const ot_scene_get_cursor_state = __root.ot_scene_get_cursor_state;
    pub const ot_scene_frame_copy_buffer = __root.ot_scene_frame_copy_buffer;
    pub const ot_scene_measure_layout = __root.ot_scene_measure_layout;
    pub const ot_session_render_split = __root.ot_session_render_split;
    pub const ot_session_split_control = __root.ot_session_split_control;
    pub const ot_session_set_screen = __root.ot_session_set_screen;
    pub const ot_session_sync_detached = __root.ot_session_sync_detached;
    pub const ot_unicode_create = __root.ot_unicode_create;
    pub const ot_unicode_destroy = __root.ot_unicode_destroy;
    pub const ot_unicode_get = __root.ot_unicode_get;
    pub const ot_buffer_draw_unicode = __root.ot_buffer_draw_unicode;
    pub const ot_embedded_terminal_create = __root.ot_embedded_terminal_create;
    pub const ot_embedded_terminal_destroy = __root.ot_embedded_terminal_destroy;
    pub const ot_embedded_terminal_write = __root.ot_embedded_terminal_write;
    pub const ot_embedded_terminal_resize = __root.ot_embedded_terminal_resize;
    pub const ot_embedded_terminal_command = __root.ot_embedded_terminal_command;
    pub const ot_embedded_terminal_set_selection = __root.ot_embedded_terminal_set_selection;
    pub const ot_embedded_terminal_get_selected_text = __root.ot_embedded_terminal_get_selected_text;
    pub const ot_embedded_terminal_compose = __root.ot_embedded_terminal_compose;
    pub const ot_embedded_terminal_cursor_get = __root.ot_embedded_terminal_cursor_get;
    pub const ot_embedded_terminal_scrollbar_get = __root.ot_embedded_terminal_scrollbar_get;
    pub const ot_embedded_terminal_encode_key = __root.ot_embedded_terminal_encode_key;
    pub const ot_embedded_terminal_encode_mouse = __root.ot_embedded_terminal_encode_mouse;
    pub const ot_embedded_terminal_encode_paste = __root.ot_embedded_terminal_encode_paste;
    pub const ot_embedded_terminal_encode_focus = __root.ot_embedded_terminal_encode_focus;
    pub const ot_embedded_terminal_drain_responses = __root.ot_embedded_terminal_drain_responses;
    pub const ot_edit_buffer_create = __root.ot_edit_buffer_create;
    pub const ot_edit_buffer_destroy = __root.ot_edit_buffer_destroy;
    pub const ot_editor_view_create = __root.ot_editor_view_create;
    pub const ot_editor_view_destroy = __root.ot_editor_view_destroy;
    pub const ot_syntax_style_create = __root.ot_syntax_style_create;
    pub const ot_syntax_style_destroy = __root.ot_syntax_style_destroy;
    pub const ot_edit_buffer_set_syntax_style = __root.ot_edit_buffer_set_syntax_style;
    pub const ot_edit_buffer_set_text = __root.ot_edit_buffer_set_text;
    pub const ot_edit_buffer_insert_text = __root.ot_edit_buffer_insert_text;
    pub const ot_edit_buffer_delete_range = __root.ot_edit_buffer_delete_range;
    pub const ot_edit_buffer_set_cursor = __root.ot_edit_buffer_set_cursor;
    pub const ot_edit_buffer_get_text = __root.ot_edit_buffer_get_text;
    pub const ot_edit_buffer_get_info = __root.ot_edit_buffer_get_info;
    pub const ot_edit_buffer_set_tab_width = __root.ot_edit_buffer_set_tab_width;
    pub const ot_edit_buffer_command = __root.ot_edit_buffer_command;
    pub const ot_edit_buffer_history = __root.ot_edit_buffer_history;
    pub const ot_edit_buffer_get_position = __root.ot_edit_buffer_get_position;
    pub const ot_edit_buffer_get_range = __root.ot_edit_buffer_get_range;
    pub const ot_edit_buffer_convert_offset = __root.ot_edit_buffer_convert_offset;
    pub const ot_edit_buffer_measure_text = __root.ot_edit_buffer_measure_text;
    pub const ot_edit_measure_text = __root.ot_edit_measure_text;
    pub const ot_edit_buffer_set_defaults = __root.ot_edit_buffer_set_defaults;
    pub const ot_syntax_style_register = __root.ot_syntax_style_register;
    pub const ot_syntax_style_resolve = __root.ot_syntax_style_resolve;
    pub const ot_syntax_style_get_count = __root.ot_syntax_style_get_count;
    pub const ot_edit_buffer_highlight = __root.ot_edit_buffer_highlight;
    pub const ot_edit_buffer_get_highlights = __root.ot_edit_buffer_get_highlights;
    pub const ot_context_group_set = __root.ot_context_group_set;
    pub const ot_edit_buffer_set_layer = __root.ot_edit_buffer_set_layer;
    pub const ot_edit_buffer_mark = __root.ot_edit_buffer_mark;
    pub const ot_edit_buffer_get_marks = __root.ot_edit_buffer_get_marks;
    pub const ot_markdown_create = __root.ot_markdown_create;
    pub const ot_markdown_destroy = __root.ot_markdown_destroy;
    pub const ot_markdown_set_options = __root.ot_markdown_set_options;
    pub const ot_markdown_append = __root.ot_markdown_append;
    pub const ot_markdown_set = __root.ot_markdown_set;
    pub const ot_markdown_finish = __root.ot_markdown_finish;
    pub const ot_markdown_get_source = __root.ot_markdown_get_source;
    pub const ot_markdown_read_changes = __root.ot_markdown_read_changes;
    pub const ot_markdown_read_source = __root.ot_markdown_read_source;
    pub const ot_markdown_read_leaf = __root.ot_markdown_read_leaf;
    pub const ot_markdown_bind = __root.ot_markdown_bind;
    pub const ot_editor_view_set_viewport = __root.ot_editor_view_set_viewport;
    pub const ot_editor_view_get_viewport = __root.ot_editor_view_get_viewport;
    pub const ot_editor_view_set_scroll_margin = __root.ot_editor_view_set_scroll_margin;
    pub const ot_editor_view_command = __root.ot_editor_view_command;
    pub const ot_editor_view_replace_selection = __root.ot_editor_view_replace_selection;
    pub const ot_editor_view_set_tab_color = __root.ot_editor_view_set_tab_color;
    pub const ot_editor_view_select = __root.ot_editor_view_select;
    pub const ot_editor_view_get_info = __root.ot_editor_view_get_info;
    pub const ot_editor_view_get_selection = __root.ot_editor_view_get_selection;
    pub const ot_editor_view_get_selected_text = __root.ot_editor_view_get_selected_text;
    pub const ot_editor_view_get_position = __root.ot_editor_view_get_position;
    pub const ot_editor_view_get_lines = __root.ot_editor_view_get_lines;
    pub const ot_editor_view_measure = __root.ot_editor_view_measure;
    pub const ot_editor_view_set_placeholder = __root.ot_editor_view_set_placeholder;
    pub const ot_context_set_edit_event_callback = __root.ot_context_set_edit_event_callback;
    pub const ot_scene_set_editor_view = __root.ot_scene_set_editor_view;
    pub const ot_scene_set_editor_options = __root.ot_scene_set_editor_options;
    pub const ot_image_destroy = __root.ot_image_destroy;
    pub const ot_image_inspect = __root.ot_image_inspect;
    pub const ot_image_decode = __root.ot_image_decode;
    pub const ot_image_create_pixels = __root.ot_image_create_pixels;
    pub const ot_image_update_pixels = __root.ot_image_update_pixels;
    pub const ot_image_clone = __root.ot_image_clone;
    pub const ot_image_retain = __root.ot_image_retain;
    pub const ot_image_get_info = __root.ot_image_get_info;
    pub const ot_image_resize = __root.ot_image_resize;
    pub const ot_image_extract = __root.ot_image_extract;
    pub const ot_image_extend = __root.ot_image_extend;
    pub const ot_image_transform = __root.ot_image_transform;
    pub const ot_image_composite = __root.ot_image_composite;
    pub const ot_image_copy_pixels = __root.ot_image_copy_pixels;
    pub const ot_image_copy_png = __root.ot_image_copy_png;
    pub const ot_image_take_pixels = __root.ot_image_take_pixels;
    pub const ot_image_pixels_release = __root.ot_image_pixels_release;
    pub const ot_scene_set_image = __root.ot_scene_set_image;
    pub const ot_scene_set_crop = __root.ot_scene_set_crop;
    pub const ot_scene_set_video = __root.ot_scene_set_video;
    pub const ot_video_open = __root.ot_video_open;
    pub const ot_video_play = __root.ot_video_play;
    pub const ot_video_pause = __root.ot_video_pause;
    pub const ot_video_seek = __root.ot_video_seek;
    pub const ot_video_set_loop = __root.ot_video_set_loop;
    pub const ot_video_set_muted = __root.ot_video_set_muted;
    pub const ot_video_set_volume = __root.ot_video_set_volume;
    pub const ot_video_set_av_sync_offset = __root.ot_video_set_av_sync_offset;
    pub const ot_video_set_max_fps = __root.ot_video_set_max_fps;
    pub const ot_video_get_state = __root.ot_video_get_state;
    pub const ot_video_get_error = __root.ot_video_get_error;
    pub const ot_audio_create = __root.ot_audio_create;
    pub const ot_audio_destroy = __root.ot_audio_destroy;
    pub const ot_audio_start = __root.ot_audio_start;
    pub const ot_audio_stop = __root.ot_audio_stop;
    pub const ot_audio_load = __root.ot_audio_load;
    pub const ot_audio_play = __root.ot_audio_play;
    pub const ot_audio_stop_voice = __root.ot_audio_stop_voice;
    pub const ot_audio_set_volume = __root.ot_audio_set_volume;
    pub const ot_audio_mix = __root.ot_audio_mix;
    pub const ot_buffer_draw_image = __root.ot_buffer_draw_image;
    pub const ot_session_set_image_resolution = __root.ot_session_set_image_resolution;
    pub const ot_session_set_kitty_image_transport = __root.ot_session_set_kitty_image_transport;
    pub const ot_session_get_kitty_image_transport = __root.ot_session_get_kitty_image_transport;
    pub const ot_session_poll_kitty_image_transport = __root.ot_session_poll_kitty_image_transport;
    pub const ot_session_cancel_kitty_image_transport = __root.ot_session_cancel_kitty_image_transport;
    pub const ot_session_process_kitty_image_reply = __root.ot_session_process_kitty_image_reply;
    pub const ot_session_start_kitty_file_probe = __root.ot_session_start_kitty_file_probe;
    pub const ot_text_buffer_create = __root.ot_text_buffer_create;
    pub const ot_text_buffer_destroy = __root.ot_text_buffer_destroy;
    pub const ot_text_buffer_view_create = __root.ot_text_buffer_view_create;
    pub const ot_text_buffer_view_destroy = __root.ot_text_buffer_view_destroy;
    pub const ot_text_buffer_set_text = __root.ot_text_buffer_set_text;
    pub const ot_text_buffer_append = __root.ot_text_buffer_append;
    pub const ot_text_buffer_clear = __root.ot_text_buffer_clear;
    pub const ot_text_buffer_set_styled_text = __root.ot_text_buffer_set_styled_text;
    pub const ot_text_buffer_replace_styled_batch = __root.ot_text_buffer_replace_styled_batch;
    pub const ot_text_buffer_set_syntax_style = __root.ot_text_buffer_set_syntax_style;
    pub const ot_text_buffer_get_info = __root.ot_text_buffer_get_info;
    pub const ot_text_buffer_get_text = __root.ot_text_buffer_get_text;
    pub const ot_text_buffer_get_range = __root.ot_text_buffer_get_range;
    pub const ot_text_buffer_set_defaults = __root.ot_text_buffer_set_defaults;
    pub const ot_text_buffer_set_tab_width = __root.ot_text_buffer_set_tab_width;
    pub const ot_text_buffer_set_width_method = __root.ot_text_buffer_set_width_method;
    pub const ot_text_buffer_highlight = __root.ot_text_buffer_highlight;
    pub const ot_text_buffer_get_highlights = __root.ot_text_buffer_get_highlights;
    pub const ot_text_buffer_set_layer = __root.ot_text_buffer_set_layer;
    pub const ot_text_buffer_view_set_viewport = __root.ot_text_buffer_view_set_viewport;
    pub const ot_text_buffer_view_command = __root.ot_text_buffer_view_command;
    pub const ot_text_buffer_view_set_tab_color = __root.ot_text_buffer_view_set_tab_color;
    pub const ot_text_buffer_view_select = __root.ot_text_buffer_view_select;
    pub const ot_text_buffer_view_get_info = __root.ot_text_buffer_view_get_info;
    pub const ot_text_buffer_view_get_selected_text = __root.ot_text_buffer_view_get_selected_text;
    pub const ot_text_buffer_view_get_lines = __root.ot_text_buffer_view_get_lines;
    pub const ot_text_buffer_view_measure = __root.ot_text_buffer_view_measure;
    pub const ot_scene_set_text_view = __root.ot_scene_set_text_view;
    pub const ot_scene_set_text_view_paint = __root.ot_scene_set_text_view_paint;
    pub const ot_buffer_draw_text_view = __root.ot_buffer_draw_text_view;
    pub const ot_buffer_draw_editor_view = __root.ot_buffer_draw_editor_view;
    pub const ot_buffer_draw_scene_body = __root.ot_buffer_draw_scene_body;
    pub const ot_scene_frame_acquire_buffer_lease = __root.ot_scene_frame_acquire_buffer_lease;
    pub const ot_scene_frame_commit = __root.ot_scene_frame_commit;
    pub const ot_context_destroy = __root.ot_context_destroy;
    pub const ot_context_get_last_error = __root.ot_context_get_last_error;
    pub const ot_context_drain_diagnostics = __root.ot_context_drain_diagnostics;
    pub const ot_context_get_link_url = __root.ot_context_get_link_url;
    pub const ot_buffer_create = __root.ot_buffer_create;
    pub const ot_buffer_destroy = __root.ot_buffer_destroy;
    pub const ot_buffer_resize = __root.ot_buffer_resize;
    pub const ot_buffer_draw = __root.ot_buffer_draw;
    pub const ot_buffer_stack = __root.ot_buffer_stack;
    pub const ot_buffer_draw_grid = __root.ot_buffer_draw_grid;
    pub const ot_buffer_draw_packed = __root.ot_buffer_draw_packed;
    pub const ot_buffer_draw_supersample = __root.ot_buffer_draw_supersample;
    pub const ot_buffer_draw_grayscale = __root.ot_buffer_draw_grayscale;
    pub const ot_buffer_color_matrix = __root.ot_buffer_color_matrix;
    pub const ot_buffer_acquire_lease = __root.ot_buffer_acquire_lease;
    pub const ot_session_create = __root.ot_session_create;
    pub const ot_session_attach_renderer = __root.ot_session_attach_renderer;
    pub const ot_session_attach_renderer_with_env = __root.ot_session_attach_renderer_with_env;
    pub const ot_session_render = __root.ot_session_render;
    pub const ot_session_resize_renderer = __root.ot_session_resize_renderer;
    pub const ot_session_draw_buffer = __root.ot_session_draw_buffer;
    pub const ot_scene_frame_draw_buffer = __root.ot_scene_frame_draw_buffer;
    pub const ot_session_set_debug_overlay = __root.ot_session_set_debug_overlay;
    pub const ot_session_update_stats = __root.ot_session_update_stats;
    pub const ot_session_update_memory_stats = __root.ot_session_update_memory_stats;
    pub const ot_session_dump_hit_grid = __root.ot_session_dump_hit_grid;
    pub const ot_session_get_renderer_state = __root.ot_session_get_renderer_state;
    pub const ot_session_acquire_buffer_lease = __root.ot_session_acquire_buffer_lease;
    pub const ot_session_get_link_id = __root.ot_session_get_link_id;
    pub const ot_buffer_lease_validate = __root.ot_buffer_lease_validate;
    pub const ot_buffer_lease_release = __root.ot_buffer_lease_release;
    pub const ot_buffer_lease_get_real_char_size = __root.ot_buffer_lease_get_real_char_size;
    pub const ot_buffer_lease_write_resolved_chars = __root.ot_buffer_lease_write_resolved_chars;
    pub const ot_session_setup_terminal = __root.ot_session_setup_terminal;
    pub const ot_session_suspend = __root.ot_session_suspend;
    pub const ot_session_resume = __root.ot_session_resume;
    pub const ot_session_get_terminal_state = __root.ot_session_get_terminal_state;
    pub const ot_session_control = __root.ot_session_control;
    pub const ot_session_get_capabilities = __root.ot_session_get_capabilities;
    pub const ot_session_clipboard = __root.ot_session_clipboard;
    pub const ot_session_set_palette_state = __root.ot_session_set_palette_state;
    pub const ot_session_notification = __root.ot_session_notification;
    pub const ot_session_pump = __root.ot_session_pump;
    pub const ot_session_input_feed = __root.ot_session_input_feed;
    pub const ot_session_input_expect = __root.ot_session_input_expect;
    pub const ot_session_input_reset = __root.ot_session_input_reset;
    pub const ot_session_get_write_limit = __root.ot_session_get_write_limit;
    pub const ot_session_write = __root.ot_session_write;
    pub const ot_session_read_output = __root.ot_session_read_output;
    pub const ot_session_drain_output = __root.ot_session_drain_output;
    pub const ot_session_drain_stdout = __root.ot_session_drain_stdout;
    pub const ot_session_post_stdout = __root.ot_session_post_stdout;
    pub const ot_session_complete_output = __root.ot_session_complete_output;
    pub const ot_session_close = __root.ot_session_close;
    pub const ot_session_drop_output = __root.ot_session_drop_output;
    pub const ot_session_pump_exit = __root.ot_session_pump_exit;
    pub const ot_session_cancel = __root.ot_session_cancel;
    pub const ot_session_get_state = __root.ot_session_get_state;
    pub const ot_session_destroy = __root.ot_session_destroy;
    pub const ot_clipboard_service_create = __root.ot_clipboard_service_create;
    pub const ot_clipboard_service_begin_shutdown = __root.ot_clipboard_service_begin_shutdown;
    pub const ot_clipboard_service_poll_shutdown = __root.ot_clipboard_service_poll_shutdown;
    pub const ot_clipboard_service_destroy = __root.ot_clipboard_service_destroy;
    pub const ot_clipboard_service_drain = __root.ot_clipboard_service_drain;
    pub const ot_clipboard_read_operation_start = __root.ot_clipboard_read_operation_start;
    pub const ot_clipboard_write_operation_start = __root.ot_clipboard_write_operation_start;
    pub const ot_clipboard_clear_operation_start = __root.ot_clipboard_clear_operation_start;
    pub const ot_clipboard_operation_poll = __root.ot_clipboard_operation_poll;
    pub const ot_clipboard_operation_cancel = __root.ot_clipboard_operation_cancel;
    pub const ot_clipboard_operation_result_mime_length = __root.ot_clipboard_operation_result_mime_length;
    pub const ot_clipboard_operation_result_mime_copy = __root.ot_clipboard_operation_result_mime_copy;
    pub const ot_clipboard_operation_result_data_length = __root.ot_clipboard_operation_result_data_length;
    pub const ot_clipboard_operation_result_data_copy = __root.ot_clipboard_operation_result_data_copy;
    pub const ot_clipboard_operation_result_error_code = __root.ot_clipboard_operation_result_error_code;
    pub const ot_clipboard_operation_result_diagnostic_length = __root.ot_clipboard_operation_result_diagnostic_length;
    pub const ot_clipboard_operation_result_diagnostic_copy = __root.ot_clipboard_operation_result_diagnostic_copy;
    pub const ot_clipboard_operation_destroy = __root.ot_clipboard_operation_destroy;
    pub const hooks = __root.ot_scene_set_hooks;
    pub const geometry = __root.ot_scene_frame_step_with_geometry;
    pub const slots = __root.ot_scene_frame_get_paint_slots;
    pub const cancel = __root.ot_scene_frame_cancel;
    pub const node = __root.ot_scene_create_node;
    pub const children = __root.ot_scene_clear_children;
    pub const measure = __root.ot_scene_set_measure;
    pub const painted = __root.ot_scene_painted;
    pub const dirty = __root.ot_scene_mark_dirty;
    pub const style = __root.ot_scene_set_style;
    pub const paint = __root.ot_scene_set_paint;
    pub const flush = __root.ot_scene_flush;
    pub const surface = __root.ot_scene_set_surface;
    pub const details = __root.ot_scene_set_box_details;
    pub const viewport = __root.ot_scene_set_viewport;
    pub const scroll = __root.ot_scene_set_scroll;
    pub const arrow = __root.ot_scene_set_scroll_arrow;
    pub const to = __root.ot_scene_scroll_to;
    pub const request = __root.ot_scene_scroll_request;
    pub const focus = __root.ot_scene_set_focus;
    pub const slider = __root.ot_scene_set_slider;
    pub const thumb = __root.ot_scene_get_slider_thumb;
    pub const text = __root.ot_scene_set_text;
    pub const options = __root.ot_scene_set_text_options;
    pub const selection = __root.ot_scene_set_text_selection;
    pub const info = __root.ot_scene_get_text_info;
    pub const lines = __root.ot_scene_get_text_lines;
    pub const at = __root.ot_scene_get_text_byte_at;
    pub const layout = __root.ot_scene_get_layout;
    pub const @"test" = __root.ot_scene_hit_test;
    pub const excluding = __root.ot_scene_hit_test_excluding;
    pub const stats = __root.ot_scene_get_stats;
    pub const flags = __root.ot_scene_set_debug_flags;
    pub const state = __root.ot_scene_get_cursor_state;
    pub const buffer = __root.ot_scene_frame_copy_buffer;
    pub const split = __root.ot_session_render_split;
    pub const control = __root.ot_session_split_control;
    pub const screen = __root.ot_session_set_screen;
    pub const detached = __root.ot_session_sync_detached;
    pub const create = __root.ot_unicode_create;
    pub const destroy = __root.ot_unicode_destroy;
    pub const get = __root.ot_unicode_get;
    pub const unicode = __root.ot_buffer_draw_unicode;
    pub const write = __root.ot_embedded_terminal_write;
    pub const resize = __root.ot_embedded_terminal_resize;
    pub const command = __root.ot_embedded_terminal_command;
    pub const compose = __root.ot_embedded_terminal_compose;
    pub const key = __root.ot_embedded_terminal_encode_key;
    pub const mouse = __root.ot_embedded_terminal_encode_mouse;
    pub const paste = __root.ot_embedded_terminal_encode_paste;
    pub const responses = __root.ot_embedded_terminal_drain_responses;
    pub const range = __root.ot_edit_buffer_delete_range;
    pub const cursor = __root.ot_edit_buffer_set_cursor;
    pub const width = __root.ot_edit_buffer_set_tab_width;
    pub const history = __root.ot_edit_buffer_history;
    pub const position = __root.ot_edit_buffer_get_position;
    pub const offset = __root.ot_edit_buffer_convert_offset;
    pub const defaults = __root.ot_edit_buffer_set_defaults;
    pub const register = __root.ot_syntax_style_register;
    pub const resolve = __root.ot_syntax_style_resolve;
    pub const count = __root.ot_syntax_style_get_count;
    pub const highlight = __root.ot_edit_buffer_highlight;
    pub const highlights = __root.ot_edit_buffer_get_highlights;
    pub const group_set = __root.ot_context_group_set;
    pub const layer = __root.ot_edit_buffer_set_layer;
    pub const mark = __root.ot_edit_buffer_mark;
    pub const marks = __root.ot_edit_buffer_get_marks;
    pub const append = __root.ot_markdown_append;
    pub const set = __root.ot_markdown_set;
    pub const finish = __root.ot_markdown_finish;
    pub const source = __root.ot_markdown_get_source;
    pub const changes = __root.ot_markdown_read_changes;
    pub const leaf = __root.ot_markdown_read_leaf;
    pub const bind = __root.ot_markdown_bind;
    pub const margin = __root.ot_editor_view_set_scroll_margin;
    pub const color = __root.ot_editor_view_set_tab_color;
    pub const select = __root.ot_editor_view_select;
    pub const placeholder = __root.ot_editor_view_set_placeholder;
    pub const set_edit_event_callback = __root.ot_context_set_edit_event_callback;
    pub const view = __root.ot_scene_set_editor_view;
    pub const inspect = __root.ot_image_inspect;
    pub const decode = __root.ot_image_decode;
    pub const pixels = __root.ot_image_create_pixels;
    pub const clone = __root.ot_image_clone;
    pub const retain = __root.ot_image_retain;
    pub const extract = __root.ot_image_extract;
    pub const extend = __root.ot_image_extend;
    pub const transform = __root.ot_image_transform;
    pub const composite = __root.ot_image_composite;
    pub const png = __root.ot_image_copy_png;
    pub const release = __root.ot_image_pixels_release;
    pub const image = __root.ot_scene_set_image;
    pub const crop = __root.ot_scene_set_crop;
    pub const video = __root.ot_scene_set_video;
    pub const open = __root.ot_video_open;
    pub const play = __root.ot_video_play;
    pub const pause = __root.ot_video_pause;
    pub const seek = __root.ot_video_seek;
    pub const loop = __root.ot_video_set_loop;
    pub const muted = __root.ot_video_set_muted;
    pub const volume = __root.ot_video_set_volume;
    pub const fps = __root.ot_video_set_max_fps;
    pub const @"error" = __root.ot_video_get_error;
    pub const start = __root.ot_audio_start;
    pub const stop = __root.ot_audio_stop;
    pub const load = __root.ot_audio_load;
    pub const voice = __root.ot_audio_stop_voice;
    pub const mix = __root.ot_audio_mix;
    pub const resolution = __root.ot_session_set_image_resolution;
    pub const transport = __root.ot_session_set_kitty_image_transport;
    pub const reply = __root.ot_session_process_kitty_image_reply;
    pub const probe = __root.ot_session_start_kitty_file_probe;
    pub const clear = __root.ot_text_buffer_clear;
    pub const batch = __root.ot_text_buffer_replace_styled_batch;
    pub const method = __root.ot_text_buffer_set_width_method;
    pub const body = __root.ot_buffer_draw_scene_body;
    pub const lease = __root.ot_scene_frame_acquire_buffer_lease;
    pub const commit = __root.ot_scene_frame_commit;
    pub const get_last_error = __root.ot_context_get_last_error;
    pub const drain_diagnostics = __root.ot_context_drain_diagnostics;
    pub const get_link_url = __root.ot_context_get_link_url;
    pub const draw = __root.ot_buffer_draw;
    pub const stack = __root.ot_buffer_stack;
    pub const grid = __root.ot_buffer_draw_grid;
    pub const @"packed" = __root.ot_buffer_draw_packed;
    pub const supersample = __root.ot_buffer_draw_supersample;
    pub const grayscale = __root.ot_buffer_draw_grayscale;
    pub const matrix = __root.ot_buffer_color_matrix;
    pub const renderer = __root.ot_session_attach_renderer;
    pub const env = __root.ot_session_attach_renderer_with_env;
    pub const render = __root.ot_session_render;
    pub const overlay = __root.ot_session_set_debug_overlay;
    pub const id = __root.ot_session_get_link_id;
    pub const validate = __root.ot_buffer_lease_validate;
    pub const size = __root.ot_buffer_lease_get_real_char_size;
    pub const chars = __root.ot_buffer_lease_write_resolved_chars;
    pub const terminal = __root.ot_session_setup_terminal;
    pub const @"suspend" = __root.ot_session_suspend;
    pub const @"resume" = __root.ot_session_resume;
    pub const capabilities = __root.ot_session_get_capabilities;
    pub const clipboard = __root.ot_session_clipboard;
    pub const notification = __root.ot_session_notification;
    pub const pump = __root.ot_session_pump;
    pub const feed = __root.ot_session_input_feed;
    pub const expect = __root.ot_session_input_expect;
    pub const reset = __root.ot_session_input_reset;
    pub const limit = __root.ot_session_get_write_limit;
    pub const output = __root.ot_session_read_output;
    pub const stdout = __root.ot_session_drain_stdout;
    pub const close = __root.ot_session_close;
    pub const exit = __root.ot_session_pump_exit;
    pub const shutdown = __root.ot_clipboard_service_begin_shutdown;
    pub const drain = __root.ot_clipboard_service_drain;
    pub const poll = __root.ot_clipboard_operation_poll;
    pub const length = __root.ot_clipboard_operation_result_mime_length;
    pub const copy = __root.ot_clipboard_operation_result_mime_copy;
    pub const code = __root.ot_clipboard_operation_result_error_code;
};
pub const ot_context = struct_ot_context;
pub const struct_ot_handle = extern struct {
    context_id: u64 align(2) = 0,
    slot: u32 align(2) = 0,
    generation: u32 align(2) = 0,
};
pub const ot_handle = struct_ot_handle;
pub const struct_ot_scene_slider_options = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    orientation: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
    min: f64 align(2) = 0,
    max: f64 align(2) = 0,
    value: f64 align(2) = 0,
    viewport_size: f64 align(2) = 0,
    foreground: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    background: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
};
pub const ot_scene_slider_options = struct_ot_scene_slider_options;
pub const struct_ot_scene_slider_thumb = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    size: f64 align(2) = 0,
    start: f64 align(2) = 0,
};
pub const ot_scene_slider_thumb = struct_ot_scene_slider_thumb;
pub const struct_ot_scene_arrow_options = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    direction: u32 align(2) = 0,
    attributes: u32 align(2) = 0,
    foreground: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    background: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
};
pub const ot_scene_arrow_options = struct_ot_scene_arrow_options;
pub const struct_ot_scene_text_options = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    foreground: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    background: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    attributes: u32 align(2) = 0,
    wrap_mode: u32 align(2) = 0,
    truncate: u32 align(2) = 0,
    first_line_offset: u32 align(2) = 0,
    scroll_x: f64 align(2) = 0,
    scroll_y: f64 align(2) = 0,
    tab_indicator: u32 align(2) = 0,
    tab_color_set: u32 align(2) = 0,
    tab_color: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    text_align: u32 align(2) = 0,
};
pub const ot_scene_text_options = struct_ot_scene_text_options;
pub const struct_ot_scene_text_selection_options = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    operation: u32 align(2) = 0,
    behavior: u32 align(2) = 0,
    anchor_x: i32 align(2) = 0,
    anchor_y: i32 align(2) = 0,
    focus_x: i32 align(2) = 0,
    focus_y: i32 align(2) = 0,
    flags: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
    background: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    foreground: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
};
pub const ot_scene_text_selection_options = struct_ot_scene_text_selection_options;
pub const struct_ot_styled_text_chunk = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    byte_count: u32 align(2) = 0,
    flags: u32 align(2) = 0,
    foreground: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    background: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    attributes: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
    link_offset: u32 align(2) = 0,
    link_byte_count: u32 align(2) = 0,
};
pub const ot_styled_text_chunk = struct_ot_styled_text_chunk;
pub const struct_ot_scene_text_info = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    byte_count: u32 align(2) = 0,
    text_length: u32 align(2) = 0,
    line_count: u32 align(2) = 0,
    virtual_line_count: u32 align(2) = 0,
    width_cols_max: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
};
pub const ot_scene_text_info = struct_ot_scene_text_info;
pub const struct_ot_scene_text_line = extern struct {
    start_cols: u32 align(2) = 0,
    width_cols: u32 align(2) = 0,
    source_line: u32 align(2) = 0,
    wrap_index: u32 align(2) = 0,
};
pub const ot_scene_text_line = struct_ot_scene_text_line;
pub const struct_ot_scene_paint_options = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    z_index: i32 align(2) = 0,
    opacity: f32 align(2) = 0,
    translate_x: f64 align(2) = 0,
    translate_y: f64 align(2) = 0,
    border_sides: u32 align(2) = 0,
    should_fill: u32 align(2) = 0,
    background: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    border_color: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    border_style: u32 align(2) = 0,
    focusable: u32 align(2) = 0,
    focused_border_color: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    reserved: u32 align(2) = 0,
};
pub const ot_scene_paint_options = struct_ot_scene_paint_options;
pub const struct_ot_scene_box_details = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    title_alignment: u32 align(2) = 0,
    bottom_title_alignment: u32 align(2) = 0,
    flags: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
    title_color: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    border_characters: [11]u32 align(2) = @import("std").mem.zeroes([11]u32),
};
pub const ot_scene_box_details = struct_ot_scene_box_details;
pub const struct_ot_scene_style_value = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    unit: u32 align(2) = 0,
    value: f32 align(2) = 0,
};
pub const ot_scene_style_value = struct_ot_scene_style_value;
pub const struct_ot_scene_layout = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    left: f32 align(2) = 0,
    top: f32 align(2) = 0,
    right: f32 align(2) = 0,
    bottom: f32 align(2) = 0,
    width: f32 align(2) = 0,
    height: f32 align(2) = 0,
    screen_x: f64 align(2) = 0,
    screen_y: f64 align(2) = 0,
};
pub const ot_scene_layout = struct_ot_scene_layout;
pub const struct_ot_scene_stats = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    last_frame_time: f64 align(2) = 0,
    average_frame_time: f64 align(2) = 0,
    render_time: f64 align(2) = 0,
    stdout_write_time: f64 align(2) = 0,
    frame_count: u64 align(2) = 0,
    cells_updated: u32 align(2) = 0,
    average_cells_updated: u32 align(2) = 0,
    render_time_valid: u32 align(2) = 0,
    stdout_write_time_valid: u32 align(2) = 0,
    work_frame_id: u64 align(2) = 0,
    candidate_visits: u64 align(2) = 0,
    paint_visits: u64 align(2) = 0,
    view_preparations: u64 align(2) = 0,
    geometry_reads: u64 align(2) = 0,
    yoga_solves: u64 align(2) = 0,
    feedback_operations: u64 align(2) = 0,
    visibility_steps: u64 align(2) = 0,
    viewport_child_refreshes: u64 align(2) = 0,
    overlap_tests: u64 align(2) = 0,
    members_painted: u64 align(2) = 0,
    member_cells: u64 align(2) = 0,
    cells_cleared: u64 align(2) = 0,
    hit_cells_written: u64 align(2) = 0,
    hit_cells_cleared: u64 align(2) = 0,
    hit_cells_compared: u64 align(2) = 0,
    rows_compared: u64 align(2) = 0,
    rows_diffed: u64 align(2) = 0,
    full_path_reasons: u32 align(2) = 0,
    host_requests: u32 align(2) = 0,
    layout_rounds: u32 align(2) = 0,
    damage_rows: u32 align(2) = 0,
};
pub const ot_scene_stats = struct_ot_scene_stats;
pub const struct_ot_scene_cursor_state = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    x: u32 align(2) = 0,
    y: u32 align(2) = 0,
    visible: u32 align(2) = 0,
    style: u32 align(2) = 0,
    blinking: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
    r: f32 align(2) = 0,
    g: f32 align(2) = 0,
    b: f32 align(2) = 0,
    a: f32 align(2) = 0,
};
pub const ot_scene_cursor_state = struct_ot_scene_cursor_state;
pub const struct_ot_scene_hooks = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    flags: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
    generation: u64 align(2) = 0,
    initial_width: f64 align(2) = 0,
    initial_height: f64 align(2) = 0,
};
pub const ot_scene_hooks = struct_ot_scene_hooks;
pub const struct_ot_scene_frame_options = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    background: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    use_mouse: u32 align(2) = 0,
    excluded_hit_num: u32 align(2) = 0,
    max_layout_rounds: u32 align(2) = 0,
    max_host_requests: u32 align(2) = 0,
    preserve_unwritten: u32 align(2) = 0,
};
pub const ot_scene_frame_options = struct_ot_scene_frame_options;
pub const struct_ot_scene_frame_request = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    session: ot_handle = @import("std").mem.zeroes(ot_handle),
    root: ot_handle = @import("std").mem.zeroes(ot_handle),
    node: ot_handle = @import("std").mem.zeroes(ot_handle),
    frame_id: u64 align(2) = 0,
    request_id: u64 align(2) = 0,
    layout_epoch: u64 align(2) = 0,
    hook_generation: u64 align(2) = 0,
    kind: u32 align(2) = 0,
    num: u32 align(2) = 0,
    width: u32 align(2) = 0,
    height: u32 align(2) = 0,
    reserved: [2]u32 align(2) = @import("std").mem.zeroes([2]u32),
};
pub const ot_scene_frame_request = struct_ot_scene_frame_request;
pub const struct_ot_scene_frame_geometry = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    flags: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
    paint: ot_scene_layout = @import("std").mem.zeroes(ot_scene_layout),
    public_layout: ot_scene_layout = @import("std").mem.zeroes(ot_scene_layout),
};
pub const ot_scene_frame_geometry = struct_ot_scene_frame_geometry;
pub const struct_ot_scene_paint_slot = extern struct {
    node: ot_handle align(2) = @import("std").mem.zeroes(ot_handle),
    hook_generation: u64 align(2) = 0,
    num: u32 align(2) = 0,
    hooks: u32 align(2) = 0,
    clip_x: i32 align(2) = 0,
    clip_y: i32 align(2) = 0,
    clip_width: u32 align(2) = 0,
    clip_height: u32 align(2) = 0,
    opacity: f32 align(2) = 0,
    flags: u32 align(2) = 0,
    paint: ot_scene_layout = @import("std").mem.zeroes(ot_scene_layout),
    public_layout: ot_scene_layout = @import("std").mem.zeroes(ot_scene_layout),
};
pub const ot_scene_paint_slot = struct_ot_scene_paint_slot;
pub extern fn ot_scene_set_hooks(?*ot_context, node: [*c]const ot_handle, [*c]const ot_scene_hooks) ot_status;
pub extern fn ot_scene_frame_step_with_geometry(?*ot_context, session: [*c]const ot_handle, previous: [*c]const ot_scene_frame_request, [*c]const ot_scene_frame_options, recording: [*c]const u8, recording_length: u32, out_request: [*c]ot_scene_frame_request, out_geometry: [*c]ot_scene_frame_geometry) ot_status;
pub extern fn ot_scene_frame_get_paint_slots(?*ot_context, session: [*c]const ot_handle, record_request: [*c]const ot_scene_frame_request, out_slots: [*c]ot_scene_paint_slot, capacity: u32, out_count: [*c]u32) ot_status;
pub extern fn ot_scene_frame_cancel(?*ot_context, session: [*c]const ot_handle, frame_id: u64) ot_status;
pub extern fn ot_scene_create_node(?*ot_context, session: [*c]const ot_handle, kind: u32, num: u32, out_node: [*c]ot_handle) ot_status;
pub extern fn ot_scene_destroy_node(?*ot_context, node: [*c]const ot_handle) ot_status;
pub extern fn ot_scene_move_node(?*ot_context, node: [*c]const ot_handle, parent: [*c]const ot_handle, index: u32) ot_status;
pub extern fn ot_scene_clear_children(?*ot_context, node: [*c]const ot_handle) ot_status;
pub const ot_scene_measure_callback = ?*const fn (context_id: u64, slot: u32, generation: u32, width: f32, width_mode: u32, height: f32, height_mode: u32, out_size: [*c]f32) callconv(.c) void;
pub extern fn ot_scene_set_measure(?*ot_context, node: [*c]const ot_handle, ot_scene_measure_callback) ot_status;
pub extern fn ot_scene_has_measure(?*ot_context, node: [*c]const ot_handle, out_enabled: [*c]u32) ot_status;
pub extern fn ot_scene_reaches_hooks(?*ot_context, node: [*c]const ot_handle, out_reached: [*c]u32) ot_status;
pub extern fn ot_scene_painted(?*ot_context, node: [*c]const ot_handle, out_painted: [*c]u32) ot_status;
pub extern fn ot_scene_mark_dirty(?*ot_context, node: [*c]const ot_handle) ot_status;
pub extern fn ot_scene_set_style(?*ot_context, node: [*c]const ot_handle, group: u32, kind: u32, edge: u32, unit: u32, value: f32, flags: u32) ot_status;
pub extern fn ot_scene_get_style(?*ot_context, node: [*c]const ot_handle, group: u32, kind: u32, edge: u32, out_value: [*c]ot_scene_style_value) ot_status;
pub extern fn ot_scene_set_paint(?*ot_context, node: [*c]const ot_handle, [*c]const ot_scene_paint_options) ot_status;
pub const struct_ot_scene_property_update = extern struct {
    node: ot_handle align(2) = @import("std").mem.zeroes(ot_handle),
    fields: u32 align(2) = 0,
    size_bytes: u32 align(2) = 0,
};
pub const ot_scene_property_update = struct_ot_scene_property_update;
pub const struct_ot_scene_style_property = extern struct {
    group: u8 align(2) = 0,
    kind: u8 align(2) = 0,
    edge: u8 align(2) = 0,
    unit: u8 align(2) = 0,
    flags: u32 align(2) = 0,
    value: f32 align(2) = 0,
    reserved: u32 align(2) = 0,
};
pub const ot_scene_style_property = struct_ot_scene_style_property;
pub extern fn ot_scene_flush(?*ot_context, updates: [*c]const u8, byte_count: u32, out_applied: [*c]u32) ot_status;
pub extern fn ot_scene_set_surface(?*ot_context, node: [*c]const ot_handle, buffer: [*c]const ot_handle) ot_status;
pub extern fn ot_scene_set_box_details(?*ot_context, node: [*c]const ot_handle, [*c]const ot_scene_box_details, title: [*c]const u8, title_bytes: u32, bottom_title: [*c]const u8, bottom_title_bytes: u32) ot_status;
pub extern fn ot_scene_set_viewport(?*ot_context, node: [*c]const ot_handle, viewport: [*c]const ot_handle) ot_status;
pub const struct_ot_scene_scroll_bar_options = extern struct {
    policy: u32 align(2) = 0,
    placement: u32 align(2) = 0,
    thickness: u32 align(2) = 0,
    gap: u32 align(2) = 0,
    arrows: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
    track_foreground: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    track_background: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
};
pub const ot_scene_scroll_bar_options = struct_ot_scene_scroll_bar_options;
pub const struct_ot_scene_scroll_options = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    axes: u32 align(2) = 0,
    follow: u32 align(2) = 0,
    culling: u32 align(2) = 0,
    fills: u32 align(2) = 0,
    padding: [4]f32 align(2) = @import("std").mem.zeroes([4]f32),
    wrapper_background: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    viewport_background: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    content_background: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    bars: [2]ot_scene_scroll_bar_options = @import("std").mem.zeroes([2]ot_scene_scroll_bar_options),
};
pub const ot_scene_scroll_options = struct_ot_scene_scroll_options;
pub const struct_ot_scene_scroll_bar_state = extern struct {
    visible: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
    track: [4]f64 align(2) = @import("std").mem.zeroes([4]f64),
    start_arrow: [4]f64 align(2) = @import("std").mem.zeroes([4]f64),
    end_arrow: [4]f64 align(2) = @import("std").mem.zeroes([4]f64),
    thumb_start: f64 align(2) = 0,
    thumb_size: f64 align(2) = 0,
};
pub const ot_scene_scroll_bar_state = struct_ot_scene_scroll_bar_state;
pub const struct_ot_scene_scroll_state = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    stuck: u32 align(2) = 0,
    changes: u32 align(2) = 0,
    generation: u64 align(2) = 0,
    offset: [2]f64 align(2) = @import("std").mem.zeroes([2]f64),
    max: [2]f64 align(2) = @import("std").mem.zeroes([2]f64),
    content: [4]f64 align(2) = @import("std").mem.zeroes([4]f64),
    viewport: [4]f64 align(2) = @import("std").mem.zeroes([4]f64),
    bars: [2]ot_scene_scroll_bar_state = @import("std").mem.zeroes([2]ot_scene_scroll_bar_state),
};
pub const ot_scene_scroll_state = struct_ot_scene_scroll_state;
pub extern fn ot_scene_set_scroll(?*ot_context, node: [*c]const ot_handle, [*c]const ot_scene_scroll_options) ot_status;
pub extern fn ot_scene_set_scroll_arrow(?*ot_context, node: [*c]const ot_handle, axis: u32, end: u32, [*c]const ot_scene_arrow_options, text: [*c]const u8, byte_count: u32) ot_status;
pub extern fn ot_scene_scroll_to(?*ot_context, node: [*c]const ot_handle, x: f64, y: f64, flags: u32, out_state: [*c]ot_scene_scroll_state) ot_status;
pub extern fn ot_scene_scroll_request(?*ot_context, node: [*c]const ot_handle, kind: u32, target: [*c]const ot_handle, @"align": u32, inset: u32, out_state: [*c]ot_scene_scroll_state) ot_status;
pub extern fn ot_scene_get_scroll(?*ot_context, node: [*c]const ot_handle, out_state: [*c]ot_scene_scroll_state) ot_status;
pub extern fn ot_scene_set_focus(?*ot_context, node: [*c]const ot_handle, focused: u32) ot_status;
pub extern fn ot_scene_set_slider(?*ot_context, node: [*c]const ot_handle, [*c]const ot_scene_slider_options) ot_status;
pub extern fn ot_scene_set_arrow(?*ot_context, node: [*c]const ot_handle, [*c]const ot_scene_arrow_options, text: [*c]const u8, byte_count: u32) ot_status;
pub extern fn ot_scene_get_slider_thumb(?*ot_context, node: [*c]const ot_handle, out_thumb: [*c]ot_scene_slider_thumb) ot_status;
pub extern fn ot_scene_set_text(?*ot_context, node: [*c]const ot_handle, bytes: [*c]const u8, byte_count: u32) ot_status;
pub extern fn ot_scene_set_styled_text(?*ot_context, node: [*c]const ot_handle, bytes: [*c]const u8, byte_count: u32, chunks: [*c]const ot_styled_text_chunk, chunk_count: u32, urls: [*c]const u8, url_byte_count: u32) ot_status;
pub extern fn ot_scene_set_text_options(?*ot_context, node: [*c]const ot_handle, [*c]const ot_scene_text_options) ot_status;
pub extern fn ot_scene_set_text_selection(?*ot_context, node: [*c]const ot_handle, [*c]const ot_scene_text_selection_options, out_changed: [*c]u32) ot_status;
pub extern fn ot_scene_get_text_selection(?*ot_context, node: [*c]const ot_handle, out_packed: [*c]u64) ot_status;
pub extern fn ot_scene_get_selected_text(?*ot_context, node: [*c]const ot_handle, bytes: [*c]u8, capacity: u32, out_count: [*c]u32) ot_status;
pub extern fn ot_scene_get_text(?*ot_context, node: [*c]const ot_handle, bytes: [*c]u8, capacity: u32, out_count: [*c]u32) ot_status;
pub extern fn ot_scene_get_text_info(?*ot_context, node: [*c]const ot_handle, out_info: [*c]ot_scene_text_info) ot_status;
pub extern fn ot_scene_get_text_lines(?*ot_context, node: [*c]const ot_handle, first_line: u32, lines: [*c]ot_scene_text_line, capacity: u32, out_count: [*c]u32) ot_status;
pub extern fn ot_scene_get_text_byte_at(?*ot_context, node: [*c]const ot_handle, x: i32, y: i32, out_byte: [*c]u32) ot_status;
pub extern fn ot_scene_get_layout(?*ot_context, node: [*c]const ot_handle, observation: u32, out_layout: [*c]ot_scene_layout) ot_status;
pub extern fn ot_scene_paint(?*ot_context, session: [*c]const ot_handle, background: [*c]const u16, use_mouse: u32, excluded_hit_num: u32, out_frame: [*c]ot_scene_frame_request) ot_status;
pub extern fn ot_scene_hit_test(?*ot_context, session: [*c]const ot_handle, x: i32, y: i32, out_num: [*c]u32) ot_status;
pub extern fn ot_scene_hit_test_excluding(?*ot_context, session: [*c]const ot_handle, x: i32, y: i32, excluded_num: u32, out_num: [*c]u32) ot_status;
pub extern fn ot_scene_get_stats(?*ot_context, session: [*c]const ot_handle, out_stats: [*c]ot_scene_stats) ot_status;
pub extern fn ot_scene_set_debug_flags(?*ot_context, session: [*c]const ot_handle, flags: u32) ot_status;
pub extern fn ot_scene_get_cursor_state(?*ot_context, session: [*c]const ot_handle, out_state: [*c]ot_scene_cursor_state) ot_status;
pub const struct_ot_session_options = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    chunk_size: u32 align(2) = 0,
    span_capacity: u32 align(2) = 0,
    max_bytes: u64 align(2) = 0,
    control_capacity: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
};
pub const ot_session_options = struct_ot_session_options;
pub const struct_ot_output_ticket = extern struct {
    session: ot_handle align(2) = @import("std").mem.zeroes(ot_handle),
    request_id: u64 align(2) = 0,
    byte_count: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
};
pub const ot_output_ticket = struct_ot_output_ticket;
pub const struct_ot_session_renderer_options = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    width: u32 align(2) = 0,
    height: u32 align(2) = 0,
    remote: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
};
pub const ot_session_renderer_options = struct_ot_session_renderer_options;
pub const struct_ot_session_renderer_env_options = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    width: u32 align(2) = 0,
    height: u32 align(2) = 0,
    remote_mode: u32 align(2) = 0,
    entry_count: u32 align(2) = 0,
    byte_count: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
};
pub const ot_session_renderer_env_options = struct_ot_session_renderer_env_options;
pub const struct_ot_split_snapshot = extern struct {
    buffer: ot_handle align(2) = @import("std").mem.zeroes(ot_handle),
    row_columns: u32 align(2) = 0,
    flags: u32 align(2) = 0,
};
pub const ot_split_snapshot = struct_ot_split_snapshot;
pub const struct_ot_split_control = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    command: u32 align(2) = 0,
    arguments: [6]u32 align(2) = @import("std").mem.zeroes([6]u32),
};
pub const ot_split_control = struct_ot_split_control;
pub extern fn ot_scene_frame_copy_buffer(?*ot_context, session: [*c]const ot_handle, [*c]const ot_scene_frame_request, target: [*c]const ot_handle) ot_status;
pub extern fn ot_scene_measure_layout(?*ot_context, session: [*c]const ot_handle, root: [*c]const ot_handle) ot_status;
pub extern fn ot_session_render_split(?*ot_context, session: [*c]const ot_handle, [*c]const ot_scene_frame_request, [*c]const ot_split_snapshot, count: u32, pinned_render_offset: u32, force: u32, out_status: [*c]u32) ot_status;
pub extern fn ot_session_split_control(?*ot_context, session: [*c]const ot_handle, [*c]const ot_split_control, out_offset: [*c]u32) ot_status;
pub extern fn ot_session_set_screen(?*ot_context, session: [*c]const ot_handle, alternate: u32, width: u32, height: u32, trailing_output: [*c]const u8, byte_count: u32) ot_status;
pub extern fn ot_session_sync_detached(?*ot_context, session: [*c]const ot_handle, parent: [*c]const ot_handle) ot_status;
pub const struct_ot_session_renderer_state = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    width: u32 align(2) = 0,
    height: u32 align(2) = 0,
    frame_count: u64 align(2) = 0,
    frame_pending: u32 align(2) = 0,
    image_uploads_pending: u32 align(2) = 0,
    dropped_frames: u32 align(2) = 0,
    dropped_frame_bytes: u32 align(2) = 0,
};
pub const ot_session_renderer_state = struct_ot_session_renderer_state;
pub const struct_ot_buffer_options = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    width: u32 align(2) = 0,
    height: u32 align(2) = 0,
    width_method: u32 align(2) = 0,
    flags: u32 align(2) = 0,
};
pub const ot_buffer_options = struct_ot_buffer_options;
pub const struct_ot_unicode_char = extern struct {
    width: u32 align(2) = 0,
    character: u32 align(2) = 0,
};
pub const ot_unicode_char = struct_ot_unicode_char;
pub extern fn ot_unicode_create(?*ot_context, bytes: [*c]const u8, byte_count: u32, width_method: u32, out_unicode: [*c]ot_handle) ot_status;
pub extern fn ot_unicode_destroy(?*ot_context, unicode: [*c]const ot_handle) ot_status;
pub extern fn ot_unicode_get(?*ot_context, unicode: [*c]const ot_handle, characters: [*c]ot_unicode_char, capacity: u32, out_count: [*c]u32) ot_status;
pub extern fn ot_buffer_draw_unicode(?*ot_context, target: [*c]const ot_handle, frame: [*c]const ot_scene_frame_request, unicode: [*c]const ot_handle, index: u32, x: i32, y: i32, foreground: [*c]const u16, background: [*c]const u16, attributes: u32) ot_status;
pub const struct_ot_embedded_terminal_options = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    cols: u32 align(2) = 0,
    rows: u32 align(2) = 0,
    max_scrollback: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
};
pub const ot_embedded_terminal_options = struct_ot_embedded_terminal_options;
pub const struct_ot_embedded_terminal_cursor = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    x: u32 align(2) = 0,
    y: u32 align(2) = 0,
    has_value: u32 align(2) = 0,
    visible: u32 align(2) = 0,
    blinking: u32 align(2) = 0,
    wide_tail: u32 align(2) = 0,
    style: u32 align(2) = 0,
    color_has_value: u32 align(2) = 0,
    color_r: u32 align(2) = 0,
    color_g: u32 align(2) = 0,
    color_b: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
};
pub const ot_embedded_terminal_cursor = struct_ot_embedded_terminal_cursor;
pub const struct_ot_embedded_terminal_scrollbar = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    offset: u32 align(2) = 0,
    total: u32 align(2) = 0,
    visible: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
};
pub const ot_embedded_terminal_scrollbar = struct_ot_embedded_terminal_scrollbar;
pub const struct_ot_embedded_terminal_key = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    action: u32 align(2) = 0,
    composing: u32 align(2) = 0,
    mods: u32 align(2) = 0,
    consumed_mods: u32 align(2) = 0,
    unshifted_codepoint: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
};
pub const ot_embedded_terminal_key = struct_ot_embedded_terminal_key;
pub const struct_ot_embedded_terminal_mouse = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    action: u32 align(2) = 0,
    button: i32 align(2) = 0,
    mods: u32 align(2) = 0,
    any_button_pressed: u32 align(2) = 0,
    x: f32 align(2) = 0,
    y: f32 align(2) = 0,
};
pub const ot_embedded_terminal_mouse = struct_ot_embedded_terminal_mouse;
pub extern fn ot_embedded_terminal_create(?*ot_context, [*c]const ot_embedded_terminal_options, out_terminal: [*c]ot_handle) ot_status;
pub extern fn ot_embedded_terminal_destroy(?*ot_context, terminal: [*c]const ot_handle) ot_status;
pub extern fn ot_embedded_terminal_write(?*ot_context, terminal: [*c]const ot_handle, bytes: [*c]const u8, byte_count: u32) ot_status;
pub extern fn ot_embedded_terminal_resize(?*ot_context, terminal: [*c]const ot_handle, cols: u32, rows: u32) ot_status;
pub extern fn ot_embedded_terminal_command(?*ot_context, terminal: [*c]const ot_handle, command: u32, argument: i32) ot_status;
pub extern fn ot_embedded_terminal_set_selection(?*ot_context, terminal: [*c]const ot_handle, start_x: u32, start_y: u32, end_x: u32, end_y: u32) ot_status;
pub extern fn ot_embedded_terminal_get_selected_text(?*ot_context, terminal: [*c]const ot_handle, bytes: [*c]u8, capacity: u32, out_count: [*c]u32) ot_status;
pub extern fn ot_embedded_terminal_compose(?*ot_context, terminal: [*c]const ot_handle, target: [*c]const ot_handle, frame: [*c]const ot_scene_frame_request, x: i32, y: i32) ot_status;
pub extern fn ot_embedded_terminal_cursor_get(?*ot_context, terminal: [*c]const ot_handle, out_cursor: [*c]ot_embedded_terminal_cursor) ot_status;
pub extern fn ot_embedded_terminal_scrollbar_get(?*ot_context, terminal: [*c]const ot_handle, out_scrollbar: [*c]ot_embedded_terminal_scrollbar) ot_status;
pub extern fn ot_embedded_terminal_encode_key(?*ot_context, terminal: [*c]const ot_handle, [*c]const ot_embedded_terminal_key, key: [*c]const u8, key_count: u32, text: [*c]const u8, text_count: u32, bytes: [*c]u8, capacity: u32, out_count: [*c]u32) ot_status;
pub extern fn ot_embedded_terminal_encode_mouse(?*ot_context, terminal: [*c]const ot_handle, [*c]const ot_embedded_terminal_mouse, bytes: [*c]u8, capacity: u32, out_count: [*c]u32) ot_status;
pub extern fn ot_embedded_terminal_encode_paste(?*ot_context, terminal: [*c]const ot_handle, input: [*c]const u8, input_count: u32, bytes: [*c]u8, capacity: u32, out_count: [*c]u32) ot_status;
pub extern fn ot_embedded_terminal_encode_focus(?*ot_context, terminal: [*c]const ot_handle, focused: u32, bytes: [*c]u8, capacity: u32, out_count: [*c]u32) ot_status;
pub extern fn ot_embedded_terminal_drain_responses(?*ot_context, terminal: [*c]const ot_handle, bytes: [*c]u8, capacity: u32, out_count: [*c]u32) ot_status;
pub const struct_ot_edit_buffer_options = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    width_method: u32 align(2) = 0,
    flags: u32 align(2) = 0,
};
pub const ot_edit_buffer_options = struct_ot_edit_buffer_options;
pub const struct_ot_edit_buffer_info = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    content_epoch: u64 align(2) = 0,
    byte_count: u32 align(2) = 0,
    line_count: u32 align(2) = 0,
    cursor_row: u32 align(2) = 0,
    cursor_col: u32 align(2) = 0,
    cursor_offset: u32 align(2) = 0,
    can_undo: u32 align(2) = 0,
    can_redo: u32 align(2) = 0,
    tab_width: u32 align(2) = 0,
};
pub const ot_edit_buffer_info = struct_ot_edit_buffer_info;
pub const struct_ot_scene_editor_options = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    show_cursor: u32 align(2) = 0,
    style: u32 align(2) = 0,
    blinking: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
    color: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    mouse_pointer: u32 align(2) = 0,
    reserved2: u32 align(2) = 0,
};
pub const ot_scene_editor_options = struct_ot_scene_editor_options;
pub extern fn ot_edit_buffer_create(?*ot_context, [*c]const ot_edit_buffer_options, out_edit_buffer: [*c]ot_handle) ot_status;
pub extern fn ot_edit_buffer_destroy(?*ot_context, edit_buffer: [*c]const ot_handle) ot_status;
pub extern fn ot_editor_view_create(?*ot_context, edit_buffer: [*c]const ot_handle, width: u32, height: u32, out_view: [*c]ot_handle) ot_status;
pub extern fn ot_editor_view_destroy(?*ot_context, view: [*c]const ot_handle) ot_status;
pub extern fn ot_syntax_style_create(?*ot_context, out_style: [*c]ot_handle) ot_status;
pub extern fn ot_syntax_style_destroy(?*ot_context, style: [*c]const ot_handle) ot_status;
pub extern fn ot_edit_buffer_set_syntax_style(?*ot_context, edit_buffer: [*c]const ot_handle, style: [*c]const ot_handle) ot_status;
pub extern fn ot_edit_buffer_set_text(?*ot_context, edit_buffer: [*c]const ot_handle, bytes: [*c]const u8, byte_count: u32, preserve_history: u32) ot_status;
pub extern fn ot_edit_buffer_insert_text(?*ot_context, edit_buffer: [*c]const ot_handle, bytes: [*c]const u8, byte_count: u32) ot_status;
pub extern fn ot_edit_buffer_delete_range(?*ot_context, edit_buffer: [*c]const ot_handle, start_row: u32, start_col: u32, end_row: u32, end_col: u32) ot_status;
pub extern fn ot_edit_buffer_set_cursor(?*ot_context, edit_buffer: [*c]const ot_handle, row: u32, col: u32) ot_status;
pub extern fn ot_edit_buffer_get_text(?*ot_context, edit_buffer: [*c]const ot_handle, bytes: [*c]u8, capacity: u32, out_count: [*c]u32) ot_status;
pub extern fn ot_edit_buffer_get_info(?*ot_context, edit_buffer: [*c]const ot_handle, out_info: [*c]ot_edit_buffer_info) ot_status;
pub extern fn ot_edit_buffer_set_tab_width(?*ot_context, edit_buffer: [*c]const ot_handle, width: u32) ot_status;
pub extern fn ot_edit_buffer_command(?*ot_context, [*c]const ot_handle, command: u32, argument: u32) ot_status;
pub extern fn ot_edit_buffer_history(?*ot_context, [*c]const ot_handle, redo: u32, bytes: [*c]u8, capacity: u32, out_count: [*c]u32) ot_status;
pub const struct_ot_edit_position = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    valid: u32 align(2) = 0,
    row: u32 align(2) = 0,
    col: u32 align(2) = 0,
    offset: u32 align(2) = 0,
};
pub const ot_edit_position = struct_ot_edit_position;
pub extern fn ot_edit_buffer_get_position(?*ot_context, [*c]const ot_handle, query: u32, a: u32, b: u32, out_position: [*c]ot_edit_position) ot_status;
pub extern fn ot_edit_buffer_get_range(?*ot_context, [*c]const ot_handle, by_coords: u32, start_row: u32, start_col: u32, end_row: u32, end_col: u32, bytes: [*c]u8, capacity: u32, out_count: [*c]u32) ot_status;
pub extern fn ot_edit_buffer_convert_offset(?*ot_context, edit_buffer: [*c]const ot_handle, conversion: u32, value: u32, out_value: [*c]u32) ot_status;
pub extern fn ot_edit_buffer_measure_text(?*ot_context, edit_buffer: [*c]const ot_handle, bytes: [*c]const u8, byte_count: u32, out_width: [*c]u32) ot_status;
pub extern fn ot_edit_measure_text(?*ot_context, bytes: [*c]const u8, byte_count: u32, width_method: u32, tab_width: u32, out_width: [*c]u32) ot_status;
pub const struct_ot_editor_style = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    flags: u32 align(2) = 0,
    attributes: u32 align(2) = 0,
    foreground: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    background: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
};
pub const ot_editor_style = struct_ot_editor_style;
pub extern fn ot_edit_buffer_set_defaults(?*ot_context, [*c]const ot_handle, mask: u32, [*c]const ot_editor_style) ot_status;
pub extern fn ot_syntax_style_register(?*ot_context, [*c]const ot_handle, name: [*c]const u8, byte_count: u32, [*c]const ot_editor_style, out_id: [*c]u32) ot_status;
pub extern fn ot_syntax_style_resolve(?*ot_context, [*c]const ot_handle, name: [*c]const u8, byte_count: u32, out_id: [*c]u32) ot_status;
pub extern fn ot_syntax_style_get_count(?*ot_context, [*c]const ot_handle, out_count: [*c]u32) ot_status;
pub const struct_ot_edit_highlight = extern struct {
    start: u32 align(2) = 0,
    end: u32 align(2) = 0,
    style_id: u32 align(2) = 0,
    priority: u32 align(2) = 0,
    ref: u32 align(2) = 0,
};
pub const ot_edit_highlight = struct_ot_edit_highlight;
pub extern fn ot_edit_buffer_highlight(?*ot_context, [*c]const ot_handle, operation: u32, argument: u32, highlight: [*c]const ot_edit_highlight) ot_status;
pub extern fn ot_edit_buffer_get_highlights(?*ot_context, [*c]const ot_handle, line: u32, highlights: [*c]ot_edit_highlight, capacity: u32, out_count: [*c]u32) ot_status;
pub extern fn ot_context_group_set(?*ot_context, names: [*c]const u8, name_byte_count: u32, name_end_bytes: [*c]const u32, name_count: u32, out_group_set: [*c]u32) ot_status;
pub const struct_ot_highlight_run = extern struct {
    start_byte: u32 align(2) = 0,
    end_byte: u32 align(2) = 0,
    group_set: u32 align(2) = 0,
};
pub const ot_highlight_run = struct_ot_highlight_run;
pub extern fn ot_edit_buffer_set_layer(?*ot_context, [*c]const ot_handle, layer_id: u32, start_byte: u32, end_byte: u32, runs: [*c]const ot_highlight_run, run_count: u32) ot_status;
pub const struct_ot_edit_mark = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    id: u32 align(2) = 0,
    kind: u32 align(2) = 0,
    flags: u32 align(2) = 0,
    style: u32 align(2) = 0,
    value: ot_editor_style = @import("std").mem.zeroes(ot_editor_style),
    priority: u32 align(2) = 0,
    start: u32 align(2) = 0,
    end: u32 align(2) = 0,
    start_byte: u32 align(2) = 0,
    end_byte: u32 align(2) = 0,
};
pub const ot_edit_mark = struct_ot_edit_mark;
pub extern fn ot_edit_buffer_mark(?*ot_context, [*c]const ot_handle, operation: u32, mark: [*c]const ot_edit_mark, out_id: [*c]u32) ot_status;
pub extern fn ot_edit_buffer_get_marks(?*ot_context, [*c]const ot_handle, id: u32, kind: u32, marks: [*c]ot_edit_mark, capacity: u32, out_count: [*c]u32) ot_status;
pub const struct_ot_markdown_options = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    flags: u32 align(2) = 0,
    source_byte_limit: u32 align(2) = 0,
    syntax_style: ot_handle = @import("std").mem.zeroes(ot_handle),
    hook_filter_byte_count: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
    hook_filter: [256]u8 align(2) = @import("std").mem.zeroes([256]u8),
};
pub const ot_markdown_options = struct_ot_markdown_options;
pub const struct_ot_markdown_result = extern struct {
    changed_block_count: u32 align(2) = 0,
    committed_top_level_count: u32 align(2) = 0,
    removed_from_index: u32 align(2) = 0,
};
pub const ot_markdown_result = struct_ot_markdown_result;
pub extern fn ot_markdown_create(?*ot_context, [*c]const ot_markdown_options, out_doc: [*c]ot_handle) ot_status;
pub extern fn ot_markdown_destroy(?*ot_context, doc: [*c]const ot_handle) ot_status;
pub extern fn ot_markdown_set_options(?*ot_context, doc: [*c]const ot_handle, [*c]const ot_markdown_options, out: [*c]ot_markdown_result) ot_status;
pub extern fn ot_markdown_append(?*ot_context, doc: [*c]const ot_handle, bytes: [*c]const u8, byte_count: u32, out: [*c]ot_markdown_result) ot_status;
pub extern fn ot_markdown_set(?*ot_context, doc: [*c]const ot_handle, bytes: [*c]const u8, byte_count: u32, out: [*c]ot_markdown_result) ot_status;
pub extern fn ot_markdown_finish(?*ot_context, doc: [*c]const ot_handle, out: [*c]ot_markdown_result) ot_status;
pub extern fn ot_markdown_get_source(?*ot_context, doc: [*c]const ot_handle, out_bytes: [*c][*c]const u8, out_byte_count: [*c]u32) ot_status;
pub const struct_ot_markdown_block = extern struct {
    index: u32 align(2) = 0,
    parent_index: u32 align(2) = 0,
    kind: u16 align(2) = 0,
    flags: u16 align(2) = 0,
    source_start_byte: u32 align(2) = 0,
    source_end_byte: u32 align(2) = 0,
    info_start_byte: u32 align(2) = 0,
    info_end_byte: u32 align(2) = 0,
    number: u32 align(2) = 0,
};
pub const ot_markdown_block = struct_ot_markdown_block;
pub extern fn ot_markdown_read_changes(?*ot_context, doc: [*c]const ot_handle, blocks: [*c]ot_markdown_block, block_capacity: u32, out_block_count: [*c]u32) ot_status;
pub extern fn ot_markdown_read_source(?*ot_context, doc: [*c]const ot_handle, block_index: u32, bytes: [*c]u8, byte_capacity: u32, out_byte_count: [*c]u32) ot_status;
pub extern fn ot_markdown_read_leaf(?*ot_context, doc: [*c]const ot_handle, block_index: u32, bytes: [*c]u8, byte_capacity: u32, out_byte_count: [*c]u32, chunks: [*c]ot_styled_text_chunk, spans: [*c]u32, chunk_capacity: u32, out_chunk_count: [*c]u32, urls: [*c]u8, url_byte_capacity: u32, out_url_byte_count: [*c]u32) ot_status;
pub extern fn ot_markdown_bind(?*ot_context, doc: [*c]const ot_handle, block_index: u32, text_node: [*c]const ot_handle) ot_status;
pub const struct_ot_editor_viewport = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    x: u32 align(2) = 0,
    y: u32 align(2) = 0,
    width: u32 align(2) = 0,
    height: u32 align(2) = 0,
};
pub const ot_editor_viewport = struct_ot_editor_viewport;
pub extern fn ot_editor_view_set_viewport(?*ot_context, [*c]const ot_handle, [*c]const ot_editor_viewport, size_only: u32, move_cursor: u32) ot_status;
pub extern fn ot_editor_view_get_viewport(?*ot_context, [*c]const ot_handle, out_viewport: [*c]ot_editor_viewport) ot_status;
pub extern fn ot_editor_view_set_scroll_margin(?*ot_context, [*c]const ot_handle, margin: f32) ot_status;
pub extern fn ot_editor_view_command(?*ot_context, [*c]const ot_handle, command: u32, argument: u32) ot_status;
pub extern fn ot_editor_view_replace_selection(?*ot_context, [*c]const ot_handle, bytes: [*c]const u8, byte_count: u32, out_steps: [*c]u32) ot_status;
pub extern fn ot_editor_view_set_tab_color(?*ot_context, [*c]const ot_handle, color: [*c]const u16) ot_status;
pub const struct_ot_editor_selection = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    operation: u32 align(2) = 0,
    behavior: u32 align(2) = 0,
    start: u32 align(2) = 0,
    end: u32 align(2) = 0,
    anchor_x: i32 align(2) = 0,
    anchor_y: i32 align(2) = 0,
    focus_x: i32 align(2) = 0,
    focus_y: i32 align(2) = 0,
    update_cursor: u32 align(2) = 0,
    follow_cursor: u32 align(2) = 0,
    flags: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
    foreground: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    background: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
};
pub const ot_editor_selection = struct_ot_editor_selection;
pub extern fn ot_editor_view_select(?*ot_context, [*c]const ot_handle, [*c]const ot_editor_selection, out_changed: [*c]u32) ot_status;
pub const struct_ot_editor_view_info = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    virtual_line_count: u32 align(2) = 0,
    total_virtual_line_count: u32 align(2) = 0,
    selection_present: u32 align(2) = 0,
    selection_start: u32 align(2) = 0,
    selection_end: u32 align(2) = 0,
    selection_occupancy: u32 align(2) = 0,
};
pub const ot_editor_view_info = struct_ot_editor_view_info;
pub extern fn ot_editor_view_get_info(?*ot_context, [*c]const ot_handle, follow_cursor: u32, out_info: [*c]ot_editor_view_info) ot_status;
pub extern fn ot_editor_view_get_selection(?*ot_context, [*c]const ot_handle, out_info: [*c]ot_editor_view_info) ot_status;
pub extern fn ot_editor_view_get_selected_text(?*ot_context, [*c]const ot_handle, bytes: [*c]u8, capacity: u32, out_count: [*c]u32) ot_status;
pub const struct_ot_editor_position = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    visual_row: u32 align(2) = 0,
    visual_col: u32 align(2) = 0,
    logical_row: u32 align(2) = 0,
    logical_col: u32 align(2) = 0,
    offset: u32 align(2) = 0,
};
pub const ot_editor_position = struct_ot_editor_position;
pub extern fn ot_editor_view_get_position(?*ot_context, [*c]const ot_handle, query: u32, out_position: [*c]ot_editor_position) ot_status;
pub const struct_ot_editor_measure = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    line_count: u32 align(2) = 0,
    width_cols_max: u32 align(2) = 0,
};
pub const ot_editor_measure = struct_ot_editor_measure;
pub extern fn ot_editor_view_get_lines(?*ot_context, [*c]const ot_handle, logical: u32, lines: [*c]ot_scene_text_line, capacity: u32, out_info: [*c]ot_editor_measure) ot_status;
pub extern fn ot_editor_view_measure(?*ot_context, [*c]const ot_handle, width: u32, height: u32, out_info: [*c]ot_editor_measure) ot_status;
pub extern fn ot_editor_view_set_placeholder(?*ot_context, [*c]const ot_handle, bytes: [*c]const u8, byte_count: u32, chunks: [*c]const ot_styled_text_chunk, chunk_count: u32) ot_status;
pub const ot_edit_event_callback = ?*const fn (context_id: u64, slot: u32, generation: u32, event: u32) callconv(.c) void;
pub extern fn ot_context_set_edit_event_callback(?*ot_context, ot_edit_event_callback) ot_status;
pub extern fn ot_scene_set_editor_view(?*ot_context, node: [*c]const ot_handle, view: [*c]const ot_handle) ot_status;
pub extern fn ot_scene_set_editor_options(?*ot_context, node: [*c]const ot_handle, [*c]const ot_scene_editor_options) ot_status;
pub extern fn ot_image_destroy(?*ot_context, image: [*c]const ot_handle) ot_status;
pub const struct_ot_image_info = extern struct {
    width: u32 align(2) = 0,
    height: u32 align(2) = 0,
    source_width: u32 align(2) = 0,
    source_height: u32 align(2) = 0,
    format: u32 align(2) = 0,
    color_status: u32 align(2) = 0,
    orientation: u32 align(2) = 0,
    has_alpha: u32 align(2) = 0,
};
pub const ot_image_info = struct_ot_image_info;
pub extern fn ot_image_inspect(?*ot_context, bytes: [*c]const u8, byte_count: u64, out_info: [*c]ot_image_info) ot_status;
pub extern fn ot_image_decode(?*ot_context, bytes: [*c]const u8, byte_count: u64, out_image: [*c]ot_handle) ot_status;
pub extern fn ot_image_create_pixels(?*ot_context, pixels: [*c]const u8, byte_count: u64, width: u32, height: u32, stride: u32, format: u32, alpha: u32, out_image: [*c]ot_handle) ot_status;
pub extern fn ot_image_update_pixels(?*ot_context, image: [*c]const ot_handle, pixels: [*c]const u8, byte_count: u64, stride: u32, format: u32, alpha: u32) ot_status;
pub extern fn ot_image_clone(destination: ?*ot_context, source: ?*ot_context, image: [*c]const ot_handle, out_image: [*c]ot_handle) ot_status;
pub extern fn ot_image_retain(?*ot_context, image: [*c]const ot_handle, out_image: [*c]ot_handle) ot_status;
pub extern fn ot_image_get_info(?*ot_context, image: [*c]const ot_handle, out_info: [*c]ot_image_info) ot_status;
pub extern fn ot_image_resize(?*ot_context, image: [*c]const ot_handle, width: u32, height: u32, filter: u32, out_image: [*c]ot_handle) ot_status;
pub extern fn ot_image_extract(?*ot_context, image: [*c]const ot_handle, left: u32, top: u32, width: u32, height: u32, out_image: [*c]ot_handle) ot_status;
pub extern fn ot_image_extend(?*ot_context, image: [*c]const ot_handle, top: u32, right: u32, bottom: u32, left: u32, background_rgba: [*c]const u8, out_image: [*c]ot_handle) ot_status;
pub extern fn ot_image_transform(?*ot_context, image: [*c]const ot_handle, operation: u32, out_image: [*c]ot_handle) ot_status;
pub extern fn ot_image_composite(?*ot_context, base: [*c]const ot_handle, overlay: [*c]const ot_handle, left: i32, top: i32, blend: u32, opacity: u8, out_image: [*c]ot_handle) ot_status;
pub extern fn ot_image_copy_pixels(?*ot_context, image: [*c]const ot_handle, destination: [*c]u8, byte_count: u64, stride: u32, format: u32) ot_status;
pub extern fn ot_image_copy_png(?*ot_context, image: [*c]const ot_handle, destination: [*c]u8, capacity: u64, out_byte_count: [*c]u64) ot_status;
pub const struct_ot_image_pixels = extern struct {
    lease: ot_handle align(2) = @import("std").mem.zeroes(ot_handle),
    pixels: u64 align(2) = 0,
    byte_count: u64 align(2) = 0,
};
pub const ot_image_pixels = struct_ot_image_pixels;
pub extern fn ot_image_take_pixels(?*ot_context, image: [*c]const ot_handle, out_pixels: [*c]ot_image_pixels) ot_status;
pub extern fn ot_image_pixels_release(?*ot_context, lease: [*c]const ot_handle) ot_status;
pub extern fn ot_scene_set_image(?*ot_context, node: [*c]const ot_handle, image: [*c]const ot_handle, fit: u32, protocol: u32, buffer: [*c]const ot_handle) ot_status;
pub extern fn ot_scene_set_crop(?*ot_context, node: [*c]const ot_handle, left: u32, top: u32, width: u32, height: u32) ot_status;
pub const struct_ot_video_info = extern struct {
    duration_us: i64 align(2) = 0,
    width: u32 align(2) = 0,
    height: u32 align(2) = 0,
    fps_num: u32 align(2) = 0,
    fps_den: u32 align(2) = 0,
    has_audio: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
};
pub const ot_video_info = struct_ot_video_info;
pub const struct_ot_video_state = extern struct {
    current_time_us: i64 align(2) = 0,
    frame_pts_us: i64 align(2) = 0,
    flags: u32 align(2) = 0,
    quality_tier: u32 align(2) = 0,
};
pub const ot_video_state = struct_ot_video_state;
pub extern fn ot_scene_set_video(?*ot_context, node: [*c]const ot_handle, fit: u32, buffer: [*c]const ot_handle) ot_status;
pub extern fn ot_video_open(?*ot_context, node: [*c]const ot_handle, path: [*c]const u8, path_length: u32, flags: u32, out_info: [*c]ot_video_info) ot_status;
pub extern fn ot_video_play(?*ot_context, node: [*c]const ot_handle) ot_status;
pub extern fn ot_video_pause(?*ot_context, node: [*c]const ot_handle) ot_status;
pub extern fn ot_video_seek(?*ot_context, node: [*c]const ot_handle, time_us: i64) ot_status;
pub extern fn ot_video_set_loop(?*ot_context, node: [*c]const ot_handle, loop: u32) ot_status;
pub extern fn ot_video_set_muted(?*ot_context, node: [*c]const ot_handle, muted: u32) ot_status;
pub extern fn ot_video_set_volume(?*ot_context, node: [*c]const ot_handle, volume: f32) ot_status;
pub extern fn ot_video_set_av_sync_offset(?*ot_context, node: [*c]const ot_handle, offset_us: i64) ot_status;
pub extern fn ot_video_set_max_fps(?*ot_context, node: [*c]const ot_handle, fps: u32) ot_status;
pub extern fn ot_video_get_state(?*ot_context, node: [*c]const ot_handle, out_state: [*c]ot_video_state) ot_status;
pub extern fn ot_video_get_error(?*ot_context, node: [*c]const ot_handle, bytes: [*c]u8, capacity: u32, out_count: [*c]u32) ot_status;
pub extern fn ot_audio_create(?*ot_context, out_engine: [*c]ot_handle) ot_status;
pub extern fn ot_audio_destroy(?*ot_context, engine: [*c]const ot_handle) ot_status;
pub extern fn ot_audio_start(?*ot_context, engine: [*c]const ot_handle, flags: u32) ot_status;
pub extern fn ot_audio_stop(?*ot_context, engine: [*c]const ot_handle) ot_status;
pub extern fn ot_audio_load(?*ot_context, engine: [*c]const ot_handle, bytes: [*c]const u8, byte_count: u64, out_sound: [*c]u32) ot_status;
pub extern fn ot_audio_play(?*ot_context, engine: [*c]const ot_handle, sound: u32, volume: f32, out_voice: [*c]u32) ot_status;
pub extern fn ot_audio_stop_voice(?*ot_context, engine: [*c]const ot_handle, voice: u32) ot_status;
pub extern fn ot_audio_set_volume(?*ot_context, engine: [*c]const ot_handle, volume: f32) ot_status;
pub extern fn ot_audio_mix(?*ot_context, engine: [*c]const ot_handle, samples: [*c]f32, frame_count: u32, channels: u32) ot_status;
pub const struct_ot_image_draw_options = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    flags: u32 align(2) = 0,
    protocol: u32 align(2) = 0,
    x: i32 align(2) = 0,
    y: i32 align(2) = 0,
    width: u32 align(2) = 0,
    height: u32 align(2) = 0,
    pixel_width: u32 align(2) = 0,
    pixel_height: u32 align(2) = 0,
    source_x: u32 align(2) = 0,
    source_y: u32 align(2) = 0,
    source_width: u32 align(2) = 0,
    source_height: u32 align(2) = 0,
    reserved: [2]u32 align(2) = @import("std").mem.zeroes([2]u32),
};
pub const ot_image_draw_options = struct_ot_image_draw_options;
pub extern fn ot_buffer_draw_image(?*ot_context, target: [*c]const ot_handle, frame: [*c]const ot_scene_frame_request, image: [*c]const ot_handle, [*c]const ot_image_draw_options, out_drawn: [*c]u32) ot_status;
pub extern fn ot_session_set_image_resolution(?*ot_context, session: [*c]const ot_handle, terminal_width: u32, terminal_height: u32, pixel_width: u32, pixel_height: u32) ot_status;
pub const struct_ot_session_kitty_image_transport = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    requested: u32 align(2) = 0,
    effective: u32 align(2) = 0,
    file_state: u32 align(2) = 0,
    fallback: u32 align(2) = 0,
    pending_files: u32 align(2) = 0,
    pending_bytes: u32 align(2) = 0,
};
pub const ot_session_kitty_image_transport = struct_ot_session_kitty_image_transport;
pub extern fn ot_session_set_kitty_image_transport(?*ot_context, session: [*c]const ot_handle, mode: u32) ot_status;
pub extern fn ot_session_get_kitty_image_transport(?*ot_context, session: [*c]const ot_handle, out_status: [*c]ot_session_kitty_image_transport) ot_status;
pub extern fn ot_session_poll_kitty_image_transport(?*ot_context, session: [*c]const ot_handle, now_ns: u64, out_retry: [*c]u32) ot_status;
pub extern fn ot_session_cancel_kitty_image_transport(?*ot_context, session: [*c]const ot_handle, failed: u32) ot_status;
pub extern fn ot_session_process_kitty_image_reply(?*ot_context, session: [*c]const ot_handle, bytes: [*c]const u8, byte_count: u32, out_result: [*c]u32) ot_status;
pub extern fn ot_session_start_kitty_file_probe(?*ot_context, session: [*c]const ot_handle) ot_status;
pub const struct_ot_text_buffer_info = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    content_epoch: u64 align(2) = 0,
    byte_count: u32 align(2) = 0,
    text_length: u32 align(2) = 0,
    line_count: u32 align(2) = 0,
    highlight_count: u32 align(2) = 0,
    tab_width: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
};
pub const ot_text_buffer_info = struct_ot_text_buffer_info;
pub extern fn ot_text_buffer_create(?*ot_context, [*c]const ot_edit_buffer_options, out_buffer: [*c]ot_handle) ot_status;
pub extern fn ot_text_buffer_destroy(?*ot_context, [*c]const ot_handle) ot_status;
pub extern fn ot_text_buffer_view_create(?*ot_context, buffer: [*c]const ot_handle, out_view: [*c]ot_handle) ot_status;
pub extern fn ot_text_buffer_view_destroy(?*ot_context, [*c]const ot_handle) ot_status;
pub extern fn ot_text_buffer_set_text(?*ot_context, [*c]const ot_handle, [*c]const u8, byte_count: u32) ot_status;
pub extern fn ot_text_buffer_append(?*ot_context, [*c]const ot_handle, [*c]const u8, byte_count: u32) ot_status;
pub extern fn ot_text_buffer_clear(?*ot_context, [*c]const ot_handle, reset: u32) ot_status;
pub extern fn ot_text_buffer_set_styled_text(?*ot_context, [*c]const ot_handle, [*c]const u8, byte_count: u32, [*c]const ot_styled_text_chunk, chunk_count: u32, urls: [*c]const u8, url_byte_count: u32) ot_status;
pub const struct_ot_text_buffer_replacement = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    buffer: ot_handle = @import("std").mem.zeroes(ot_handle),
    view: ot_handle = @import("std").mem.zeroes(ot_handle),
    byte_offset: u32 align(2) = 0,
    byte_count: u32 align(2) = 0,
    chunk_offset: u32 align(2) = 0,
    chunk_count: u32 align(2) = 0,
};
pub const ot_text_buffer_replacement = struct_ot_text_buffer_replacement;
pub const struct_ot_text_buffer_replacement_info = extern struct {
    text_length: u32 align(2) = 0,
    byte_count: u32 align(2) = 0,
};
pub const ot_text_buffer_replacement_info = struct_ot_text_buffer_replacement_info;
pub extern fn ot_text_buffer_replace_styled_batch(?*ot_context, [*c]const ot_text_buffer_replacement, count: u32, bytes: [*c]const u8, byte_count: u32, [*c]const ot_styled_text_chunk, chunk_count: u32, urls: [*c]const u8, url_byte_count: u32, out: [*c]ot_text_buffer_replacement_info) ot_status;
pub extern fn ot_text_buffer_set_syntax_style(?*ot_context, [*c]const ot_handle, style: [*c]const ot_handle) ot_status;
pub extern fn ot_text_buffer_get_info(?*ot_context, [*c]const ot_handle, [*c]ot_text_buffer_info) ot_status;
pub extern fn ot_text_buffer_get_text(?*ot_context, [*c]const ot_handle, [*c]u8, capacity: u32, out_count: [*c]u32) ot_status;
pub extern fn ot_text_buffer_get_range(?*ot_context, [*c]const ot_handle, start: u32, end: u32, [*c]u8, capacity: u32, out_count: [*c]u32) ot_status;
pub extern fn ot_text_buffer_set_defaults(?*ot_context, [*c]const ot_handle, mask: u32, [*c]const ot_editor_style) ot_status;
pub extern fn ot_text_buffer_set_tab_width(?*ot_context, [*c]const ot_handle, width: u32) ot_status;
pub extern fn ot_text_buffer_set_width_method(?*ot_context, [*c]const ot_handle, width_method: u32) ot_status;
pub extern fn ot_text_buffer_highlight(?*ot_context, [*c]const ot_handle, operation: u32, argument: u32, [*c]const ot_edit_highlight) ot_status;
pub extern fn ot_text_buffer_get_highlights(?*ot_context, [*c]const ot_handle, line: u32, [*c]ot_edit_highlight, capacity: u32, out_count: [*c]u32) ot_status;
pub extern fn ot_text_buffer_set_layer(?*ot_context, [*c]const ot_handle, layer_id: u32, start_byte: u32, end_byte: u32, runs: [*c]const ot_highlight_run, run_count: u32) ot_status;
pub extern fn ot_text_buffer_view_set_viewport(?*ot_context, [*c]const ot_handle, [*c]const ot_editor_viewport, size_only: u32) ot_status;
pub extern fn ot_text_buffer_view_command(?*ot_context, [*c]const ot_handle, command: u32, argument: u32) ot_status;
pub extern fn ot_text_buffer_view_set_tab_color(?*ot_context, [*c]const ot_handle, color: [*c]const u16) ot_status;
pub extern fn ot_text_buffer_view_select(?*ot_context, [*c]const ot_handle, [*c]const ot_editor_selection, out_changed: [*c]u32) ot_status;
pub extern fn ot_text_buffer_view_get_info(?*ot_context, [*c]const ot_handle, [*c]ot_editor_view_info) ot_status;
pub extern fn ot_text_buffer_view_get_selected_text(?*ot_context, [*c]const ot_handle, [*c]u8, capacity: u32, out_count: [*c]u32) ot_status;
pub extern fn ot_text_buffer_view_get_lines(?*ot_context, [*c]const ot_handle, logical: u32, first_line: u32, [*c]ot_scene_text_line, capacity: u32, [*c]ot_editor_measure) ot_status;
pub extern fn ot_text_buffer_view_measure(?*ot_context, [*c]const ot_handle, width: u32, height: u32, [*c]ot_editor_measure) ot_status;
pub extern fn ot_scene_set_text_view(?*ot_context, node: [*c]const ot_handle, view: [*c]const ot_handle) ot_status;
pub extern fn ot_scene_set_text_view_paint(?*ot_context, node: [*c]const ot_handle, enabled: u32) ot_status;
pub extern fn ot_buffer_draw_text_view(?*ot_context, target: [*c]const ot_handle, [*c]const ot_scene_frame_request, view: [*c]const ot_handle, x: i32, y: i32) ot_status;
pub extern fn ot_buffer_draw_editor_view(?*ot_context, target: [*c]const ot_handle, [*c]const ot_scene_frame_request, view: [*c]const ot_handle, x: i32, y: i32) ot_status;
pub extern fn ot_buffer_draw_scene_body(?*ot_context, target: [*c]const ot_handle, [*c]const ot_scene_frame_request, node: [*c]const ot_handle, x: i32, y: i32) ot_status;
pub const struct_ot_buffer_draw_header = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    operation: u32 align(2) = 0,
    flags: u32 align(2) = 0,
};
pub const ot_buffer_draw_header = struct_ot_buffer_draw_header;
pub const struct_ot_buffer_draw_clear = extern struct {
    header: ot_buffer_draw_header align(2) = @import("std").mem.zeroes(ot_buffer_draw_header),
    background: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
};
pub const ot_buffer_draw_clear = struct_ot_buffer_draw_clear;
pub const struct_ot_buffer_draw_fill = extern struct {
    header: ot_buffer_draw_header align(2) = @import("std").mem.zeroes(ot_buffer_draw_header),
    x: i32 align(2) = 0,
    y: i32 align(2) = 0,
    width: u32 align(2) = 0,
    height: u32 align(2) = 0,
    background: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
};
pub const ot_buffer_draw_fill = struct_ot_buffer_draw_fill;
pub const struct_ot_buffer_draw_text_record = extern struct {
    header: ot_buffer_draw_header align(2) = @import("std").mem.zeroes(ot_buffer_draw_header),
    x: i32 align(2) = 0,
    y: i32 align(2) = 0,
    attributes: u32 align(2) = 0,
    foreground: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    background: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    max_width: u32 align(2) = 0,
};
pub const ot_buffer_draw_text_record = struct_ot_buffer_draw_text_record;
pub const struct_ot_buffer_draw_cell = extern struct {
    header: ot_buffer_draw_header align(2) = @import("std").mem.zeroes(ot_buffer_draw_header),
    x: i32 align(2) = 0,
    y: i32 align(2) = 0,
    character: u32 align(2) = 0,
    attributes: u32 align(2) = 0,
    foreground: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    background: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
};
pub const ot_buffer_draw_cell = struct_ot_buffer_draw_cell;
pub const struct_ot_buffer_draw_box = extern struct {
    header: ot_buffer_draw_header align(2) = @import("std").mem.zeroes(ot_buffer_draw_header),
    x: i32 align(2) = 0,
    y: i32 align(2) = 0,
    width: u32 align(2) = 0,
    height: u32 align(2) = 0,
    packed_options: u32 align(2) = 0,
    foreground: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    background: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    title_color: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    border_chars: [11]u32 align(2) = @import("std").mem.zeroes([11]u32),
};
pub const ot_buffer_draw_box = struct_ot_buffer_draw_box;
pub const struct_ot_buffer_draw_compose = extern struct {
    header: ot_buffer_draw_header align(2) = @import("std").mem.zeroes(ot_buffer_draw_header),
    x: i32 align(2) = 0,
    y: i32 align(2) = 0,
    source_x: u32 align(2) = 0,
    source_y: u32 align(2) = 0,
    source_width: u32 align(2) = 0,
    source_height: u32 align(2) = 0,
};
pub const ot_buffer_draw_compose = struct_ot_buffer_draw_compose;
pub const struct_ot_buffer_draw_alpha = extern struct {
    header: ot_buffer_draw_header align(2) = @import("std").mem.zeroes(ot_buffer_draw_header),
    enabled: u32 align(2) = 0,
};
pub const ot_buffer_draw_alpha = struct_ot_buffer_draw_alpha;
pub const struct_ot_buffer_grid_options = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    flags: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
    foreground: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    background: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    border_chars: [11]u32 align(2) = @import("std").mem.zeroes([11]u32),
};
pub const ot_buffer_grid_options = struct_ot_buffer_grid_options;
pub const struct_ot_buffer_lease_snapshot = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    lease: ot_handle = @import("std").mem.zeroes(ot_handle),
    width: u32 align(2) = 0,
    height: u32 align(2) = 0,
    generation: u64 align(2) = 0,
    char_ptr: u64 align(2) = 0,
    fg_ptr: u64 align(2) = 0,
    bg_ptr: u64 align(2) = 0,
    attributes_ptr: u64 align(2) = 0,
    reserved: u64 align(2) = 0,
};
pub const ot_buffer_lease_snapshot = struct_ot_buffer_lease_snapshot;
pub extern fn ot_scene_frame_acquire_buffer_lease(?*ot_context, session: [*c]const ot_handle, frame_request: [*c]const ot_scene_frame_request, which: u32, out_snapshot: [*c]ot_buffer_lease_snapshot) ot_status;
pub extern fn ot_scene_frame_commit(?*ot_context, session: [*c]const ot_handle, frame_request: [*c]const ot_scene_frame_request, force: u32, out_status: [*c]u32) ot_status;
pub const struct_ot_session_terminal_options = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    flags: u32 align(2) = 0,
    kitty_keyboard_flags: u32 align(2) = 0,
};
pub const ot_session_terminal_options = struct_ot_session_terminal_options;
pub const struct_ot_session_control_options = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    kind: u32 align(2) = 0,
    argument: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
};
pub const ot_session_control_options = struct_ot_session_control_options;
pub const struct_ot_session_cursor_update = extern struct {
    fields: u32 align(2) = 0,
    x: i32 align(2) = 0,
    y: i32 align(2) = 0,
    visible: u8 align(2) = 0,
    style: u8 align(2) = 0,
    blinking: u8 align(2) = 0,
    mouse_pointer: u8 align(2) = 0,
    color: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
};
pub const ot_session_cursor_update = struct_ot_session_cursor_update;
pub const struct_ot_session_program_status = extern struct {
    state: u32 align(2) = 0,
    kind: u32 align(2) = 0,
    fields: u32 align(2) = 0,
    progress: u32 align(2) = 0,
    id_len: u32 align(2) = 0,
    app_len: u32 align(2) = 0,
    title_len: u32 align(2) = 0,
    message_len: u32 align(2) = 0,
};
pub const ot_session_program_status = struct_ot_session_program_status;
pub const struct_ot_session_capabilities = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    flags: u32 align(2) = 0,
    width_method: u32 align(2) = 0,
    multiplexer: u32 align(2) = 0,
    image_protocol: u32 align(2) = 0,
    osc52_support: u32 align(2) = 0,
    kitty_keyboard_flags: u32 align(2) = 0,
    term_name_len: u32 align(2) = 0,
    term_version_len: u32 align(2) = 0,
    term_from_xtversion: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
    term_name: [64]u8 align(2) = @import("std").mem.zeroes([64]u8),
    term_version: [32]u8 align(2) = @import("std").mem.zeroes([32]u8),
};
pub const ot_session_capabilities = struct_ot_session_capabilities;
pub const struct_ot_session_pump_result = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    status: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
    deadline_ns: u64 align(2) = 0,
};
pub const ot_session_pump_result = struct_ot_session_pump_result;
pub const struct_ot_input_event = extern struct {
    kind: u8 align(2) = 0,
    action: u8 align(2) = 0,
    modifiers: u8 align(2) = 0,
    flags: u8 align(2) = 0,
    code: u32 align(2) = 0,
    base_code: u32 align(2) = 0,
    x: u16 align(2) = 0,
    y: u16 align(2) = 0,
    raw_offset: u32 align(2) = 0,
    raw_len: u32 align(2) = 0,
    text_offset: u32 align(2) = 0,
    text_len: u32 align(2) = 0,
};
pub const ot_input_event = struct_ot_input_event;
pub const struct_ot_input_drain = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    consumed: u32 align(2) = 0,
    count: u32 align(2) = 0,
    payload_len: u32 align(2) = 0,
    discarded: u32 align(2) = 0,
    deadline_ns: u64 align(2) = 0,
};
pub const ot_input_drain = struct_ot_input_drain;
pub const struct_ot_context_options = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    flags: u32 align(2) = 0,
    object_capacity: u32 align(2) = 0,
    render_cells_max: u32 align(2) = 0,
    reserved: [3]u32 align(2) = @import("std").mem.zeroes([3]u32),
    pub const ot_context_create = __root.ot_context_create;
    pub const create = __root.ot_context_create;
};
pub const ot_context_options = struct_ot_context_options;
pub const struct_ot_context_error = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    status: ot_status align(2) = 0,
    reserved: u32 align(2) = 0,
};
pub const ot_context_error = struct_ot_context_error;
pub const struct_ot_diagnostic = extern struct {
    level: u32 align(2) = 0,
    message_len: u32 align(2) = 0,
    flags: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
    message: [4096]u8 align(2) = @import("std").mem.zeroes([4096]u8),
};
pub const ot_diagnostic = struct_ot_diagnostic;
pub const struct_ot_diagnostic_drain = extern struct {
    struct_size: u32 align(2) = 0,
    abi_version: u32 align(2) = 0,
    count: u32 align(2) = 0,
    remaining: u32 align(2) = 0,
    dropped: u64 align(2) = 0,
};
pub const ot_diagnostic_drain = struct_ot_diagnostic_drain;
pub extern fn ot_context_abi_version() u32;
pub extern fn ot_context_create(options: [*c]const ot_context_options, out_context: [*c]?*ot_context) ot_status;
pub extern fn ot_context_destroy(context: ?*ot_context) ot_status;
pub extern fn ot_context_get_last_error(context: ?*ot_context, out_error: [*c]ot_context_error) ot_status;
pub extern fn ot_context_drain_diagnostics(context: ?*ot_context, records: [*c]ot_diagnostic, capacity: u32, out_drain: [*c]ot_diagnostic_drain) ot_status;
pub extern fn ot_context_get_link_url(context: ?*ot_context, link_id: u32, bytes: [*c]u8, capacity: u32, out_count: [*c]u32) ot_status;
pub extern fn ot_buffer_create(context: ?*ot_context, options: [*c]const ot_buffer_options, out_buffer: [*c]ot_handle) ot_status;
pub extern fn ot_buffer_destroy(context: ?*ot_context, buffer: [*c]const ot_handle) ot_status;
pub extern fn ot_buffer_resize(context: ?*ot_context, buffer: [*c]const ot_handle, width: u32, height: u32) ot_status;
pub extern fn ot_buffer_draw(context: ?*ot_context, target: [*c]const ot_handle, frame: [*c]const ot_scene_frame_request, options: [*c]const ot_buffer_draw_header, source: [*c]const ot_handle, text: [*c]const u8, text_len: u32, bottom_title: [*c]const u8, bottom_title_len: u32) ot_status;
pub extern fn ot_buffer_stack(context: ?*ot_context, target: [*c]const ot_handle, frame: [*c]const ot_scene_frame_request, operation: u32, x: i32, y: i32, width: u32, height: u32, opacity: [*c]const f32, out_opacity: [*c]f32) ot_status;
pub extern fn ot_buffer_draw_grid(context: ?*ot_context, target: [*c]const ot_handle, frame: [*c]const ot_scene_frame_request, options: [*c]const ot_buffer_grid_options, columns: [*c]const i32, column_count: u32, rows: [*c]const i32, row_count: u32) ot_status;
pub extern fn ot_buffer_draw_packed(?*ot_context, [*c]const ot_handle, [*c]const ot_scene_frame_request, data: [*c]const u8, byte_count: u32, x: i32, y: i32, width: u32, height: u32) ot_status;
pub extern fn ot_buffer_draw_supersample(?*ot_context, [*c]const ot_handle, [*c]const ot_scene_frame_request, data: [*c]const u8, byte_count: u32, x: i32, y: i32, format: u32, stride: u32) ot_status;
pub extern fn ot_buffer_draw_grayscale(?*ot_context, [*c]const ot_handle, [*c]const ot_scene_frame_request, data: [*c]const f32, sample_count: u32, x: i32, y: i32, width: u32, height: u32, foreground: [*c]const u16, background: [*c]const u16, supersampled: u32) ot_status;
pub extern fn ot_buffer_color_matrix(?*ot_context, [*c]const ot_handle, [*c]const ot_scene_frame_request, matrix: [*c]const f32, matrix_count: u32, mask: [*c]const f32, mask_count: u32, strength: [*c]const f32, channel: u32) ot_status;
pub const struct_ot_scene_record_header = extern struct {
    size: u32 align(2) = 0,
    operation: u32 align(2) = 0,
};
pub const ot_scene_record_header = struct_ot_scene_record_header;
pub const struct_ot_scene_record_slot = extern struct {
    header: ot_scene_record_header align(2) = @import("std").mem.zeroes(ot_scene_record_header),
    slot: u32 align(2) = 0,
    phase: u32 align(2) = 0,
};
pub const ot_scene_record_slot = struct_ot_scene_record_slot;
pub const struct_ot_scene_record_draw = extern struct {
    header: ot_scene_record_header align(2) = @import("std").mem.zeroes(ot_scene_record_header),
    source: ot_handle = @import("std").mem.zeroes(ot_handle),
    text_length: u32 align(2) = 0,
    bottom_length: u32 align(2) = 0,
};
pub const ot_scene_record_draw = struct_ot_scene_record_draw;
pub const struct_ot_scene_record_stack = extern struct {
    header: ot_scene_record_header align(2) = @import("std").mem.zeroes(ot_scene_record_header),
    operation: u32 align(2) = 0,
    x: i32 align(2) = 0,
    y: i32 align(2) = 0,
    width: u32 align(2) = 0,
    height: u32 align(2) = 0,
    opacity: f32 align(2) = 0,
};
pub const ot_scene_record_stack = struct_ot_scene_record_stack;
pub const struct_ot_scene_record_grid = extern struct {
    header: ot_scene_record_header align(2) = @import("std").mem.zeroes(ot_scene_record_header),
    options: ot_buffer_grid_options = @import("std").mem.zeroes(ot_buffer_grid_options),
    column_count: u32 align(2) = 0,
    row_count: u32 align(2) = 0,
};
pub const ot_scene_record_grid = struct_ot_scene_record_grid;
pub const struct_ot_scene_record_packed = extern struct {
    header: ot_scene_record_header align(2) = @import("std").mem.zeroes(ot_scene_record_header),
    x: i32 align(2) = 0,
    y: i32 align(2) = 0,
    width: u32 align(2) = 0,
    height: u32 align(2) = 0,
    byte_count: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
};
pub const ot_scene_record_packed = struct_ot_scene_record_packed;
pub const struct_ot_scene_record_supersample = extern struct {
    header: ot_scene_record_header align(2) = @import("std").mem.zeroes(ot_scene_record_header),
    x: i32 align(2) = 0,
    y: i32 align(2) = 0,
    format: u32 align(2) = 0,
    stride: u32 align(2) = 0,
    byte_count: u32 align(2) = 0,
    reserved: u32 align(2) = 0,
};
pub const ot_scene_record_supersample = struct_ot_scene_record_supersample;
pub const struct_ot_scene_record_grayscale = extern struct {
    header: ot_scene_record_header align(2) = @import("std").mem.zeroes(ot_scene_record_header),
    x: i32 align(2) = 0,
    y: i32 align(2) = 0,
    width: u32 align(2) = 0,
    height: u32 align(2) = 0,
    flags: u32 align(2) = 0,
    sample_count: u32 align(2) = 0,
    foreground: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    background: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
};
pub const ot_scene_record_grayscale = struct_ot_scene_record_grayscale;
pub const struct_ot_scene_record_color_matrix = extern struct {
    header: ot_scene_record_header align(2) = @import("std").mem.zeroes(ot_scene_record_header),
    matrix: [16]f32 align(2) = @import("std").mem.zeroes([16]f32),
    strength: f32 align(2) = 0,
    channel: u32 align(2) = 0,
    has_mask: u32 align(2) = 0,
    mask_count: u32 align(2) = 0,
};
pub const ot_scene_record_color_matrix = struct_ot_scene_record_color_matrix;
pub const struct_ot_scene_record_view = extern struct {
    header: ot_scene_record_header align(2) = @import("std").mem.zeroes(ot_scene_record_header),
    source: ot_handle = @import("std").mem.zeroes(ot_handle),
    x: i32 align(2) = 0,
    y: i32 align(2) = 0,
};
pub const ot_scene_record_view = struct_ot_scene_record_view;
pub const struct_ot_scene_record_image = extern struct {
    header: ot_scene_record_header = @import("std").mem.zeroes(ot_scene_record_header),
    image: ot_handle = @import("std").mem.zeroes(ot_handle),
    options: ot_image_draw_options = @import("std").mem.zeroes(ot_image_draw_options),
};
pub const ot_scene_record_image = struct_ot_scene_record_image;
pub const struct_ot_scene_record_unicode = extern struct {
    header: ot_scene_record_header align(2) = @import("std").mem.zeroes(ot_scene_record_header),
    unicode: ot_handle = @import("std").mem.zeroes(ot_handle),
    index: u32 align(2) = 0,
    x: i32 align(2) = 0,
    y: i32 align(2) = 0,
    attributes: u32 align(2) = 0,
    foreground: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    background: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
};
pub const ot_scene_record_unicode = struct_ot_scene_record_unicode;
pub const struct_ot_scene_cell = extern struct {
    character: u32 align(2) = 0,
    attributes: u32 align(2) = 0,
    foreground: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
    background: [4]u16 align(2) = @import("std").mem.zeroes([4]u16),
};
pub const ot_scene_cell = struct_ot_scene_cell;
pub const struct_ot_scene_record_cells = extern struct {
    header: ot_scene_record_header align(2) = @import("std").mem.zeroes(ot_scene_record_header),
    x: i32 align(2) = 0,
    y: i32 align(2) = 0,
    width: u32 align(2) = 0,
    count: u32 align(2) = 0,
};
pub const ot_scene_record_cells = struct_ot_scene_record_cells;
pub extern fn ot_buffer_acquire_lease(context: ?*ot_context, buffer: [*c]const ot_handle, out_snapshot: [*c]ot_buffer_lease_snapshot) ot_status;
pub extern fn ot_session_create(context: ?*ot_context, options: [*c]const ot_session_options, out_session: [*c]ot_handle) ot_status;
pub extern fn ot_session_attach_renderer(context: ?*ot_context, session: [*c]const ot_handle, options: [*c]const ot_session_renderer_options) ot_status;
pub extern fn ot_session_attach_renderer_with_env(context: ?*ot_context, session: [*c]const ot_handle, options: [*c]const ot_session_renderer_env_options, environment: [*c]const u8) ot_status;
pub extern fn ot_session_render(context: ?*ot_context, session: [*c]const ot_handle, force: u32, out_result: [*c]u32) ot_status;
pub extern fn ot_session_resize_renderer(context: ?*ot_context, session: [*c]const ot_handle, width: u32, height: u32) ot_status;
pub extern fn ot_session_draw_buffer(context: ?*ot_context, session: [*c]const ot_handle, source: [*c]const ot_handle, x: i32, y: i32) ot_status;
pub extern fn ot_scene_frame_draw_buffer(context: ?*ot_context, session: [*c]const ot_handle, frame_request: [*c]const ot_scene_frame_request, source: [*c]const ot_handle, x: i32, y: i32) ot_status;
pub extern fn ot_session_set_debug_overlay(?*ot_context, session: [*c]const ot_handle, enabled: u32, corner: u32) ot_status;
pub extern fn ot_session_update_stats(?*ot_context, session: [*c]const ot_handle, overall_ms: f64, fps: u32, callback_ms: f64) ot_status;
pub extern fn ot_session_update_memory_stats(?*ot_context, session: [*c]const ot_handle, heap_used: u32, heap_total: u32, array_buffers: u32) ot_status;
pub extern fn ot_session_dump_hit_grid(?*ot_context, session: [*c]const ot_handle) ot_status;
pub extern fn ot_session_get_renderer_state(context: ?*ot_context, session: [*c]const ot_handle, out_state: [*c]ot_session_renderer_state) ot_status;
pub extern fn ot_session_acquire_buffer_lease(context: ?*ot_context, session: [*c]const ot_handle, which: u32, out_snapshot: [*c]ot_buffer_lease_snapshot) ot_status;
pub extern fn ot_session_get_link_id(context: ?*ot_context, session: [*c]const ot_handle, x: i32, y: i32, out_link_id: [*c]u32) ot_status;
pub extern fn ot_buffer_lease_validate(context: ?*ot_context, lease: [*c]const ot_handle) ot_status;
pub extern fn ot_buffer_lease_release(context: ?*ot_context, lease: [*c]const ot_handle) ot_status;
pub extern fn ot_buffer_lease_get_real_char_size(context: ?*ot_context, lease: [*c]const ot_handle, add_line_breaks: u32, out_size: [*c]u32) ot_status;
pub extern fn ot_buffer_lease_write_resolved_chars(context: ?*ot_context, lease: [*c]const ot_handle, bytes: [*c]u8, capacity: u32, add_line_breaks: u32, cell_lengths: [*c]u8, cell_capacity: u32, out_written: [*c]u32) ot_status;
pub extern fn ot_session_setup_terminal(context: ?*ot_context, session: [*c]const ot_handle, options: [*c]const ot_session_terminal_options) ot_status;
pub extern fn ot_session_suspend(context: ?*ot_context, session: [*c]const ot_handle) ot_status;
pub extern fn ot_session_resume(context: ?*ot_context, session: [*c]const ot_handle) ot_status;
pub extern fn ot_session_get_terminal_state(context: ?*ot_context, session: [*c]const ot_handle, out_phase: [*c]u32) ot_status;
pub extern fn ot_session_control(context: ?*ot_context, session: [*c]const ot_handle, options: [*c]const ot_session_control_options, bytes: [*c]const u8, byte_count: u32) ot_status;
pub extern fn ot_session_get_capabilities(context: ?*ot_context, session: [*c]const ot_handle, out_capabilities: [*c]ot_session_capabilities) ot_status;
pub extern fn ot_session_clipboard(context: ?*ot_context, session: [*c]const ot_handle, target: u32, bytes: [*c]const u8, byte_count: u32, out_written: [*c]u32) ot_status;
pub extern fn ot_session_set_palette_state(?*ot_context, [*c]const ot_handle, palette: [*c]const u16, color_count: u32, foreground: [*c]const u16, background: [*c]const u16, epoch: u32) ot_status;
pub extern fn ot_session_notification(?*ot_context, [*c]const ot_handle, message: [*c]const u8, message_len: u32, title: [*c]const u8, title_len: u32, out_written: [*c]u32) ot_status;
pub extern fn ot_session_pump(context: ?*ot_context, session: [*c]const ot_handle, now_ns: u64, work_budget: u32, out_result: [*c]ot_session_pump_result) ot_status;
pub extern fn ot_session_input_feed(context: ?*ot_context, session: [*c]const ot_handle, bytes: [*c]const u8, byte_count: u32, now_ns: u64, records: [*c]ot_input_event, capacity: u32, payload: [*c]u8, payload_capacity: u32, out_drain: [*c]ot_input_drain) ot_status;
pub extern fn ot_session_input_expect(context: ?*ot_context, session: [*c]const ot_handle, flags: u32) ot_status;
pub extern fn ot_session_input_reset(context: ?*ot_context, session: [*c]const ot_handle, flags: u32) ot_status;
pub extern fn ot_session_get_write_limit(context: ?*ot_context, session: [*c]const ot_handle, out_bytes: [*c]u64) ot_status;
pub extern fn ot_session_write(context: ?*ot_context, session: [*c]const ot_handle, bytes: [*c]const u8, byte_count: u32) ot_status;
pub extern fn ot_session_read_output(context: ?*ot_context, session: [*c]const ot_handle, bytes: [*c]u8, capacity: u32, out_ticket: [*c]ot_output_ticket) ot_status;
pub const ot_output_write_callback = ?*const fn (user_data: ?*anyopaque, bytes: [*c]const u8, byte_count: u32) callconv(.c) i64;
pub extern fn ot_session_drain_output(context: ?*ot_context, session: [*c]const ot_handle, max_bytes: u32, out_written: [*c]u32, user_data: ?*anyopaque, writer: ot_output_write_callback) ot_status;
pub extern fn ot_session_drain_stdout(context: ?*ot_context, session: [*c]const ot_handle, max_bytes: u32, out_written: [*c]u32) ot_status;
pub extern fn ot_session_post_stdout(context: ?*ot_context, session: [*c]const ot_handle, max_bytes: u32, wait: u32, out_state: [*c]u32, out_written: [*c]u32) ot_status;
pub extern fn ot_session_complete_output(context: ?*ot_context, session: [*c]const ot_handle, ticket: [*c]const ot_output_ticket, success: u32) ot_status;
pub extern fn ot_session_close(context: ?*ot_context, session: [*c]const ot_handle) ot_status;
pub extern fn ot_session_drop_output(context: ?*ot_context, session: [*c]const ot_handle) ot_status;
pub extern fn ot_session_pump_exit(context: ?*ot_context, session: [*c]const ot_handle, out_status: [*c]u32) ot_status;
pub extern fn ot_terminal_flush_input() ot_status;
pub extern fn ot_session_cancel(context: ?*ot_context, session: [*c]const ot_handle) ot_status;
pub extern fn ot_session_get_state(context: ?*ot_context, session: [*c]const ot_handle, out_state: [*c]u32) ot_status;
pub extern fn ot_session_destroy(context: ?*ot_context, session: [*c]const ot_handle) ot_status;
pub extern fn ot_clipboard_service_create(context: ?*ot_context, max_operations: u32, max_provider_transfers: u32, wayland_seat: [*c]const u8, wayland_seat_length: u32) i32;
pub extern fn ot_clipboard_service_begin_shutdown(context: ?*ot_context) u8;
pub extern fn ot_clipboard_service_poll_shutdown(context: ?*ot_context) u8;
pub extern fn ot_clipboard_service_destroy(context: ?*ot_context) u8;
pub extern fn ot_clipboard_service_drain(context: ?*ot_context) u8;
pub extern fn ot_clipboard_read_operation_start(context: ?*ot_context, request: [*c]const u8, request_length: u32, selection: u8, max_bytes: u32, max_image_pixels: u32, max_conversion_bytes: u32, timeout_ms: u32, out_operation: [*c]ot_handle) u8;
pub extern fn ot_clipboard_write_operation_start(context: ?*ot_context, text: [*c]const u8, text_length: u32, selection: u8, timeout_ms: u32, out_operation: [*c]ot_handle) u8;
pub extern fn ot_clipboard_clear_operation_start(context: ?*ot_context, selection: u8, timeout_ms: u32, out_operation: [*c]ot_handle) u8;
pub extern fn ot_clipboard_operation_poll(context: ?*ot_context, operation: [*c]const ot_handle) u8;
pub extern fn ot_clipboard_operation_cancel(context: ?*ot_context, operation: [*c]const ot_handle) u8;
pub extern fn ot_clipboard_operation_result_mime_length(context: ?*ot_context, operation: [*c]const ot_handle, out_length: [*c]u32) u8;
pub extern fn ot_clipboard_operation_result_mime_copy(context: ?*ot_context, operation: [*c]const ot_handle, out_bytes: [*c]u8, capacity: u32) u8;
pub extern fn ot_clipboard_operation_result_data_length(context: ?*ot_context, operation: [*c]const ot_handle, out_length: [*c]u32) u8;
pub extern fn ot_clipboard_operation_result_data_copy(context: ?*ot_context, operation: [*c]const ot_handle, out_bytes: [*c]u8, capacity: u32) u8;
pub extern fn ot_clipboard_operation_result_error_code(context: ?*ot_context, operation: [*c]const ot_handle, out_error_code: [*c]u32) u8;
pub extern fn ot_clipboard_operation_result_diagnostic_length(context: ?*ot_context, operation: [*c]const ot_handle, out_length: [*c]u32) u8;
pub extern fn ot_clipboard_operation_result_diagnostic_copy(context: ?*ot_context, operation: [*c]const ot_handle, out_bytes: [*c]u8, capacity: u32) u8;
pub extern fn ot_clipboard_operation_destroy(context: ?*ot_context, operation: [*c]const ot_handle) u8;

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
pub const OPENTUI_H = "";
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
pub const __PTRDIFF_T = _Ptrdifft;
pub const __SIZE_T = _Sizet;
pub const __RSIZE_T = _Sizet;
pub const __SSIZE_T = _Ssizet;
pub const __ERRNO_T = c_int;
pub const __MAX_ALIGN_T = _Maxalignt;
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
pub const __WCHAR_T = _Wchart;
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
pub const OT_CONTEXT_ABI_VERSION = UINT32_C(@as(c_int, 2));
pub const OT_OK = INT32_C(@as(c_int, 0));
pub const OT_INVALID_ARGUMENT = -INT32_C(@as(c_int, 1));
pub const OT_UNSUPPORTED_VERSION = -INT32_C(@as(c_int, 2));
pub const OT_OUT_OF_MEMORY = -INT32_C(@as(c_int, 3));
pub const OT_WRONG_THREAD = -INT32_C(@as(c_int, 4));
pub const OT_INTERNAL_ERROR = -INT32_C(@as(c_int, 5));
pub const OT_CONTEXT_BUSY = -INT32_C(@as(c_int, 6));
pub const OT_WRONG_CONTEXT = -INT32_C(@as(c_int, 7));
pub const OT_WRONG_KIND = -INT32_C(@as(c_int, 8));
pub const OT_STALE_HANDLE = -INT32_C(@as(c_int, 9));
pub const OT_WRONG_SESSION = -INT32_C(@as(c_int, 10));
pub const OT_OUTPUT_BACKPRESSURE = -INT32_C(@as(c_int, 11));
pub const OT_SESSION_CLOSED = -INT32_C(@as(c_int, 12));
pub const OT_OUTPUT_BUSY = -INT32_C(@as(c_int, 13));
pub const OT_STALE_OUTPUT = -INT32_C(@as(c_int, 14));
pub const OT_OUTPUT_FAILED = -INT32_C(@as(c_int, 15));
pub const OT_OBJECT_LIMIT = -INT32_C(@as(c_int, 16));
pub const OT_RENDERER_ATTACHED = -INT32_C(@as(c_int, 17));
pub const OT_RENDERER_NOT_ATTACHED = -INT32_C(@as(c_int, 18));
pub const OT_INVALID_PHASE = -INT32_C(@as(c_int, 19));
pub const OT_CONTROL_PACKET_LIMIT = -INT32_C(@as(c_int, 20));
pub const OT_LEASE_LIMIT = -INT32_C(@as(c_int, 21));
pub const OT_LEASE_BYTES_LIMIT = -INT32_C(@as(c_int, 22));
pub const OT_STALE_LEASE = -INT32_C(@as(c_int, 23));
pub const OT_UNSUPPORTED_RESOURCE = -INT32_C(@as(c_int, 24));
pub const OT_STALE_FRAME = -INT32_C(@as(c_int, 25));
pub const OT_LAYOUT_LIMIT = -INT32_C(@as(c_int, 26));
pub const OT_FRAME_BUSY = -INT32_C(@as(c_int, 27));
pub const OT_FRAME_REQUEST_LIMIT = -INT32_C(@as(c_int, 28));
pub const OT_IMAGE_UNSUPPORTED_FORMAT = -INT32_C(@as(c_int, 40));
pub const OT_IMAGE_UNSUPPORTED_COLOR_SPACE = -INT32_C(@as(c_int, 41));
pub const OT_IMAGE_MALFORMED_DATA = -INT32_C(@as(c_int, 42));
pub const OT_IMAGE_DIMENSION_LIMIT = -INT32_C(@as(c_int, 43));
pub const OT_IMAGE_MEMORY_LIMIT = -INT32_C(@as(c_int, 44));
pub const OT_IMAGE_OUTPUT_TOO_SMALL = -INT32_C(@as(c_int, 45));
pub const OT_IMAGE_UNSUPPORTED_FEATURE = -INT32_C(@as(c_int, 46));
pub const OT_IMAGE_BUSY = -INT32_C(@as(c_int, 47));
pub const OT_VIDEO_FAILED = -INT32_C(@as(c_int, 60));
pub const OT_AUDIO_DECODE_FAILED = -INT32_C(@as(c_int, 61));
pub const OT_AUDIO_DEVICE_FAILED = -INT32_C(@as(c_int, 62));
pub const OT_SCENE_ROOT = UINT32_C(@as(c_int, 0));
pub const OT_SCENE_BOX = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_TEXT = UINT32_C(@as(c_int, 2));
pub const OT_SCENE_SLIDER = UINT32_C(@as(c_int, 3));
pub const OT_SCENE_ARROW = UINT32_C(@as(c_int, 4));
pub const OT_SCENE_EDITOR = UINT32_C(@as(c_int, 5));
pub const OT_SCENE_CUSTOM = UINT32_C(@as(c_int, 6));
pub const OT_SCENE_TEXT_VIEW = UINT32_C(@as(c_int, 7));
pub const OT_SCENE_IMAGE = UINT32_C(@as(c_int, 8));
pub const OT_SCENE_VIDEO = UINT32_C(@as(c_int, 9));
pub const OT_SCENE_WRAP_NONE = UINT32_C(@as(c_int, 0));
pub const OT_SCENE_WRAP_CHAR = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_WRAP_WORD = UINT32_C(@as(c_int, 2));
pub const OT_SCENE_ALIGN_LEFT = UINT32_C(@as(c_int, 0));
pub const OT_SCENE_ALIGN_CENTER = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_ALIGN_RIGHT = UINT32_C(@as(c_int, 2));
pub const OT_STYLE_ENUM = UINT32_C(@as(c_int, 0));
pub const OT_STYLE_FLOAT = UINT32_C(@as(c_int, 1));
pub const OT_STYLE_VALUE = UINT32_C(@as(c_int, 2));
pub const OT_STYLE_BORDER = UINT32_C(@as(c_int, 3));
pub const OT_STYLE_DIMENSION = UINT32_C(@as(c_int, 4));
pub const OT_STYLE_BORDER_WIDTH = UINT32_C(@as(c_int, 0));
pub const OT_STYLE_FLAGS_NONE = UINT32_C(@as(c_int, 0));
pub const OT_STYLE_DISABLE_FLEX_SHRINK = UINT32_C(@as(c_int, 1));
pub const OT_STYLE_CONTENT = UINT32_C(@as(c_int, 2));
pub const OT_STYLE_ENUM_DIRECTION = UINT32_C(@as(c_int, 0));
pub const OT_STYLE_ENUM_FLEX_DIRECTION = UINT32_C(@as(c_int, 1));
pub const OT_STYLE_ENUM_JUSTIFY_CONTENT = UINT32_C(@as(c_int, 2));
pub const OT_STYLE_ENUM_ALIGN_CONTENT = UINT32_C(@as(c_int, 3));
pub const OT_STYLE_ENUM_ALIGN_ITEMS = UINT32_C(@as(c_int, 4));
pub const OT_STYLE_ENUM_ALIGN_SELF = UINT32_C(@as(c_int, 5));
pub const OT_STYLE_ENUM_POSITION_TYPE = UINT32_C(@as(c_int, 6));
pub const OT_STYLE_ENUM_FLEX_WRAP = UINT32_C(@as(c_int, 7));
pub const OT_STYLE_ENUM_OVERFLOW = UINT32_C(@as(c_int, 8));
pub const OT_STYLE_ENUM_DISPLAY = UINT32_C(@as(c_int, 9));
pub const OT_STYLE_ENUM_BOX_SIZING = UINT32_C(@as(c_int, 10));
pub const OT_STYLE_ENUM_LAYOUT_MODE = UINT32_C(@as(c_int, 11));
pub const OT_STYLE_FLOAT_FLEX = UINT32_C(@as(c_int, 0));
pub const OT_STYLE_FLOAT_FLEX_GROW = UINT32_C(@as(c_int, 1));
pub const OT_STYLE_FLOAT_FLEX_SHRINK = UINT32_C(@as(c_int, 2));
pub const OT_STYLE_FLOAT_ASPECT_RATIO = UINT32_C(@as(c_int, 3));
pub const OT_STYLE_VALUE_WIDTH = UINT32_C(@as(c_int, 0));
pub const OT_STYLE_VALUE_HEIGHT = UINT32_C(@as(c_int, 1));
pub const OT_STYLE_VALUE_MIN_WIDTH = UINT32_C(@as(c_int, 2));
pub const OT_STYLE_VALUE_MIN_HEIGHT = UINT32_C(@as(c_int, 3));
pub const OT_STYLE_VALUE_MAX_WIDTH = UINT32_C(@as(c_int, 4));
pub const OT_STYLE_VALUE_MAX_HEIGHT = UINT32_C(@as(c_int, 5));
pub const OT_STYLE_VALUE_FLEX_BASIS = UINT32_C(@as(c_int, 6));
pub const OT_STYLE_VALUE_MARGIN = UINT32_C(@as(c_int, 7));
pub const OT_STYLE_VALUE_PADDING = UINT32_C(@as(c_int, 8));
pub const OT_STYLE_VALUE_POSITION = UINT32_C(@as(c_int, 9));
pub const OT_STYLE_VALUE_GAP = UINT32_C(@as(c_int, 10));
pub const OT_DIMENSION_WIDTH = UINT32_C(@as(c_int, 0));
pub const OT_DIMENSION_HEIGHT = UINT32_C(@as(c_int, 1));
pub const OT_UNIT_UNDEFINED = UINT32_C(@as(c_int, 0));
pub const OT_UNIT_POINT = UINT32_C(@as(c_int, 1));
pub const OT_UNIT_PERCENT = UINT32_C(@as(c_int, 2));
pub const OT_UNIT_AUTO = UINT32_C(@as(c_int, 3));
pub const OT_EDGE_NONE = UINT32_C(@as(c_int, 0));
pub const OT_EDGE_LEFT = UINT32_C(@as(c_int, 0));
pub const OT_EDGE_TOP = UINT32_C(@as(c_int, 1));
pub const OT_EDGE_RIGHT = UINT32_C(@as(c_int, 2));
pub const OT_EDGE_BOTTOM = UINT32_C(@as(c_int, 3));
pub const OT_EDGE_START = UINT32_C(@as(c_int, 4));
pub const OT_EDGE_END = UINT32_C(@as(c_int, 5));
pub const OT_EDGE_HORIZONTAL = UINT32_C(@as(c_int, 6));
pub const OT_EDGE_VERTICAL = UINT32_C(@as(c_int, 7));
pub const OT_EDGE_ALL = UINT32_C(@as(c_int, 8));
pub const OT_GUTTER_COLUMN = UINT32_C(@as(c_int, 0));
pub const OT_GUTTER_ROW = UINT32_C(@as(c_int, 1));
pub const OT_GUTTER_ALL = UINT32_C(@as(c_int, 2));
pub const OT_DIRECTION_INHERIT = UINT32_C(@as(c_int, 0));
pub const OT_DIRECTION_LTR = UINT32_C(@as(c_int, 1));
pub const OT_DIRECTION_RTL = UINT32_C(@as(c_int, 2));
pub const OT_FLEX_DIRECTION_COLUMN = UINT32_C(@as(c_int, 0));
pub const OT_FLEX_DIRECTION_COLUMN_REVERSE = UINT32_C(@as(c_int, 1));
pub const OT_FLEX_DIRECTION_ROW = UINT32_C(@as(c_int, 2));
pub const OT_FLEX_DIRECTION_ROW_REVERSE = UINT32_C(@as(c_int, 3));
pub const OT_JUSTIFY_FLEX_START = UINT32_C(@as(c_int, 0));
pub const OT_JUSTIFY_CENTER = UINT32_C(@as(c_int, 1));
pub const OT_JUSTIFY_FLEX_END = UINT32_C(@as(c_int, 2));
pub const OT_JUSTIFY_SPACE_BETWEEN = UINT32_C(@as(c_int, 3));
pub const OT_JUSTIFY_SPACE_AROUND = UINT32_C(@as(c_int, 4));
pub const OT_JUSTIFY_SPACE_EVENLY = UINT32_C(@as(c_int, 5));
pub const OT_ALIGN_AUTO = UINT32_C(@as(c_int, 0));
pub const OT_ALIGN_FLEX_START = UINT32_C(@as(c_int, 1));
pub const OT_ALIGN_CENTER = UINT32_C(@as(c_int, 2));
pub const OT_ALIGN_FLEX_END = UINT32_C(@as(c_int, 3));
pub const OT_ALIGN_STRETCH = UINT32_C(@as(c_int, 4));
pub const OT_ALIGN_BASELINE = UINT32_C(@as(c_int, 5));
pub const OT_ALIGN_SPACE_BETWEEN = UINT32_C(@as(c_int, 6));
pub const OT_ALIGN_SPACE_AROUND = UINT32_C(@as(c_int, 7));
pub const OT_ALIGN_SPACE_EVENLY = UINT32_C(@as(c_int, 8));
pub const OT_POSITION_STATIC = UINT32_C(@as(c_int, 0));
pub const OT_POSITION_RELATIVE = UINT32_C(@as(c_int, 1));
pub const OT_POSITION_ABSOLUTE = UINT32_C(@as(c_int, 2));
pub const OT_FLEX_WRAP_NONE = UINT32_C(@as(c_int, 0));
pub const OT_FLEX_WRAP_WRAP = UINT32_C(@as(c_int, 1));
pub const OT_FLEX_WRAP_REVERSE = UINT32_C(@as(c_int, 2));
pub const OT_OVERFLOW_VISIBLE = UINT32_C(@as(c_int, 0));
pub const OT_OVERFLOW_HIDDEN = UINT32_C(@as(c_int, 1));
pub const OT_OVERFLOW_SCROLL = UINT32_C(@as(c_int, 2));
pub const OT_DISPLAY_FLEX = UINT32_C(@as(c_int, 0));
pub const OT_DISPLAY_NONE = UINT32_C(@as(c_int, 1));
pub const OT_BOX_SIZING_BORDER_BOX = UINT32_C(@as(c_int, 0));
pub const OT_BOX_SIZING_CONTENT_BOX = UINT32_C(@as(c_int, 1));
pub const OT_LAYOUT_MODE_FLEX = UINT32_C(@as(c_int, 0));
pub const OT_LAYOUT_MODE_LIST = UINT32_C(@as(c_int, 1));
pub const OT_DISPLAY_CONTENTS = UINT32_C(@as(c_int, 2));
pub const OT_YOGA_ERRATA_NONE = UINT32_C(@as(c_int, 0));
pub const OT_YOGA_ERRATA_STRETCH_FLEX_BASIS = UINT32_C(@as(c_int, 1));
pub const OT_YOGA_ERRATA_ABSOLUTE_POSITION_WITHOUT_INSETS_EXCLUDES_PADDING = UINT32_C(@as(c_int, 2));
pub const OT_YOGA_ERRATA_ABSOLUTE_PERCENT_AGAINST_INNER_SIZE = UINT32_C(@as(c_int, 4));
pub const OT_YOGA_ERRATA_ALL = UINT32_C(__helpers.promoteIntLiteral(c_int, 2147483647, .decimal));
pub const OT_YOGA_ERRATA_CLASSIC = UINT32_C(__helpers.promoteIntLiteral(c_int, 2147483646, .decimal));
pub const OT_YOGA_EXPERIMENTAL_FEATURE_WEB_FLEX_BASIS = UINT32_C(@as(c_int, 0));
pub const OT_YOGA_LOG_LEVEL_ERROR = UINT32_C(@as(c_int, 0));
pub const OT_YOGA_LOG_LEVEL_WARN = UINT32_C(@as(c_int, 1));
pub const OT_YOGA_LOG_LEVEL_INFO = UINT32_C(@as(c_int, 2));
pub const OT_YOGA_LOG_LEVEL_DEBUG = UINT32_C(@as(c_int, 3));
pub const OT_YOGA_LOG_LEVEL_VERBOSE = UINT32_C(@as(c_int, 4));
pub const OT_YOGA_LOG_LEVEL_FATAL = UINT32_C(@as(c_int, 5));
pub const OT_YOGA_NODE_TYPE_DEFAULT = UINT32_C(@as(c_int, 0));
pub const OT_YOGA_NODE_TYPE_TEXT = UINT32_C(@as(c_int, 1));
pub const OT_STYLE_ENUM_DIRECTION_MAX = OT_DIRECTION_RTL;
pub const OT_STYLE_ENUM_FLEX_DIRECTION_MAX = OT_FLEX_DIRECTION_ROW_REVERSE;
pub const OT_STYLE_ENUM_JUSTIFY_CONTENT_MAX = OT_JUSTIFY_SPACE_EVENLY;
pub const OT_STYLE_ENUM_ALIGN_CONTENT_MAX = OT_ALIGN_SPACE_EVENLY;
pub const OT_STYLE_ENUM_ALIGN_ITEMS_MAX = OT_ALIGN_SPACE_EVENLY;
pub const OT_STYLE_ENUM_ALIGN_SELF_MAX = OT_ALIGN_SPACE_EVENLY;
pub const OT_STYLE_ENUM_POSITION_TYPE_MAX = OT_POSITION_ABSOLUTE;
pub const OT_STYLE_ENUM_FLEX_WRAP_MAX = OT_FLEX_WRAP_REVERSE;
pub const OT_STYLE_ENUM_OVERFLOW_MAX = OT_OVERFLOW_SCROLL;
pub const OT_STYLE_ENUM_DISPLAY_MAX = OT_DISPLAY_NONE;
pub const OT_STYLE_ENUM_BOX_SIZING_MAX = OT_BOX_SIZING_CONTENT_BOX;
pub const OT_STYLE_ENUM_LAYOUT_MODE_MAX = OT_LAYOUT_MODE_LIST;
pub const OT_MEASURE_UNDEFINED = UINT32_C(@as(c_int, 0));
pub const OT_MEASURE_EXACTLY = UINT32_C(@as(c_int, 1));
pub const OT_MEASURE_AT_MOST = UINT32_C(@as(c_int, 2));
pub const OT_LAYOUT_PUBLIC = UINT32_C(@as(c_int, 0));
pub const OT_LAYOUT_YOGA = UINT32_C(@as(c_int, 1));
pub const OT_LAYOUT_PAINT = UINT32_C(@as(c_int, 2));
pub const OT_LAYOUT_CONTENT = UINT32_C(@as(c_int, 3));
pub const OT_BORDER_NONE = UINT32_C(@as(c_int, 0));
pub const OT_BORDER_LEFT = UINT32_C(@as(c_int, 1));
pub const OT_BORDER_BOTTOM = UINT32_C(@as(c_int, 2));
pub const OT_BORDER_RIGHT = UINT32_C(@as(c_int, 4));
pub const OT_BORDER_TOP = UINT32_C(@as(c_int, 8));
pub const OT_BORDER_ALL = UINT32_C(@as(c_int, 15));
pub const OT_BORDER_SINGLE = UINT32_C(@as(c_int, 0));
pub const OT_BORDER_DOUBLE = UINT32_C(@as(c_int, 1));
pub const OT_BORDER_ROUNDED = UINT32_C(@as(c_int, 2));
pub const OT_BORDER_HEAVY = UINT32_C(@as(c_int, 3));
pub const OT_COLOR_RGB = UINT32_C(@as(c_int, 0));
pub const OT_COLOR_INDEXED = UINT32_C(@as(c_int, 1));
pub const OT_COLOR_DEFAULT = UINT32_C(@as(c_int, 2));
pub const OT_COLOR_CHANNEL_MASK = UINT32_C(@as(c_int, 255));
pub const OT_COLOR_META_SHIFT = UINT32_C(@as(c_int, 8));
pub const OT_COLOR_ANSI_0 = UINT32_C(@as(c_int, 0x000000));
pub const OT_COLOR_ANSI_1 = UINT32_C(__helpers.promoteIntLiteral(c_int, 0x800000, .hex));
pub const OT_COLOR_ANSI_2 = UINT32_C(__helpers.promoteIntLiteral(c_int, 0x008000, .hex));
pub const OT_COLOR_ANSI_3 = UINT32_C(__helpers.promoteIntLiteral(c_int, 0x808000, .hex));
pub const OT_COLOR_ANSI_4 = UINT32_C(@as(c_int, 0x000080));
pub const OT_COLOR_ANSI_5 = UINT32_C(__helpers.promoteIntLiteral(c_int, 0x800080, .hex));
pub const OT_COLOR_ANSI_6 = UINT32_C(__helpers.promoteIntLiteral(c_int, 0x008080, .hex));
pub const OT_COLOR_ANSI_7 = UINT32_C(__helpers.promoteIntLiteral(c_int, 0xC0C0C0, .hex));
pub const OT_COLOR_ANSI_8 = UINT32_C(__helpers.promoteIntLiteral(c_int, 0x808080, .hex));
pub const OT_COLOR_ANSI_9 = UINT32_C(__helpers.promoteIntLiteral(c_int, 0xFF0000, .hex));
pub const OT_COLOR_ANSI_10 = UINT32_C(__helpers.promoteIntLiteral(c_int, 0x00FF00, .hex));
pub const OT_COLOR_ANSI_11 = UINT32_C(__helpers.promoteIntLiteral(c_int, 0xFFFF00, .hex));
pub const OT_COLOR_ANSI_12 = UINT32_C(@as(c_int, 0x0000FF));
pub const OT_COLOR_ANSI_13 = UINT32_C(__helpers.promoteIntLiteral(c_int, 0xFF00FF, .hex));
pub const OT_COLOR_ANSI_14 = UINT32_C(__helpers.promoteIntLiteral(c_int, 0x00FFFF, .hex));
pub const OT_COLOR_ANSI_15 = UINT32_C(__helpers.promoteIntLiteral(c_int, 0xFFFFFF, .hex));
pub const OT_COLOR_CUBE_BASE = UINT32_C(@as(c_int, 55));
pub const OT_COLOR_CUBE_STEP = UINT32_C(@as(c_int, 40));
pub const OT_COLOR_GRAY_BASE = UINT32_C(@as(c_int, 8));
pub const OT_COLOR_GRAY_STEP = UINT32_C(@as(c_int, 10));
pub const OT_ATTR_BOLD = UINT32_C(@as(c_int, 1));
pub const OT_ATTR_DIM = UINT32_C(@as(c_int, 2));
pub const OT_ATTR_ITALIC = UINT32_C(@as(c_int, 4));
pub const OT_ATTR_UNDERLINE = UINT32_C(@as(c_int, 8));
pub const OT_ATTR_BLINK = UINT32_C(@as(c_int, 16));
pub const OT_ATTR_INVERSE = UINT32_C(@as(c_int, 32));
pub const OT_ATTR_HIDDEN = UINT32_C(@as(c_int, 64));
pub const OT_ATTR_STRIKETHROUGH = UINT32_C(@as(c_int, 128));
pub const OT_ATTR_BASE_MASK = UINT32_C(@as(c_int, 255));
pub const OT_ATTR_LINK_SHIFT = UINT32_C(@as(c_int, 8));
pub const OT_ATTR_LINK_MASK = UINT32_C(__helpers.promoteIntLiteral(c_int, 0xFFFFFF, .hex));
pub const OT_SCENE_TEXT_SELECTION_RESET = UINT32_C(@as(c_int, 0));
pub const OT_SCENE_TEXT_SELECTION_SET = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_TEXT_SELECTION_UPDATE = UINT32_C(@as(c_int, 2));
pub const OT_SCENE_TEXT_SELECTION_COLORS = UINT32_C(@as(c_int, 3));
pub const OT_SCENE_TEXT_SELECTION_CELL = UINT32_C(@as(c_int, 0));
pub const OT_SCENE_TEXT_SELECTION_WORD = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_TEXT_SELECTION_LINE = UINT32_C(@as(c_int, 2));
pub const OT_SCENE_TEXT_SELECTION_BACKGROUND = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_TEXT_SELECTION_FOREGROUND = UINT32_C(@as(c_int, 2));
pub const OT_SCENE_TEXT_FOREGROUND = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_TEXT_BACKGROUND = UINT32_C(@as(c_int, 2));
pub const OT_SCENE_TEXT_LINK = UINT32_C(@as(c_int, 4));
pub const OT_SCENE_MUTATIONS_MAX = UINT32_C(@as(c_int, 4096));
pub const OT_SCENE_FULL_PATH_FORCED = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_FULL_PATH_SCREEN = UINT32_C(@as(c_int, 2));
pub const OT_SCENE_FULL_PATH_IMAGES = UINT32_C(@as(c_int, 4));
pub const OT_SCENE_FULL_PATH_TAINTED = UINT32_C(@as(c_int, 8));
pub const OT_SCENE_FULL_PATH_UNRETAINED = UINT32_C(@as(c_int, 16));
pub const OT_SCENE_FULL_PATH_OPTIONS = UINT32_C(@as(c_int, 32));
pub const OT_SCENE_FULL_PATH_NON_LOCAL = UINT32_C(@as(c_int, 64));
pub const OT_CURSOR_STYLE_BLOCK = UINT32_C(@as(c_int, 0));
pub const OT_CURSOR_STYLE_LINE = UINT32_C(@as(c_int, 1));
pub const OT_CURSOR_STYLE_UNDERLINE = UINT32_C(@as(c_int, 2));
pub const OT_CURSOR_STYLE_DEFAULT = UINT32_C(@as(c_int, 3));
pub const OT_SCENE_HOOK_UPDATE = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_HOOK_RESIZE = UINT32_C(@as(c_int, 2));
pub const OT_SCENE_HOOK_LAYOUT_CHANGED = UINT32_C(@as(c_int, 4));
pub const OT_SCENE_HOOK_RENDER_BEFORE = UINT32_C(@as(c_int, 8));
pub const OT_SCENE_HOOK_RENDER_AFTER = UINT32_C(@as(c_int, 16));
pub const OT_SCENE_HOOK_RENDER_SELF = UINT32_C(@as(c_int, 32));
pub const OT_SCENE_HOOK_IDLE_UPDATE = UINT32_C(@as(c_int, 64));
pub const OT_SCENE_HOOK_SCROLL = UINT32_C(@as(c_int, 128));
pub const OT_SCENE_FRAME_DONE = UINT32_C(@as(c_int, 0));
pub const OT_SCENE_FRAME_UPDATE = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_FRAME_RESIZE = UINT32_C(@as(c_int, 2));
pub const OT_SCENE_FRAME_LAYOUT_CHANGED = UINT32_C(@as(c_int, 3));
pub const OT_SCENE_FRAME_RECORD = UINT32_C(@as(c_int, 4));
pub const OT_SCENE_FRAME_SCROLL = UINT32_C(@as(c_int, 5));
pub const OT_SCENE_GEOMETRY_PAINT = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_GEOMETRY_PUBLIC = UINT32_C(@as(c_int, 2));
pub const OT_SCENE_PROPERTY_Z_INDEX = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_PROPERTY_OPACITY = UINT32_C(@as(c_int, 2));
pub const OT_SCENE_PROPERTY_TRANSLATE_X = UINT32_C(@as(c_int, 4));
pub const OT_SCENE_PROPERTY_TRANSLATE_Y = UINT32_C(@as(c_int, 8));
pub const OT_SCENE_PROPERTY_BORDER = UINT32_C(@as(c_int, 16));
pub const OT_SCENE_PROPERTY_SHOULD_FILL = UINT32_C(@as(c_int, 32));
pub const OT_SCENE_PROPERTY_BACKGROUND = UINT32_C(@as(c_int, 64));
pub const OT_SCENE_PROPERTY_BORDER_COLOR = UINT32_C(@as(c_int, 128));
pub const OT_SCENE_PROPERTY_BORDER_STYLE = UINT32_C(@as(c_int, 256));
pub const OT_SCENE_PROPERTY_FOCUSABLE = UINT32_C(@as(c_int, 512));
pub const OT_SCENE_PROPERTY_FOCUSED_BORDER_COLOR = UINT32_C(@as(c_int, 1024));
pub const OT_SCENE_PROPERTY_STYLE = UINT32_C(@as(c_int, 2048));
pub const OT_SCENE_PROPERTY_RESET_BORDER_CHARACTERS = UINT32_C(@as(c_int, 4096));
pub const OT_SCENE_PROPERTY_RECORD_MAX = UINT32_C(@as(c_int, 88));
pub const OT_SCENE_PROPERTY_BYTES_MAX = OT_SCENE_MUTATIONS_MAX * OT_SCENE_PROPERTY_RECORD_MAX;
pub const OT_SCENE_SCROLL_X = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_SCROLL_Y = UINT32_C(@as(c_int, 2));
pub const OT_SCENE_SCROLL_FOLLOW_NONE = UINT32_C(@as(c_int, 0));
pub const OT_SCENE_SCROLL_FOLLOW_TOP = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_SCROLL_FOLLOW_BOTTOM = UINT32_C(@as(c_int, 2));
pub const OT_SCENE_SCROLL_FOLLOW_LEFT = UINT32_C(@as(c_int, 3));
pub const OT_SCENE_SCROLL_FOLLOW_RIGHT = UINT32_C(@as(c_int, 4));
pub const OT_SCENE_SCROLL_FILL_WRAPPER = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_SCROLL_FILL_VIEWPORT = UINT32_C(@as(c_int, 2));
pub const OT_SCENE_SCROLL_FILL_CONTENT = UINT32_C(@as(c_int, 4));
pub const OT_SCENE_SCROLL_BAR_AUTO = UINT32_C(@as(c_int, 0));
pub const OT_SCENE_SCROLL_BAR_ALWAYS = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_SCROLL_BAR_NEVER = UINT32_C(@as(c_int, 2));
pub const OT_SCENE_SCROLL_BAR_INSET = UINT32_C(@as(c_int, 0));
pub const OT_SCENE_SCROLL_BAR_OVERLAY = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_SCROLL_RELATIVE_X = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_SCROLL_RELATIVE_Y = UINT32_C(@as(c_int, 2));
pub const OT_SCENE_SCROLL_REAPPLY = UINT32_C(@as(c_int, 4));
pub const OT_SCENE_SCROLL_REQUEST_INTO_VIEW = UINT32_C(@as(c_int, 0));
pub const OT_SCENE_SCROLL_REQUEST_ANCHOR = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_SCROLL_REQUEST_LAYOUT = UINT32_C(@as(c_int, 2));
pub const OT_SCENE_SCROLL_ALIGN_NEAREST = UINT32_C(@as(c_int, 0));
pub const OT_SCENE_SCROLL_ALIGN_START = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_SCROLL_ALIGN_END = UINT32_C(@as(c_int, 2));
pub const OT_SCENE_SCROLL_PADDING_MAX = UINT32_C(__helpers.promoteIntLiteral(c_int, 65535, .decimal));
pub const OT_SCENE_SCROLL_CHANGED_OFFSET_X = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_SCROLL_CHANGED_OFFSET_Y = UINT32_C(@as(c_int, 2));
pub const OT_SCENE_SCROLL_CHANGED_CONTENT = UINT32_C(@as(c_int, 4));
pub const OT_SCENE_SCROLL_CHANGED_VIEWPORT = UINT32_C(@as(c_int, 8));
pub const OT_SCENE_SCROLL_CHANGED_LAYOUT = UINT32_C(@as(c_int, 16));
pub const OT_SCENE_DEBUG_FULL_FRAME = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_DEBUG_VERIFY = UINT32_C(@as(c_int, 2));
pub const OT_SESSION_OPEN = UINT32_C(@as(c_int, 0));
pub const OT_SESSION_CLOSING = UINT32_C(@as(c_int, 1));
pub const OT_SESSION_CLOSED_STATE = UINT32_C(@as(c_int, 2));
pub const OT_SESSION_FAILED = UINT32_C(@as(c_int, 3));
pub const OT_SESSION_CANCELLED_STATE = UINT32_C(@as(c_int, 4));
pub const OT_SESSION_REMOTE_AUTO = UINT32_C(@as(c_int, 0));
pub const OT_SESSION_REMOTE_LOCAL = UINT32_C(@as(c_int, 1));
pub const OT_SESSION_REMOTE_REMOTE = UINT32_C(@as(c_int, 2));
pub const OT_SESSION_ENV_ENTRIES_MAX = UINT32_C(@as(c_int, 256));
pub const OT_SESSION_ENV_BYTES_MAX = UINT32_C(__helpers.promoteIntLiteral(c_int, 65536, .decimal));
pub const OT_RENDER_PRESENTED = UINT32_C(@as(c_int, 0));
pub const OT_RENDER_PENDING = UINT32_C(@as(c_int, 1));
pub const OT_RENDER_SKIPPED = UINT32_C(@as(c_int, 2));
pub const OT_RENDER_FAILED = UINT32_C(@as(c_int, 3));
pub const OT_SPLIT_SNAPSHOTS_MAX = UINT32_C(@as(c_int, 64));
pub const OT_SESSION_BUFFER_CURRENT = UINT32_C(@as(c_int, 0));
pub const OT_SESSION_BUFFER_NEXT = UINT32_C(@as(c_int, 1));
pub const OT_WIDTH_METHOD_WCWIDTH = UINT32_C(@as(c_int, 0));
pub const OT_WIDTH_METHOD_UNICODE = UINT32_C(@as(c_int, 1));
pub const OT_WIDTH_METHOD_NO_ZWJ = UINT32_C(@as(c_int, 2));
pub const OT_WIDTH_METHOD_UNICODE_WIDE = UINT32_C(@as(c_int, 3));
pub const OT_BUFFER_RESPECT_ALPHA = UINT32_C(@as(c_int, 1));
pub const OT_EMBEDDED_TERMINAL_CURSOR_BAR = UINT32_C(@as(c_int, 0));
pub const OT_EMBEDDED_TERMINAL_CURSOR_BLOCK = UINT32_C(@as(c_int, 1));
pub const OT_EMBEDDED_TERMINAL_CURSOR_UNDERLINE = UINT32_C(@as(c_int, 2));
pub const OT_EMBEDDED_TERMINAL_CURSOR_BLOCK_HOLLOW = UINT32_C(@as(c_int, 3));
pub const OT_EMBEDDED_TERMINAL_MOD_SHIFT = UINT32_C(@as(c_int, 1));
pub const OT_EMBEDDED_TERMINAL_MOD_CTRL = UINT32_C(@as(c_int, 2));
pub const OT_EMBEDDED_TERMINAL_MOD_ALT = UINT32_C(@as(c_int, 4));
pub const OT_EMBEDDED_TERMINAL_MOD_SUPER = UINT32_C(@as(c_int, 8));
pub const OT_EMBEDDED_TERMINAL_MOD_CAPS_LOCK = UINT32_C(@as(c_int, 16));
pub const OT_EMBEDDED_TERMINAL_MOD_NUM_LOCK = UINT32_C(@as(c_int, 32));
pub const OT_EMBEDDED_TERMINAL_KEY_RELEASE = UINT32_C(@as(c_int, 0));
pub const OT_EMBEDDED_TERMINAL_KEY_PRESS = UINT32_C(@as(c_int, 1));
pub const OT_EMBEDDED_TERMINAL_KEY_REPEAT = UINT32_C(@as(c_int, 2));
pub const OT_EMBEDDED_TERMINAL_MOUSE_PRESS = UINT32_C(@as(c_int, 0));
pub const OT_EMBEDDED_TERMINAL_MOUSE_RELEASE = UINT32_C(@as(c_int, 1));
pub const OT_EMBEDDED_TERMINAL_MOUSE_MOTION = UINT32_C(@as(c_int, 2));
pub const OT_EMBEDDED_TERMINAL_BUTTON_NONE = INT32_C(-@as(c_int, 1));
pub const OT_EMBEDDED_TERMINAL_BUTTON_UNKNOWN = INT32_C(@as(c_int, 0));
pub const OT_EMBEDDED_TERMINAL_BUTTON_LEFT = INT32_C(@as(c_int, 1));
pub const OT_EMBEDDED_TERMINAL_BUTTON_RIGHT = INT32_C(@as(c_int, 2));
pub const OT_EMBEDDED_TERMINAL_BUTTON_MIDDLE = INT32_C(@as(c_int, 3));
pub const OT_EMBEDDED_TERMINAL_BUTTON_FOUR = INT32_C(@as(c_int, 4));
pub const OT_EMBEDDED_TERMINAL_BUTTON_FIVE = INT32_C(@as(c_int, 5));
pub const OT_EMBEDDED_TERMINAL_BUTTON_SIX = INT32_C(@as(c_int, 6));
pub const OT_EMBEDDED_TERMINAL_BUTTON_SEVEN = INT32_C(@as(c_int, 7));
pub const OT_EMBEDDED_TERMINAL_INPUT_BYTES_MAX = UINT32_C(__helpers.promoteIntLiteral(c_int, 1048576, .decimal));
pub const OT_EMBEDDED_TERMINAL_INVALIDATE = UINT32_C(@as(c_int, 0));
pub const OT_EMBEDDED_TERMINAL_SCROLL = UINT32_C(@as(c_int, 1));
pub const OT_EMBEDDED_TERMINAL_CLEAR_SELECTION = UINT32_C(@as(c_int, 2));
pub const OT_EMBEDDED_TERMINAL_SET_TRANSPARENT_BACKGROUND = UINT32_C(@as(c_int, 3));
pub const OT_EMBEDDED_TERMINAL_RESPONSE_BYTES_MAX = UINT32_C(__helpers.promoteIntLiteral(c_int, 1048576, .decimal));
pub const OT_EDIT_BUFFER_FOLLOW_SESSION_WIDTH = UINT32_C(@as(c_int, 1));
pub const OT_EDIT_CURSOR_CHANGED = UINT32_C(@as(c_int, 1));
pub const OT_EDIT_CONTENT_CHANGED = UINT32_C(@as(c_int, 2));
pub const OT_EDIT_HISTORY_CURSOR_CHANGED = UINT32_C(@as(c_int, 4));
pub const OT_MOUSE_POINTER_AUTO = UINT32_C(@as(c_int, 0));
pub const OT_MOUSE_POINTER_DEFAULT = UINT32_C(@as(c_int, 1));
pub const OT_MOUSE_POINTER_NONE = UINT32_C(@as(c_int, 2));
pub const OT_MOUSE_POINTER_CONTEXT_MENU = UINT32_C(@as(c_int, 3));
pub const OT_MOUSE_POINTER_HELP = UINT32_C(@as(c_int, 4));
pub const OT_MOUSE_POINTER_POINTER = UINT32_C(@as(c_int, 5));
pub const OT_MOUSE_POINTER_PROGRESS = UINT32_C(@as(c_int, 6));
pub const OT_MOUSE_POINTER_WAIT = UINT32_C(@as(c_int, 7));
pub const OT_MOUSE_POINTER_CELL = UINT32_C(@as(c_int, 8));
pub const OT_MOUSE_POINTER_CROSSHAIR = UINT32_C(@as(c_int, 9));
pub const OT_MOUSE_POINTER_TEXT = UINT32_C(@as(c_int, 10));
pub const OT_MOUSE_POINTER_VERTICAL_TEXT = UINT32_C(@as(c_int, 11));
pub const OT_MOUSE_POINTER_ALIAS = UINT32_C(@as(c_int, 12));
pub const OT_MOUSE_POINTER_COPY = UINT32_C(@as(c_int, 13));
pub const OT_MOUSE_POINTER_MOVE = UINT32_C(@as(c_int, 14));
pub const OT_MOUSE_POINTER_NO_DROP = UINT32_C(@as(c_int, 15));
pub const OT_MOUSE_POINTER_NOT_ALLOWED = UINT32_C(@as(c_int, 16));
pub const OT_MOUSE_POINTER_GRAB = UINT32_C(@as(c_int, 17));
pub const OT_MOUSE_POINTER_GRABBING = UINT32_C(@as(c_int, 18));
pub const OT_MOUSE_POINTER_ALL_SCROLL = UINT32_C(@as(c_int, 19));
pub const OT_MOUSE_POINTER_COL_RESIZE = UINT32_C(@as(c_int, 20));
pub const OT_MOUSE_POINTER_ROW_RESIZE = UINT32_C(@as(c_int, 21));
pub const OT_MOUSE_POINTER_N_RESIZE = UINT32_C(@as(c_int, 22));
pub const OT_MOUSE_POINTER_E_RESIZE = UINT32_C(@as(c_int, 23));
pub const OT_MOUSE_POINTER_S_RESIZE = UINT32_C(@as(c_int, 24));
pub const OT_MOUSE_POINTER_W_RESIZE = UINT32_C(@as(c_int, 25));
pub const OT_MOUSE_POINTER_NE_RESIZE = UINT32_C(@as(c_int, 26));
pub const OT_MOUSE_POINTER_NW_RESIZE = UINT32_C(@as(c_int, 27));
pub const OT_MOUSE_POINTER_SE_RESIZE = UINT32_C(@as(c_int, 28));
pub const OT_MOUSE_POINTER_SW_RESIZE = UINT32_C(@as(c_int, 29));
pub const OT_MOUSE_POINTER_EW_RESIZE = UINT32_C(@as(c_int, 30));
pub const OT_MOUSE_POINTER_NS_RESIZE = UINT32_C(@as(c_int, 31));
pub const OT_MOUSE_POINTER_NESW_RESIZE = UINT32_C(@as(c_int, 32));
pub const OT_MOUSE_POINTER_NWSE_RESIZE = UINT32_C(@as(c_int, 33));
pub const OT_MOUSE_POINTER_ZOOM_IN = UINT32_C(@as(c_int, 34));
pub const OT_MOUSE_POINTER_ZOOM_OUT = UINT32_C(@as(c_int, 35));
pub const OT_MOUSE_POINTER_MAX = OT_MOUSE_POINTER_ZOOM_OUT;
pub const OT_MOUSE_POINTER_UNCHANGED = UINT32_C(__helpers.promoteIntLiteral(c_int, 0xFFFFFFFF, .hex));
pub const OT_EDIT_DELETE_FORWARD = UINT32_C(@as(c_int, 0));
pub const OT_EDIT_BACKSPACE = UINT32_C(@as(c_int, 1));
pub const OT_EDIT_NEW_LINE = UINT32_C(@as(c_int, 2));
pub const OT_EDIT_DELETE_LINE = UINT32_C(@as(c_int, 3));
pub const OT_EDIT_MOVE_LEFT = UINT32_C(@as(c_int, 4));
pub const OT_EDIT_MOVE_RIGHT = UINT32_C(@as(c_int, 5));
pub const OT_EDIT_MOVE_UP = UINT32_C(@as(c_int, 6));
pub const OT_EDIT_MOVE_DOWN = UINT32_C(@as(c_int, 7));
pub const OT_EDIT_GOTO_LINE = UINT32_C(@as(c_int, 8));
pub const OT_EDIT_CURSOR_OFFSET = UINT32_C(@as(c_int, 9));
pub const OT_EDIT_CLEAR = UINT32_C(@as(c_int, 10));
pub const OT_EDIT_CLEAR_HISTORY = UINT32_C(@as(c_int, 11));
pub const OT_EDIT_DEBUG_ROPE = UINT32_C(@as(c_int, 12));
pub const OT_EDIT_CURSOR_OFFSET_ATOMIC = UINT32_C(@as(c_int, 13));
pub const OT_EDIT_KEEP_OUTSIDE = UINT32_C(@as(c_int, 14));
pub const OT_EDIT_ATOMIC = UINT32_C(@as(c_int, 1));
pub const OT_EDIT_POSITION_CURSOR = UINT32_C(@as(c_int, 0));
pub const OT_EDIT_POSITION_NEXT_WORD = UINT32_C(@as(c_int, 1));
pub const OT_EDIT_POSITION_PREV_WORD = UINT32_C(@as(c_int, 2));
pub const OT_EDIT_POSITION_EOL = UINT32_C(@as(c_int, 3));
pub const OT_EDIT_POSITION_OFFSET = UINT32_C(@as(c_int, 4));
pub const OT_EDIT_POSITION_COORDS = UINT32_C(@as(c_int, 5));
pub const OT_EDIT_POSITION_LINE_START = UINT32_C(@as(c_int, 6));
pub const OT_EDIT_POSITION_END = UINT32_C(@as(c_int, 7));
pub const OT_EDIT_POSITION_PREV_CHAR = UINT32_C(@as(c_int, 8));
pub const OT_EDIT_BYTE_TO_CELL = UINT32_C(@as(c_int, 0));
pub const OT_EDIT_CELL_TO_BYTE = UINT32_C(@as(c_int, 1));
pub const OT_EDIT_UTF16_TO_CELL = UINT32_C(@as(c_int, 2));
pub const OT_EDIT_CELL_TO_UTF16 = UINT32_C(@as(c_int, 3));
pub const OT_EDITOR_STYLE_FOREGROUND = UINT32_C(@as(c_int, 1));
pub const OT_EDITOR_STYLE_BACKGROUND = UINT32_C(@as(c_int, 2));
pub const OT_EDITOR_STYLE_ATTRIBUTES = UINT32_C(@as(c_int, 4));
pub const OT_EDITOR_STYLE_ATTRIBUTE_MASK = UINT32_C(@as(c_int, 8));
pub const OT_EDIT_HIGHLIGHT_ADD_LINE = UINT32_C(@as(c_int, 0));
pub const OT_EDIT_HIGHLIGHT_ADD_RANGE = UINT32_C(@as(c_int, 1));
pub const OT_EDIT_HIGHLIGHT_REMOVE_REF = UINT32_C(@as(c_int, 2));
pub const OT_EDIT_HIGHLIGHT_CLEAR_LINE = UINT32_C(@as(c_int, 3));
pub const OT_EDIT_HIGHLIGHT_CLEAR_ALL = UINT32_C(@as(c_int, 4));
pub const OT_STYLE_RUN_FLAG = UINT32_C(__helpers.promoteIntLiteral(c_int, 0x80000000, .hex));
pub const OT_GROUP_SET_NAME_COUNT_MAX = UINT32_C(@as(c_int, 16));
pub const OT_GROUP_SET_NAME_BYTE_COUNT_MAX = UINT32_C(@as(c_int, 64));
pub const OT_EDIT_MARK_ADD = UINT32_C(@as(c_int, 0));
pub const OT_EDIT_MARK_REMOVE = UINT32_C(@as(c_int, 1));
pub const OT_EDIT_MARK_CLEAR = UINT32_C(@as(c_int, 2));
pub const OT_EDIT_MARK_ATOMIC = UINT32_C(@as(c_int, 1));
pub const OT_EDIT_MARK_STYLE_VALUE = UINT32_C(@as(c_int, 2));
pub const OT_EDIT_MARK_ANY_KIND = UINT32_C(__helpers.promoteIntLiteral(c_int, 0xFFFFFFFF, .hex));
pub const OT_MD_CONCEAL = UINT32_C(@as(c_int, 1));
pub const OT_MD_HYPERLINKS = UINT32_C(@as(c_int, 2));
pub const OT_MD_MATH = UINT32_C(@as(c_int, 4));
pub const OT_MD_HOOK = UINT32_C(@as(c_int, 8));
pub const OT_MD_HOOK_FILTER_BYTE_COUNT_MAX = UINT32_C(@as(c_int, 256));
pub const OT_MD_PARAGRAPH = UINT32_C(@as(c_int, 0));
pub const OT_MD_HEADING = UINT32_C(@as(c_int, 1));
pub const OT_MD_CODE = UINT32_C(@as(c_int, 2));
pub const OT_MD_HTML = UINT32_C(@as(c_int, 3));
pub const OT_MD_RULE = UINT32_C(@as(c_int, 4));
pub const OT_MD_TABLE = UINT32_C(@as(c_int, 5));
pub const OT_MD_TABLE_ROW = UINT32_C(@as(c_int, 6));
pub const OT_MD_TABLE_CELL = UINT32_C(@as(c_int, 7));
pub const OT_MD_QUOTE = UINT32_C(@as(c_int, 8));
pub const OT_MD_LIST = UINT32_C(@as(c_int, 9));
pub const OT_MD_ITEM = UINT32_C(@as(c_int, 10));
pub const OT_MD_BLOCK_CLOSED = UINT32_C(@as(c_int, 1));
pub const OT_MD_BLOCK_SETEXT = UINT32_C(@as(c_int, 2));
pub const OT_MD_BLOCK_ORDERED = UINT32_C(@as(c_int, 4));
pub const OT_MD_BLOCK_TIGHT = UINT32_C(@as(c_int, 8));
pub const OT_MD_BLOCK_TASK = UINT32_C(@as(c_int, 16));
pub const OT_MD_BLOCK_CHECKED = UINT32_C(@as(c_int, 32));
pub const OT_MD_BLOCK_BLANK_AFTER = UINT32_C(@as(c_int, 64));
pub const OT_MD_BLOCK_FENCED = UINT32_C(@as(c_int, 128));
pub const OT_MD_BLOCK_HOOKED = UINT32_C(@as(c_int, 256));
pub const OT_MD_BLOCK_MATH = UINT32_C(@as(c_int, 512));
pub const OT_MD_BLOCK_HEADER = UINT32_C(@as(c_int, 1024));
pub const OT_MD_BLOCK_OPEN = UINT32_C(@as(c_int, 2048));
pub const OT_MD_BLOCK_ALIGN_LEFT = UINT32_C(@as(c_int, 4096));
pub const OT_MD_BLOCK_ALIGN_RIGHT = UINT32_C(@as(c_int, 8192));
pub const OT_MD_SPAN_CODE = UINT32_C(@as(c_int, 1));
pub const OT_MD_SPAN_MATH = UINT32_C(@as(c_int, 2));
pub const OT_EDITOR_MOVE_UP = UINT32_C(@as(c_int, 0));
pub const OT_EDITOR_MOVE_DOWN = UINT32_C(@as(c_int, 1));
pub const OT_EDITOR_GOTO_LINE_END = UINT32_C(@as(c_int, 2));
pub const OT_EDITOR_DELETE_SELECTION = UINT32_C(@as(c_int, 3));
pub const OT_EDITOR_CURSOR_OFFSET = UINT32_C(@as(c_int, 4));
pub const OT_EDITOR_WRAP_MODE = UINT32_C(@as(c_int, 5));
pub const OT_EDITOR_TAB_INDICATOR = UINT32_C(@as(c_int, 6));
pub const OT_EDITOR_SELECT_SET = UINT32_C(@as(c_int, 0));
pub const OT_EDITOR_SELECT_UPDATE = UINT32_C(@as(c_int, 1));
pub const OT_EDITOR_SELECT_RESET = UINT32_C(@as(c_int, 2));
pub const OT_EDITOR_SELECT_LOCAL = UINT32_C(@as(c_int, 3));
pub const OT_EDITOR_SELECT_LOCAL_UPDATE = UINT32_C(@as(c_int, 4));
pub const OT_EDITOR_SELECT_LOCAL_RESET = UINT32_C(@as(c_int, 5));
pub const OT_EDITOR_SELECT_CELL = UINT32_C(@as(c_int, 6));
pub const OT_EDITOR_SELECT_OCCUPANCY = UINT32_C(@as(c_int, 7));
pub const OT_EDITOR_SELECT_INCLUSIVE = UINT32_C(@as(c_int, 8));
pub const OT_EDITOR_SELECT_COLORS = UINT32_C(@as(c_int, 9));
pub const OT_SELECT_DOCUMENT_SET = OT_EDITOR_SELECT_SET;
pub const OT_SELECT_DOCUMENT_UPDATE = OT_EDITOR_SELECT_UPDATE;
pub const OT_SELECT_DOCUMENT_RESET = OT_EDITOR_SELECT_RESET;
pub const OT_SELECT_VIEWPORT_SET = OT_EDITOR_SELECT_LOCAL;
pub const OT_SELECT_VIEWPORT_UPDATE = OT_EDITOR_SELECT_LOCAL_UPDATE;
pub const OT_SELECT_VIEWPORT_RESET = OT_EDITOR_SELECT_LOCAL_RESET;
pub const OT_SELECTION_CELL = UINT32_C(@as(c_int, 0));
pub const OT_SELECTION_WORD = UINT32_C(@as(c_int, 1));
pub const OT_SELECTION_LINE = UINT32_C(@as(c_int, 2));
pub const OT_SELECTION_OCCUPANCY_CELL = UINT32_C(@as(c_int, 0));
pub const OT_SELECTION_OCCUPANCY_BOUNDARY = UINT32_C(@as(c_int, 1));
pub const OT_EDITOR_POSITION_CURSOR = UINT32_C(@as(c_int, 0));
pub const OT_EDITOR_POSITION_NEXT_WORD = UINT32_C(@as(c_int, 1));
pub const OT_EDITOR_POSITION_PREV_WORD = UINT32_C(@as(c_int, 2));
pub const OT_EDITOR_POSITION_EOL = UINT32_C(@as(c_int, 3));
pub const OT_EDITOR_POSITION_VISUAL_SOL = UINT32_C(@as(c_int, 4));
pub const OT_EDITOR_POSITION_VISUAL_EOL = UINT32_C(@as(c_int, 5));
pub const OT_IMAGE_FIT = UINT32_C(@as(c_int, 0));
pub const OT_IMAGE_COVER = UINT32_C(@as(c_int, 1));
pub const OT_IMAGE_FILL = UINT32_C(@as(c_int, 2));
pub const OT_IMAGE_PROTOCOL_AUTO = UINT32_C(@as(c_int, 0));
pub const OT_IMAGE_PROTOCOL_KITTY = UINT32_C(@as(c_int, 1));
pub const OT_IMAGE_PROTOCOL_SIXEL = UINT32_C(@as(c_int, 2));
pub const OT_IMAGE_PROTOCOL_BLOCKS = UINT32_C(@as(c_int, 3));
pub const OT_IMAGE_DRAW_SOURCE_WIDTH = UINT32_C(@as(c_int, 1));
pub const OT_IMAGE_DRAW_SOURCE_HEIGHT = UINT32_C(@as(c_int, 2));
pub const OT_IMAGE_ENCODED_BYTES_MAX = UINT32_C(__helpers.promoteIntLiteral(c_int, 67108864, .decimal));
pub const OT_IMAGE_FORMAT_UNKNOWN = UINT32_C(@as(c_int, 0));
pub const OT_IMAGE_FORMAT_PNG = UINT32_C(@as(c_int, 1));
pub const OT_IMAGE_FORMAT_RGBA = UINT32_C(@as(c_int, 2));
pub const OT_IMAGE_FORMAT_JPEG = UINT32_C(@as(c_int, 3));
pub const OT_IMAGE_FORMAT_WEBP = UINT32_C(@as(c_int, 4));
pub const OT_IMAGE_FORMAT_GIF = UINT32_C(@as(c_int, 5));
pub const OT_IMAGE_ASSUMED_SRGB = UINT32_C(@as(c_int, 0));
pub const OT_IMAGE_EXPLICIT_SRGB = UINT32_C(@as(c_int, 1));
pub const OT_IMAGE_RGBA8 = UINT32_C(@as(c_int, 0));
pub const OT_IMAGE_BGRA8 = UINT32_C(@as(c_int, 1));
pub const OT_IMAGE_ALPHA_STRAIGHT = UINT32_C(@as(c_int, 0));
pub const OT_IMAGE_ALPHA_OPAQUE = UINT32_C(@as(c_int, 1));
pub const OT_IMAGE_FILTER_DEFAULT = UINT32_C(@as(c_int, 0));
pub const OT_IMAGE_FILTER_AREA = UINT32_C(@as(c_int, 1));
pub const OT_IMAGE_FILTER_TRIANGLE = UINT32_C(@as(c_int, 2));
pub const OT_IMAGE_FILTER_CUBIC_BSPLINE = UINT32_C(@as(c_int, 3));
pub const OT_IMAGE_FILTER_CATMULL_ROM = UINT32_C(@as(c_int, 4));
pub const OT_IMAGE_FILTER_MITCHELL = UINT32_C(@as(c_int, 5));
pub const OT_IMAGE_FILTER_NEAREST = UINT32_C(@as(c_int, 6));
pub const OT_IMAGE_ROTATE_90 = UINT32_C(@as(c_int, 0));
pub const OT_IMAGE_ROTATE_180 = UINT32_C(@as(c_int, 1));
pub const OT_IMAGE_ROTATE_270 = UINT32_C(@as(c_int, 2));
pub const OT_IMAGE_FLIP = UINT32_C(@as(c_int, 3));
pub const OT_IMAGE_FLOP = UINT32_C(@as(c_int, 4));
pub const OT_IMAGE_BLEND_SOURCE_OVER = UINT32_C(@as(c_int, 0));
pub const OT_IMAGE_BLEND_SOURCE = UINT32_C(@as(c_int, 1));
pub const OT_IMAGE_BLEND_DESTINATION_OVER = UINT32_C(@as(c_int, 2));
pub const OT_VIDEO_OPEN_NO_AUDIO = UINT32_C(@as(c_int, 1));
pub const OT_VIDEO_PLAYING = UINT32_C(@as(c_int, 1));
pub const OT_VIDEO_ENDED = UINT32_C(@as(c_int, 2));
pub const OT_VIDEO_BUFFERING = UINT32_C(@as(c_int, 4));
pub const OT_VIDEO_AUDIO = UINT32_C(@as(c_int, 8));
pub const OT_VIDEO_HAS_FRAME = UINT32_C(@as(c_int, 16));
pub const OT_VIDEO_ERROR = UINT32_C(@as(c_int, 32));
pub const OT_AUDIO_START_NO_DEVICE = UINT32_C(@as(c_int, 1));
pub const OT_TEXT_VIEW_WRAP_WIDTH = UINT32_C(@as(c_int, 0));
pub const OT_TEXT_VIEW_WRAP_MODE = UINT32_C(@as(c_int, 1));
pub const OT_TEXT_VIEW_FIRST_LINE_OFFSET = UINT32_C(@as(c_int, 2));
pub const OT_TEXT_VIEW_TAB_INDICATOR = UINT32_C(@as(c_int, 3));
pub const OT_TEXT_VIEW_TRUNCATE = UINT32_C(@as(c_int, 4));
pub const OT_TEXT_VIEW_TEXT_ALIGN = UINT32_C(@as(c_int, 5));
pub const OT_TEXT_REPLACEMENT_COUNT_MAX = UINT32_C(@as(c_int, 256));
pub const OT_TEXT_REPLACEMENT_CHUNKS_MAX = UINT32_C(@as(c_int, 4096));
pub const OT_TEXT_REPLACEMENT_BYTES_MAX = UINT32_C(__helpers.promoteIntLiteral(c_int, 4194304, .decimal));
pub const OT_TEXT_REPLACEMENT_URL_BYTES_MAX = UINT32_C(__helpers.promoteIntLiteral(c_int, 1048576, .decimal));
pub const OT_BUFFER_TEXT_BYTES_MAX = UINT32_C(__helpers.promoteIntLiteral(c_int, 65536, .decimal));
pub const OT_BUFFER_DRAW_CLEAR = UINT32_C(@as(c_int, 0));
pub const OT_BUFFER_DRAW_FILL = UINT32_C(@as(c_int, 1));
pub const OT_BUFFER_DRAW_TEXT = UINT32_C(@as(c_int, 2));
pub const OT_BUFFER_DRAW_CELL = UINT32_C(@as(c_int, 3));
pub const OT_BUFFER_DRAW_CELL_BLEND = UINT32_C(@as(c_int, 4));
pub const OT_BUFFER_DRAW_CHAR = UINT32_C(@as(c_int, 5));
pub const OT_BUFFER_DRAW_BOX = UINT32_C(@as(c_int, 6));
pub const OT_BUFFER_DRAW_COMPOSE = UINT32_C(@as(c_int, 7));
pub const OT_BUFFER_DRAW_RESPECT_ALPHA = UINT32_C(@as(c_int, 8));
pub const OT_BUFFER_DRAW_HAS_BACKGROUND = UINT32_C(@as(c_int, 1));
pub const OT_BUFFER_DRAW_HAS_SOURCE_WIDTH = UINT32_C(@as(c_int, 2));
pub const OT_BUFFER_DRAW_HAS_SOURCE_HEIGHT = UINT32_C(@as(c_int, 4));
pub const OT_BUFFER_DRAW_FIT_ELLIPSIS = UINT32_C(@as(c_int, 16));
pub const OT_BUFFER_STACK_DEPTH_MAX = UINT32_C(@as(c_int, 256));
pub const OT_BUFFER_STACK_GET_OPACITY = UINT32_C(@as(c_int, 0));
pub const OT_BUFFER_STACK_PUSH_SCISSOR = UINT32_C(@as(c_int, 1));
pub const OT_BUFFER_STACK_POP_SCISSOR = UINT32_C(@as(c_int, 2));
pub const OT_BUFFER_STACK_CLEAR_SCISSORS = UINT32_C(@as(c_int, 3));
pub const OT_BUFFER_STACK_PUSH_OPACITY = UINT32_C(@as(c_int, 4));
pub const OT_BUFFER_STACK_POP_OPACITY = UINT32_C(@as(c_int, 5));
pub const OT_BUFFER_STACK_CLEAR_OPACITY = UINT32_C(@as(c_int, 6));
pub const OT_BUFFER_GRID_INNER = UINT32_C(@as(c_int, 1));
pub const OT_BUFFER_GRID_OUTER = UINT32_C(@as(c_int, 2));
pub const OT_CELL_CHAR_KIND_MASK = UINT32_C(__helpers.promoteIntLiteral(c_int, 0xC0000000, .hex));
pub const OT_CELL_CHAR_IMAGE = UINT32_C(__helpers.promoteIntLiteral(c_int, 0x40000000, .hex));
pub const OT_CELL_CHAR_GRAPHEME = UINT32_C(__helpers.promoteIntLiteral(c_int, 0x80000000, .hex));
pub const OT_CELL_CHAR_CONTINUATION = UINT32_C(__helpers.promoteIntLiteral(c_int, 0xC0000000, .hex));
pub const OT_SESSION_CONTROL_PACKET_BYTES = UINT32_C(@as(c_int, 4096));
pub const OT_TERMINAL_ALTERNATE_SCREEN = UINT32_C(@as(c_int, 1));
pub const OT_TERMINAL_MOUSE = UINT32_C(@as(c_int, 2));
pub const OT_TERMINAL_MOUSE_MOVEMENT = UINT32_C(@as(c_int, 4));
pub const OT_TERMINAL_CLEAR_ON_CLOSE = UINT32_C(@as(c_int, 8));
pub const OT_TERMINAL_REPLY_SENTINEL = UINT32_C(@as(c_int, 16));
pub const OT_TERMINAL_SYNC_ALWAYS = UINT32_C(@as(c_int, 32));
pub const OT_TERMINAL_SYNC_NEVER = UINT32_C(@as(c_int, 64));
pub const OT_TERMINAL_HOST_MULTIPLEXER = UINT32_C(@as(c_int, 128));
pub const OT_KITTY_KEYBOARD_DISAMBIGUATE = UINT32_C(@as(c_int, 1));
pub const OT_KITTY_KEYBOARD_EVENT_TYPES = UINT32_C(@as(c_int, 2));
pub const OT_KITTY_KEYBOARD_ALTERNATE_KEYS = UINT32_C(@as(c_int, 4));
pub const OT_KITTY_KEYBOARD_ALL_KEYS_AS_ESCAPES = UINT32_C(@as(c_int, 8));
pub const OT_KITTY_KEYBOARD_REPORT_TEXT = UINT32_C(@as(c_int, 16));
pub const OT_KITTY_KEYBOARD_ALL = (((OT_KITTY_KEYBOARD_DISAMBIGUATE | OT_KITTY_KEYBOARD_EVENT_TYPES) | OT_KITTY_KEYBOARD_ALTERNATE_KEYS) | OT_KITTY_KEYBOARD_ALL_KEYS_AS_ESCAPES) | OT_KITTY_KEYBOARD_REPORT_TEXT;
pub const OT_CONTROL_CAPABILITY_RESPONSE = UINT32_C(@as(c_int, 1));
pub const OT_CONTROL_TITLE = UINT32_C(@as(c_int, 2));
pub const OT_CONTROL_MOUSE = UINT32_C(@as(c_int, 3));
pub const OT_CONTROL_KITTY_KEYBOARD_FLAGS = UINT32_C(@as(c_int, 4));
pub const OT_CONTROL_RESTORE_MODES = UINT32_C(@as(c_int, 5));
pub const OT_CONTROL_QUERY_PIXEL_RESOLUTION = UINT32_C(@as(c_int, 6));
pub const OT_CONTROL_QUERY_THEME_COLORS = UINT32_C(@as(c_int, 7));
pub const OT_CONTROL_CURSOR = UINT32_C(@as(c_int, 8));
pub const OT_CONTROL_RESET_BACKGROUND = UINT32_C(@as(c_int, 9));
pub const OT_CONTROL_PALETTE_QUERY = UINT32_C(@as(c_int, 10));
pub const OT_CONTROL_PROGRAM_STATUS = UINT32_C(@as(c_int, 11));
pub const OT_CONTROL_END_REPLY_SENTINEL = UINT32_C(@as(c_int, 12));
pub const OT_CURSOR_POSITION = UINT32_C(@as(c_int, 1));
pub const OT_CURSOR_STYLE = UINT32_C(@as(c_int, 2));
pub const OT_CURSOR_BLINKING = UINT32_C(@as(c_int, 4));
pub const OT_CURSOR_COLOR = UINT32_C(@as(c_int, 8));
pub const OT_CURSOR_MOUSE_POINTER = UINT32_C(@as(c_int, 16));
pub const OT_PROGRAM_STATE_IDLE = UINT32_C(@as(c_int, 1));
pub const OT_PROGRAM_STATE_WORKING = UINT32_C(@as(c_int, 2));
pub const OT_PROGRAM_STATE_DONE = UINT32_C(@as(c_int, 3));
pub const OT_PROGRAM_STATE_BLOCKED = UINT32_C(@as(c_int, 4));
pub const OT_PROGRAM_STATE_ERROR = UINT32_C(@as(c_int, 5));
pub const OT_PROGRAM_STATE_CLEAR = UINT32_C(@as(c_int, 6));
pub const OT_PROGRAM_KIND_PERMISSION = UINT32_C(@as(c_int, 1));
pub const OT_PROGRAM_KIND_QUESTION = UINT32_C(@as(c_int, 2));
pub const OT_PROGRAM_KIND_AUTH = UINT32_C(@as(c_int, 3));
pub const OT_PROGRAM_STATUS_PROGRESS = UINT32_C(@as(c_int, 1));
pub const OT_CAP_KITTY_KEYBOARD = UINT32_C(@as(c_int, 1));
pub const OT_CAP_KITTY_GRAPHICS = UINT32_C(@as(c_int, 2));
pub const OT_CAP_RGB = UINT32_C(@as(c_int, 4));
pub const OT_CAP_ANSI256 = UINT32_C(@as(c_int, 8));
pub const OT_CAP_SGR_PIXELS = UINT32_C(@as(c_int, 16));
pub const OT_CAP_COLOR_SCHEME_UPDATES = UINT32_C(@as(c_int, 32));
pub const OT_CAP_EXPLICIT_WIDTH = UINT32_C(@as(c_int, 64));
pub const OT_CAP_SCALED_TEXT = UINT32_C(@as(c_int, 128));
pub const OT_CAP_SIXEL = UINT32_C(@as(c_int, 256));
pub const OT_CAP_FOCUS_TRACKING = UINT32_C(@as(c_int, 512));
pub const OT_CAP_SYNC = UINT32_C(@as(c_int, 1024));
pub const OT_CAP_BRACKETED_PASTE = UINT32_C(@as(c_int, 2048));
pub const OT_CAP_HYPERLINKS = UINT32_C(@as(c_int, 4096));
pub const OT_CAP_OSC52 = UINT32_C(@as(c_int, 8192));
pub const OT_CAP_NOTIFICATIONS = UINT32_C(@as(c_int, 16384));
pub const OT_CAP_EXPLICIT_CURSOR_POSITIONING = UINT32_C(__helpers.promoteIntLiteral(c_int, 32768, .decimal));
pub const OT_CAP_REMOTE = UINT32_C(__helpers.promoteIntLiteral(c_int, 65536, .decimal));
pub const OT_CAP_PROGRAM_STATUS = UINT32_C(__helpers.promoteIntLiteral(c_int, 131072, .decimal));
pub const OT_TERMINAL_UNINITIALIZED = UINT32_C(@as(c_int, 0));
pub const OT_TERMINAL_SETTING_UP = UINT32_C(@as(c_int, 1));
pub const OT_TERMINAL_ACTIVE = UINT32_C(@as(c_int, 2));
pub const OT_TERMINAL_SUSPENDING = UINT32_C(@as(c_int, 3));
pub const OT_TERMINAL_SUSPENDED = UINT32_C(@as(c_int, 4));
pub const OT_TERMINAL_RESUMING = UINT32_C(@as(c_int, 5));
pub const OT_TERMINAL_CLOSING = UINT32_C(@as(c_int, 6));
pub const OT_TERMINAL_RESTORED = UINT32_C(@as(c_int, 7));
pub const OT_TERMINAL_FAILED = UINT32_C(@as(c_int, 8));
pub const OT_TERMINAL_CANCELLED = UINT32_C(@as(c_int, 9));
pub const OT_PUMP_IDLE = UINT32_C(@as(c_int, 0));
pub const OT_PUMP_AGAIN = UINT32_C(@as(c_int, 1));
pub const OT_PUMP_OUTPUT_PENDING = UINT32_C(@as(c_int, 2));
pub const OT_PUMP_WAIT_UNTIL = UINT32_C(@as(c_int, 3));
pub const OT_PUMP_CLOSED = UINT32_C(@as(c_int, 4));
pub const OT_STDOUT_IDLE = UINT32_C(@as(c_int, 0));
pub const OT_STDOUT_IN_FLIGHT = UINT32_C(@as(c_int, 1));
pub const OT_INPUT_KEY = UINT32_C(@as(c_int, 1));
pub const OT_INPUT_MOUSE = UINT32_C(@as(c_int, 2));
pub const OT_INPUT_PASTE = UINT32_C(@as(c_int, 3));
pub const OT_INPUT_FOCUS = UINT32_C(@as(c_int, 4));
pub const OT_INPUT_REPLY = UINT32_C(@as(c_int, 5));
pub const OT_INPUT_KEY_PRESS = UINT32_C(@as(c_int, 1));
pub const OT_INPUT_KEY_REPEAT = UINT32_C(@as(c_int, 2));
pub const OT_INPUT_KEY_RELEASE = UINT32_C(@as(c_int, 3));
pub const OT_INPUT_MOUSE_DOWN = UINT32_C(@as(c_int, 1));
pub const OT_INPUT_MOUSE_UP = UINT32_C(@as(c_int, 2));
pub const OT_INPUT_MOUSE_MOVE = UINT32_C(@as(c_int, 3));
pub const OT_INPUT_MOUSE_DRAG = UINT32_C(@as(c_int, 4));
pub const OT_INPUT_MOUSE_SCROLL = UINT32_C(@as(c_int, 5));
pub const OT_INPUT_MOUSE_BUTTON_NONE = UINT32_C(@as(c_int, 255));
pub const OT_INPUT_FOCUS_OUT = UINT32_C(@as(c_int, 0));
pub const OT_INPUT_FOCUS_IN = UINT32_C(@as(c_int, 1));
pub const OT_INPUT_MOD_SHIFT = UINT32_C(@as(c_int, 1));
pub const OT_INPUT_MOD_ALT = UINT32_C(@as(c_int, 2));
pub const OT_INPUT_MOD_CTRL = UINT32_C(@as(c_int, 4));
pub const OT_INPUT_MOD_SUPER = UINT32_C(@as(c_int, 8));
pub const OT_INPUT_MOD_HYPER = UINT32_C(@as(c_int, 16));
pub const OT_INPUT_MOD_META = UINT32_C(@as(c_int, 32));
pub const OT_INPUT_MOD_CAPS_LOCK = UINT32_C(@as(c_int, 64));
pub const OT_INPUT_MOD_NUM_LOCK = UINT32_C(@as(c_int, 128));
pub const OT_INPUT_KEY_KITTY = UINT32_C(@as(c_int, 1));
pub const OT_INPUT_KEY_TEXT_TRUNCATED = UINT32_C(@as(c_int, 2));
pub const OT_INPUT_KEY_TYPED = UINT32_C(@as(c_int, 4));
pub const OT_INPUT_PASTE_START = UINT32_C(@as(c_int, 1));
pub const OT_INPUT_PASTE_END = UINT32_C(@as(c_int, 2));
pub const OT_INPUT_REPLY_FRAGMENT = UINT32_C(@as(c_int, 1));
pub const OT_INPUT_REPLY_CURSOR_POSITION = UINT32_C(@as(c_int, 2));
pub const OT_INPUT_REPLY_CSI = UINT32_C(@as(c_int, 1));
pub const OT_INPUT_REPLY_SS3 = UINT32_C(@as(c_int, 2));
pub const OT_INPUT_REPLY_OSC = UINT32_C(@as(c_int, 3));
pub const OT_INPUT_REPLY_DCS = UINT32_C(@as(c_int, 4));
pub const OT_INPUT_REPLY_APC = UINT32_C(@as(c_int, 5));
pub const OT_INPUT_KEY_ESCAPE = UINT32_C(@as(c_int, 27));
pub const OT_INPUT_KEY_ENTER = UINT32_C(@as(c_int, 13));
pub const OT_INPUT_KEY_TAB = UINT32_C(@as(c_int, 9));
pub const OT_INPUT_KEY_BACKSPACE = UINT32_C(@as(c_int, 127));
pub const OT_INPUT_KEY_INSERT = UINT32_C(__helpers.promoteIntLiteral(c_int, 57348, .decimal));
pub const OT_INPUT_KEY_DELETE = UINT32_C(__helpers.promoteIntLiteral(c_int, 57349, .decimal));
pub const OT_INPUT_KEY_LEFT = UINT32_C(__helpers.promoteIntLiteral(c_int, 57350, .decimal));
pub const OT_INPUT_KEY_RIGHT = UINT32_C(__helpers.promoteIntLiteral(c_int, 57351, .decimal));
pub const OT_INPUT_KEY_UP = UINT32_C(__helpers.promoteIntLiteral(c_int, 57352, .decimal));
pub const OT_INPUT_KEY_DOWN = UINT32_C(__helpers.promoteIntLiteral(c_int, 57353, .decimal));
pub const OT_INPUT_KEY_PAGE_UP = UINT32_C(__helpers.promoteIntLiteral(c_int, 57354, .decimal));
pub const OT_INPUT_KEY_PAGE_DOWN = UINT32_C(__helpers.promoteIntLiteral(c_int, 57355, .decimal));
pub const OT_INPUT_KEY_HOME = UINT32_C(__helpers.promoteIntLiteral(c_int, 57356, .decimal));
pub const OT_INPUT_KEY_END = UINT32_C(__helpers.promoteIntLiteral(c_int, 57357, .decimal));
pub const OT_INPUT_KEY_CAPS_LOCK = UINT32_C(__helpers.promoteIntLiteral(c_int, 57358, .decimal));
pub const OT_INPUT_KEY_SCROLL_LOCK = UINT32_C(__helpers.promoteIntLiteral(c_int, 57359, .decimal));
pub const OT_INPUT_KEY_NUM_LOCK = UINT32_C(__helpers.promoteIntLiteral(c_int, 57360, .decimal));
pub const OT_INPUT_KEY_PRINT_SCREEN = UINT32_C(__helpers.promoteIntLiteral(c_int, 57361, .decimal));
pub const OT_INPUT_KEY_PAUSE = UINT32_C(__helpers.promoteIntLiteral(c_int, 57362, .decimal));
pub const OT_INPUT_KEY_MENU = UINT32_C(__helpers.promoteIntLiteral(c_int, 57363, .decimal));
pub const OT_INPUT_KEY_F1 = UINT32_C(__helpers.promoteIntLiteral(c_int, 57364, .decimal));
pub const OT_INPUT_KEY_F35 = UINT32_C(__helpers.promoteIntLiteral(c_int, 57398, .decimal));
pub const OT_INPUT_KEY_KP_0 = UINT32_C(__helpers.promoteIntLiteral(c_int, 57399, .decimal));
pub const OT_INPUT_KEY_KP_9 = UINT32_C(__helpers.promoteIntLiteral(c_int, 57408, .decimal));
pub const OT_INPUT_KEY_KP_DECIMAL = UINT32_C(__helpers.promoteIntLiteral(c_int, 57409, .decimal));
pub const OT_INPUT_KEY_KP_DIVIDE = UINT32_C(__helpers.promoteIntLiteral(c_int, 57410, .decimal));
pub const OT_INPUT_KEY_KP_MULTIPLY = UINT32_C(__helpers.promoteIntLiteral(c_int, 57411, .decimal));
pub const OT_INPUT_KEY_KP_SUBTRACT = UINT32_C(__helpers.promoteIntLiteral(c_int, 57412, .decimal));
pub const OT_INPUT_KEY_KP_ADD = UINT32_C(__helpers.promoteIntLiteral(c_int, 57413, .decimal));
pub const OT_INPUT_KEY_KP_ENTER = UINT32_C(__helpers.promoteIntLiteral(c_int, 57414, .decimal));
pub const OT_INPUT_KEY_KP_EQUAL = UINT32_C(__helpers.promoteIntLiteral(c_int, 57415, .decimal));
pub const OT_INPUT_KEY_KP_SEPARATOR = UINT32_C(__helpers.promoteIntLiteral(c_int, 57416, .decimal));
pub const OT_INPUT_KEY_KP_LEFT = UINT32_C(__helpers.promoteIntLiteral(c_int, 57417, .decimal));
pub const OT_INPUT_KEY_KP_RIGHT = UINT32_C(__helpers.promoteIntLiteral(c_int, 57418, .decimal));
pub const OT_INPUT_KEY_KP_UP = UINT32_C(__helpers.promoteIntLiteral(c_int, 57419, .decimal));
pub const OT_INPUT_KEY_KP_DOWN = UINT32_C(__helpers.promoteIntLiteral(c_int, 57420, .decimal));
pub const OT_INPUT_KEY_KP_PAGE_UP = UINT32_C(__helpers.promoteIntLiteral(c_int, 57421, .decimal));
pub const OT_INPUT_KEY_KP_PAGE_DOWN = UINT32_C(__helpers.promoteIntLiteral(c_int, 57422, .decimal));
pub const OT_INPUT_KEY_KP_HOME = UINT32_C(__helpers.promoteIntLiteral(c_int, 57423, .decimal));
pub const OT_INPUT_KEY_KP_END = UINT32_C(__helpers.promoteIntLiteral(c_int, 57424, .decimal));
pub const OT_INPUT_KEY_KP_INSERT = UINT32_C(__helpers.promoteIntLiteral(c_int, 57425, .decimal));
pub const OT_INPUT_KEY_KP_DELETE = UINT32_C(__helpers.promoteIntLiteral(c_int, 57426, .decimal));
pub const OT_INPUT_KEY_KP_BEGIN = UINT32_C(__helpers.promoteIntLiteral(c_int, 57427, .decimal));
pub const OT_INPUT_KEY_MEDIA_PLAY = UINT32_C(__helpers.promoteIntLiteral(c_int, 57428, .decimal));
pub const OT_INPUT_KEY_MEDIA_PAUSE = UINT32_C(__helpers.promoteIntLiteral(c_int, 57429, .decimal));
pub const OT_INPUT_KEY_MEDIA_PLAY_PAUSE = UINT32_C(__helpers.promoteIntLiteral(c_int, 57430, .decimal));
pub const OT_INPUT_KEY_MEDIA_REVERSE = UINT32_C(__helpers.promoteIntLiteral(c_int, 57431, .decimal));
pub const OT_INPUT_KEY_MEDIA_STOP = UINT32_C(__helpers.promoteIntLiteral(c_int, 57432, .decimal));
pub const OT_INPUT_KEY_MEDIA_FAST_FORWARD = UINT32_C(__helpers.promoteIntLiteral(c_int, 57433, .decimal));
pub const OT_INPUT_KEY_MEDIA_REWIND = UINT32_C(__helpers.promoteIntLiteral(c_int, 57434, .decimal));
pub const OT_INPUT_KEY_MEDIA_TRACK_NEXT = UINT32_C(__helpers.promoteIntLiteral(c_int, 57435, .decimal));
pub const OT_INPUT_KEY_MEDIA_TRACK_PREVIOUS = UINT32_C(__helpers.promoteIntLiteral(c_int, 57436, .decimal));
pub const OT_INPUT_KEY_MEDIA_RECORD = UINT32_C(__helpers.promoteIntLiteral(c_int, 57437, .decimal));
pub const OT_INPUT_KEY_LOWER_VOLUME = UINT32_C(__helpers.promoteIntLiteral(c_int, 57438, .decimal));
pub const OT_INPUT_KEY_RAISE_VOLUME = UINT32_C(__helpers.promoteIntLiteral(c_int, 57439, .decimal));
pub const OT_INPUT_KEY_MUTE_VOLUME = UINT32_C(__helpers.promoteIntLiteral(c_int, 57440, .decimal));
pub const OT_INPUT_KEY_LEFT_SHIFT = UINT32_C(__helpers.promoteIntLiteral(c_int, 57441, .decimal));
pub const OT_INPUT_KEY_LEFT_CONTROL = UINT32_C(__helpers.promoteIntLiteral(c_int, 57442, .decimal));
pub const OT_INPUT_KEY_LEFT_ALT = UINT32_C(__helpers.promoteIntLiteral(c_int, 57443, .decimal));
pub const OT_INPUT_KEY_LEFT_SUPER = UINT32_C(__helpers.promoteIntLiteral(c_int, 57444, .decimal));
pub const OT_INPUT_KEY_LEFT_HYPER = UINT32_C(__helpers.promoteIntLiteral(c_int, 57445, .decimal));
pub const OT_INPUT_KEY_LEFT_META = UINT32_C(__helpers.promoteIntLiteral(c_int, 57446, .decimal));
pub const OT_INPUT_KEY_RIGHT_SHIFT = UINT32_C(__helpers.promoteIntLiteral(c_int, 57447, .decimal));
pub const OT_INPUT_KEY_RIGHT_CONTROL = UINT32_C(__helpers.promoteIntLiteral(c_int, 57448, .decimal));
pub const OT_INPUT_KEY_RIGHT_ALT = UINT32_C(__helpers.promoteIntLiteral(c_int, 57449, .decimal));
pub const OT_INPUT_KEY_RIGHT_SUPER = UINT32_C(__helpers.promoteIntLiteral(c_int, 57450, .decimal));
pub const OT_INPUT_KEY_RIGHT_HYPER = UINT32_C(__helpers.promoteIntLiteral(c_int, 57451, .decimal));
pub const OT_INPUT_KEY_RIGHT_META = UINT32_C(__helpers.promoteIntLiteral(c_int, 57452, .decimal));
pub const OT_INPUT_KEY_ISO_LEVEL3_SHIFT = UINT32_C(__helpers.promoteIntLiteral(c_int, 57453, .decimal));
pub const OT_INPUT_KEY_ISO_LEVEL5_SHIFT = UINT32_C(__helpers.promoteIntLiteral(c_int, 57454, .decimal));
pub const OT_INPUT_EXPECT_REPLIES = UINT32_C(@as(c_int, 1));
pub const OT_INPUT_EXPECT_KITTY_KEYBOARD = UINT32_C(@as(c_int, 2));
pub const OT_INPUT_EXPECT_CURSOR_POSITION = UINT32_C(@as(c_int, 4));
pub const OT_INPUT_EXPECT_SENTINEL = UINT32_C(@as(c_int, 8));
pub const OT_INPUT_EXPECT_ESCAPE_PREFIX = UINT32_C(@as(c_int, 16));
pub const OT_INPUT_EVENTS_MIN = UINT32_C(@as(c_int, 4));
pub const OT_INPUT_PAYLOAD_BYTES_MIN = UINT32_C(@as(c_int, 4384));
pub const OT_INPUT_TIMEOUT_NS = UINT64_C(__helpers.promoteIntLiteral(c_int, 20000000, .decimal));
pub const OT_DIAGNOSTIC_MESSAGE_BYTES = UINT32_C(@as(c_int, 4096));
pub const OT_DIAGNOSTIC_TRUNCATED = UINT32_C(@as(c_int, 1));
pub const OT_DIAGNOSTIC_QUEUE_MAX = UINT32_C(@as(c_int, 64));
pub const OT_SCENE_RECORD_BYTES_MAX = UINT32_C(__helpers.promoteIntLiteral(c_int, 67108864, .decimal));
pub const OT_SCENE_RECORD_PHASE_BEFORE = UINT32_C(@as(c_int, 0));
pub const OT_SCENE_RECORD_PHASE_SELF = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_RECORD_PHASE_AFTER = UINT32_C(@as(c_int, 2));
pub const OT_SCENE_RECORD_SLOT = UINT32_C(@as(c_int, 0));
pub const OT_SCENE_RECORD_DRAW = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_RECORD_STACK = UINT32_C(@as(c_int, 2));
pub const OT_SCENE_RECORD_GRID = UINT32_C(@as(c_int, 3));
pub const OT_SCENE_RECORD_PACKED = UINT32_C(@as(c_int, 4));
pub const OT_SCENE_RECORD_SUPERSAMPLE = UINT32_C(@as(c_int, 5));
pub const OT_SCENE_RECORD_GRAYSCALE = UINT32_C(@as(c_int, 6));
pub const OT_SCENE_RECORD_COLOR_MATRIX = UINT32_C(@as(c_int, 7));
pub const OT_SCENE_RECORD_TEXT_VIEW = UINT32_C(@as(c_int, 8));
pub const OT_SCENE_RECORD_EDITOR_VIEW = UINT32_C(@as(c_int, 9));
pub const OT_SCENE_RECORD_SCENE_BODY = UINT32_C(@as(c_int, 10));
pub const OT_SCENE_RECORD_IMAGE = UINT32_C(@as(c_int, 11));
pub const OT_SCENE_RECORD_UNICODE = UINT32_C(@as(c_int, 12));
pub const OT_SCENE_RECORD_CELLS = UINT32_C(@as(c_int, 13));
pub const OT_SCENE_RECORD_GRAYSCALE_FOREGROUND = UINT32_C(@as(c_int, 1));
pub const OT_SCENE_RECORD_GRAYSCALE_BACKGROUND = UINT32_C(@as(c_int, 2));
pub const OT_SCENE_RECORD_GRAYSCALE_SUPERSAMPLED = UINT32_C(@as(c_int, 4));
pub const OT_INPUT_RESET_KEEP_REPLY = UINT32_C(@as(c_int, 1));
pub const OT_CLIPBOARD_OPERATION_PENDING = UINT32_C(@as(c_int, 0));
pub const OT_CLIPBOARD_OPERATION_READ = UINT32_C(@as(c_int, 1));
pub const OT_CLIPBOARD_OPERATION_EMPTY = UINT32_C(@as(c_int, 2));
pub const OT_CLIPBOARD_OPERATION_WRITTEN = UINT32_C(@as(c_int, 3));
pub const OT_CLIPBOARD_OPERATION_CLEARED = UINT32_C(@as(c_int, 4));
pub const OT_CLIPBOARD_OPERATION_UNSUPPORTED = UINT32_C(@as(c_int, 5));
pub const OT_CLIPBOARD_OPERATION_CANCELLED = UINT32_C(@as(c_int, 6));
pub const OT_CLIPBOARD_OPERATION_TIMED_OUT = UINT32_C(@as(c_int, 7));
pub const OT_CLIPBOARD_OPERATION_LIMIT_EXCEEDED = UINT32_C(@as(c_int, 8));
pub const OT_CLIPBOARD_OPERATION_FAILED = UINT32_C(@as(c_int, 9));
pub const OT_CLIPBOARD_OPERATION_INVALID_HANDLE = UINT32_C(@as(c_int, 10));
pub const OT_CLIPBOARD_START_OK = UINT32_C(@as(c_int, 0));
pub const OT_CLIPBOARD_START_INVALID_SERVICE = UINT32_C(@as(c_int, 1));
pub const OT_CLIPBOARD_START_SHUTTING_DOWN = UINT32_C(@as(c_int, 2));
pub const OT_CLIPBOARD_START_LIMIT_EXCEEDED = UINT32_C(@as(c_int, 3));
pub const OT_CLIPBOARD_START_INVALID_ARGUMENT = UINT32_C(@as(c_int, 4));
pub const OT_CLIPBOARD_START_OUT_OF_MEMORY = UINT32_C(@as(c_int, 5));
pub const OT_CLIPBOARD_CANCEL_REQUESTED = UINT32_C(@as(c_int, 0));
pub const OT_CLIPBOARD_CANCEL_ALREADY_TERMINAL = UINT32_C(@as(c_int, 1));
pub const OT_CLIPBOARD_CANCEL_INVALID_HANDLE = UINT32_C(@as(c_int, 2));
pub const OT_CLIPBOARD_COPY_OK = UINT32_C(@as(c_int, 0));
pub const OT_CLIPBOARD_COPY_BUFFER_TOO_SMALL = UINT32_C(@as(c_int, 1));
pub const OT_CLIPBOARD_COPY_INVALID_HANDLE = UINT32_C(@as(c_int, 2));
pub const OT_CLIPBOARD_COPY_INVALID_STATE = UINT32_C(@as(c_int, 3));
pub const OT_CLIPBOARD_COPY_INVALID_ARGUMENT = UINT32_C(@as(c_int, 4));
pub const OT_CLIPBOARD_DESTROY_DESTROYED = UINT32_C(@as(c_int, 0));
pub const OT_CLIPBOARD_DESTROY_NOT_READY = UINT32_C(@as(c_int, 1));
pub const OT_CLIPBOARD_DESTROY_INVALID_HANDLE = UINT32_C(@as(c_int, 2));
pub const OT_CLIPBOARD_SHUTDOWN_PENDING = UINT32_C(@as(c_int, 0));
pub const OT_CLIPBOARD_SHUTDOWN_READY = UINT32_C(@as(c_int, 1));
pub const OT_CLIPBOARD_SHUTDOWN_INVALID_HANDLE = UINT32_C(@as(c_int, 2));
pub const __iovec32 = struct___iovec32;
pub const __iovec64 = struct___iovec64;
pub const _sync_mutex = struct__sync_mutex;
pub const _sync_cond = struct__sync_cond;
pub const _sync_sem = struct__sync_sem;
pub const _sync_rwlock = struct__sync_rwlock;
