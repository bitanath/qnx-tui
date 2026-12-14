#ifdef __QNX__

#include <stdlib.h>
#include <stdbool.h>
#include <assert.h>
#include <unistd.h>
#include <ctype.h>
#include <string.h>
#include <sys/iomsg.h>
#include <sys/keycodes.h>
#include <screen/screen.h>
#include <term.h>
#include <unicode.h>
#include <cairo/cairo.h>
#include <fontconfig/fontconfig.h>

#include "arg.h"
#include "st.h"
#include "win.h"

// Default font name, defined in config.c
extern char *font;

// FIXME:
// Include via cairo-ft.h, requires ft2build.h
extern cairo_font_face_t *cairo_ft_font_face_create_for_pattern(FcPattern *pattern);

#define DEFAULT_TITLE   "Terminal"

#define SCREEN_EVENT    _PULSE_CODE_MINAVAIL
#define TTY_EVENT       _PULSE_CODE_MINAVAIL + 1

typedef struct
{
    double  red;
    double  green;
    double  blue;
} colour_t;

enum {
    NORMAL_BLACK,
    NORMAL_RED,
    NORMAL_GREEN,
    NORMAL_YELLOW,
    NORMAL_BLUE,
    NORMAL_MAGENTA,
    NORMAL_CYAN,
    NORMAL_WHITE,
    BRIGHT_GREY,
    BRIGHT_RED,
    BRIGHT_GREEN,
    BRIGHT_YELLOW,
    BRIGHT_BLUE,
    BRIGHT_MAGENTA,
    BRIGHT_CYAN,
    BRIGHT_WHITE,
    CURSOR = 256,
    REVERSE_CURSOR,
    FOREGROUND,
    BACKGROUND,
};

char *opt_class = NULL;
char **opt_cmd  = NULL;
char *opt_embed = NULL;
char *opt_font  = NULL;
char *opt_io    = NULL;
char *opt_line  = NULL;
char *opt_name  = NULL;
char *opt_title = NULL;

static screen_context_t     context;
static screen_window_t      window;
static screen_buffer_t      buffer;

static cairo_surface_t     *surface;
static cairo_t             *cairo;
static cairo_font_face_t   *font_face;
static int                  font_size = 14;

static int                  margin_size = 2;
static int                  window_width;
static int                  window_height;
static int                  glyph_width;
static int                  glyph_height;
static int                  line_height;

// 16 Base colours, 4 pre-defined roles
#define NUM_COLOURS 20
static colour_t             colours[NUM_COLOURS];

static int                  ttyfd;
static struct sigevent      sigev_tty;
static struct sigevent      sigev_screen;

static int                  cursor_x;
static int                  cursor_y;

// Terminfo
typedef struct ti_entry
{
    const char             *ti;
    int                     keycode;
    int                     keymods;
    char                   *str;        // NULL
} ti_entry_t;

#define KEYMOD_NONE (0xFFFFFFFF & ~(KEYMOD_SHIFT | KEYMOD_CTRL | KEYMOD_ALT))

// Adapted from https://github.com/ThomasDickey/xterm-snapshots/blob/master/xtermcap.c
static ti_entry_t           ti_map[] =
{
    {"khlp",    KEYCODE_HELP,       KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},
    {"kHLP",    KEYCODE_HELP,       KEYMOD_SHIFT},
    {"khome",   KEYCODE_HOME,       KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},
    {"kHOM",    KEYCODE_HOME,       KEYMOD_SHIFT},
    {"kend",    KEYCODE_END,        KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},
    {"kEND",    KEYCODE_END,        KEYMOD_SHIFT},

    {"kcub1",   KEYCODE_LEFT,       KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},
    {"kLFT",    KEYCODE_LEFT,       KEYMOD_SHIFT},
    {"kcuf1",   KEYCODE_RIGHT,      KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},
    {"kRIT",    KEYCODE_RIGHT,      KEYMOD_SHIFT},
    {"kcuu1",   KEYCODE_UP,         KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},
    {"kri",     KEYCODE_UP,         KEYMOD_SHIFT},
    {"kcud1",   KEYCODE_DOWN,       KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},
    {"kind",    KEYCODE_DOWN,       KEYMOD_SHIFT},

    {"kf1",     KEYCODE_F1,         KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},
    {"kf2",     KEYCODE_F2,         KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},
    {"kf3",     KEYCODE_F3,         KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},
    {"kf4",     KEYCODE_F4,         KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},
    {"kf5",     KEYCODE_F5,         KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},
    {"kf6",     KEYCODE_F6,         KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},
    {"kf7",     KEYCODE_F7,         KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},
    {"kf8",     KEYCODE_F8,         KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},
    {"kf9",     KEYCODE_F9,         KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},
    {"kf10",    KEYCODE_F10,        KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},
    {"kf11",    KEYCODE_F11,        KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},
    {"kf12",    KEYCODE_F12,        KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},

    {"kcbt",    KEYCODE_BACK_TAB,   KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},
    {"kich1",   KEYCODE_INSERT,     KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},
    {"kdch1",   KEYCODE_DELETE,     KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},
    {"kpp",     KEYCODE_PG_UP,      KEYMOD_NONE | KEYMOD_SHIFT | KEYMOD_CTRL | KEYMOD_ALT},
    {"knp",     KEYCODE_PG_DOWN,    KEYMOD_NONE | KEYMOD_SHIFT | KEYMOD_CTRL | KEYMOD_ALT},

    {"kbs",     KEYCODE_BACKSPACE,  KEYMOD_NONE | KEYMOD_SHIFT | KEYMOD_CTRL | KEYMOD_ALT},
    {"ht",      KEYCODE_TAB,        KEYMOD_NONE | KEYMOD_CTRL | KEYMOD_ALT},
    {"cud1",    KEYCODE_RETURN,     KEYMOD_NONE | KEYMOD_SHIFT | KEYMOD_CTRL | KEYMOD_ALT},
};

#define TI_MAP_SIZE (sizeof(ti_map) / sizeof(ti_map[0]))

#ifdef DEBUG
#define dprint(...) fprintf(stderr, __VA_ARGS__)
#else
#define dprint(...)
#endif

////////////////////////////////////////////////////////////////////////////////
//
// Drawing.
//
////////////////////////////////////////////////////////////////////////////////

// Colour role id to index.
#define ROLE(x) (x - (256 - 16))

/**
 * Set default colours.
 */
static void
init_colours()
{
    colours[NORMAL_BLACK] = (colour_t){ 0.0, 0.0, 0.0 };
    colours[NORMAL_RED] = (colour_t){ 0.7, 0.0, 0.0 };
    colours[NORMAL_GREEN] = (colour_t){ 0.0, 0.7, 0.0 };
    colours[NORMAL_YELLOW] = (colour_t){ 0.7, 0.7, 0.0 };
    colours[NORMAL_BLUE] = (colour_t){ 0.0, 0.0, 0.7 };
    colours[NORMAL_MAGENTA] = (colour_t){ 0.7, 0.0, 0.7 };
    colours[NORMAL_CYAN] = (colour_t){ 0.0, 0.7, 0.7 };
    colours[NORMAL_WHITE] = (colour_t){ 0.9, 0.9, 0.9 };
    colours[BRIGHT_GREY] = (colour_t){ 0.7, 0.7, 0.7 };
    colours[BRIGHT_RED] = (colour_t){ 1.0, 0.0, 0.0 };
    colours[BRIGHT_GREEN] = (colour_t){ 0.0, 1.0, 0.0 };
    colours[BRIGHT_YELLOW] = (colour_t){ 1.0, 1.0, 0.0 };
    colours[BRIGHT_BLUE] = (colour_t){ 0.0, 0.0, 1.0 };
    colours[BRIGHT_MAGENTA] = (colour_t){ 1.0, 0.0, 1.0 };
    colours[BRIGHT_CYAN] = (colour_t){ 0.0, 1.0, 1.0 };
    colours[BRIGHT_WHITE] = (colour_t){ 1.0, 1.0, 1.0 };
    colours[ROLE(BACKGROUND)] = (colour_t){ 0.0, 0.0, 0.0 };
    colours[ROLE(FOREGROUND)] = (colour_t){ 0.9, 0.9, 0.9 };
    colours[ROLE(CURSOR)] = (colour_t){ 0.8, 0.8, 0.8 };
}

/**
 * Create the Cairo font object.
 */
static void
init_font(void)
{
    // Parse the font string.
    // The default value can be overridden on the command line.
    char * const    font_str = opt_font == NULL ? font : opt_font;
    FcPattern * const   font_pattern = FcNameParse((FcChar8 *)font_str);
    if (font_pattern == NULL) {
        // What to do in this case?
        fprintf(stderr, "Failed to load font '%s'\n", font_str);
        exit(EXIT_FAILURE);
    }

    // Create the Cairo font face object.
    font_face = cairo_ft_font_face_create_for_pattern(font_pattern);
    if (cairo_font_face_status(font_face) != CAIRO_STATUS_SUCCESS) {
        fprintf(stderr, "Failed to load font '%s'\n", font_str);
        exit(EXIT_FAILURE);
    }

    // Get the font size from the pattern.
    double dsize;
    if (FcPatternGetDouble(font_pattern, FC_PIXEL_SIZE, 0, &dsize) ==
        FcResultMatch) {
        font_size = (int)dsize;
    }
}

/**
 * Read the terminfo database. Initialize internal structures.
 */
static void
init_terminfo(void)
{
    const char *ti_db = getenv("TERM");
    if (ti_db == NULL) {
        // Not necessary but I think it's better than silently proceeding...
        fprintf(stderr, "TERM environment variable is empty. Could not load terminfo database.\n");
        exit(EXIT_FAILURE);
    }
    setupterm(ti_db, fileno(stdout), (int *) 0);

    for (int i = 0; i < TI_MAP_SIZE; ++i) {
        char *c;
        c = tigetstr(ti_map[i].ti);

        if ((c != NULL) && (c != (char *) -1)) {
            ti_map[i].str = c;
        } // Otherwise NULL
    }
}

/**
 * Set the active colour.
 * Services both foreground and background glyph drawing.
 * The colour is identified by a numeric value, where:
 * - 0-15: basic colours
 * - 16-231: extended colours
 * - 232-255: greyscale
 * - 256 and over: named default colour roles
 * @param   id  Colour identifier
 */
static void
set_colour(int const id)
{
    colour_t    colour;

    if (id > 256) {
        // Using a role name (foreground, background, etc.).
        // These are stored after the first 16 colours.
        int const index = id - (256 - 16);
        colour = colours[index];
    } else if (id >= 232) {
        // Greyscale in 24 steps, 23 is brightest.
        double const val = 1.0 - (double)(23 - (id - 232)) / 24.0;
        colour.red = val;
        colour.green = val;
        colour.blue = val;
    } else if (id >= 16) {
        // Extended colours, 6x6x6 cube.
        int const cube = id - 16;
        colour.red = (double)(cube / 36) / 6.0;
        colour.green = (double)((cube % 36) / 6) / 6.0;
        colour.blue = (double)(cube % 6) / 6.0;
    } else {
        // 16 base colours.
        colour = colours[id];
    }

    cairo_set_source_rgb(cairo, colour.red, colour.green, colour.blue);
}

/**
 * Draw a single character at the specified position.
 * @param   xpos    Left horizontal position, in pixels
 * @param   ypos    Bottom vertical position, in pixels
 * @param   glyph   The character to draw
 */
static void
drawglyph(int xpos, int ypos, Glyph glyph)
{
    char text[6] = { 0, 0, 0, 0, 0, 0 };

    // convert unicode character to UTF8 string
    size_t length = utf8encode(glyph.u, text);

    // Fill the background.
    set_colour(glyph.bg);
    cairo_rectangle(cairo, xpos, ypos, glyph_width, line_height);
    cairo_fill(cairo);

    // Skip non-printable ASCII characters.
    if (length == 1) {
        if (!isprint(text[0]) || (text[0] == ' ')) {
            return;
        }
    }

    // Set the foreground colour.
    set_colour(glyph.fg);

    // Draw the glyph.
    cairo_move_to(cairo, xpos, ypos + glyph_height);
    cairo_show_text(cairo, text);
}

////////////////////////////////////////////////////////////////////////////////
//
// Window operations.
//
////////////////////////////////////////////////////////////////////////////////

/**
 * Create the Cairo objects for drawing to the window buffer.
 * @return true if successful, false otherwise
 */
static bool
create_surface(void)
{
    // Destroy previous Cairo objects.
    if (surface != NULL) {
        cairo_surface_destroy(surface);
    }

    if (cairo != NULL) {
        cairo_destroy(cairo);
    }

    // Get a pointer to the buffer.
    void *ptr;
    if (screen_get_buffer_property_pv(buffer,
                                      SCREEN_PROPERTY_POINTER,
                                      &ptr) == -1) {
        perror("screen_get_buffer_property_pv(pointer)");
        return false;
    }

    int stride;
    if (screen_get_buffer_property_iv(buffer,
                                      SCREEN_PROPERTY_STRIDE,
                                      &stride) == -1) {
        perror("screen_get_buffer_property_pv(stride)");
        return false;
    }

    // Create a cairo surface for the active buffer.
    surface = cairo_image_surface_create_for_data(ptr, CAIRO_FORMAT_ARGB32,
                                                  window_width, window_height,
                                                  stride);

    cairo = cairo_create(surface);

    // Select the font to use.
    cairo_set_font_face(cairo, font_face);
    cairo_set_font_size(cairo, font_size);

    // Fill background.
    set_colour(BACKGROUND);
    cairo_rectangle(cairo, 0, 0, window_width, window_height);
    cairo_fill(cairo);

    screen_post_window(window, buffer, 0, NULL, 0);
    return true;
}

/**
 * Create a native Screen window for the terminal.
 */
static bool
st_create_window(void)
{
    // Create the window.
    if (screen_create_window(&window, context) != 0) {
        perror("screen_create_window");
        return false;
    }

    // Make the window managed.
    // Can fail legitimately if there is no window manager.
    screen_manage_window(window, "Frame=Y");

    // Set window size.
    int rect[] = { 0, 0, window_width, window_height };
    if (screen_set_window_property_iv(window, SCREEN_PROPERTY_POSITION,
                                      &rect[0]) != 0) {
        perror("screen_window_set_property_iv(position)");
        return false;
    }

    if (screen_set_window_property_iv(window, SCREEN_PROPERTY_SIZE,
                                      &rect[2]) != 0) {
        perror("screen_window_set_property_iv(size)");
        return false;
    }

    if (screen_set_window_property_iv(window, SCREEN_PROPERTY_SOURCE_SIZE,
                                      &rect[2]) != 0) {
        perror("screen_window_set_property_iv(source size)");
        return false;
    }

    // Set window properties.
    int format = SCREEN_FORMAT_RGBA8888;
    if (screen_set_window_property_iv(window, SCREEN_PROPERTY_FORMAT,
                                      &format) != 0) {
        perror("screen_window_set_property_iv(format)");
        return false;
    }

    int usage = SCREEN_USAGE_WRITE;
    if (screen_set_window_property_iv(window, SCREEN_PROPERTY_USAGE,
                                      &usage) != 0) {
        perror("screen_window_set_property_iv(usage)");
        return false;
    }

    // Create the window buffers.
    if (screen_create_window_buffers(window, 1) != 0) {
        perror("screen_create_window_buffers");
        return false;
    }

    if (screen_get_window_property_pv(window, SCREEN_PROPERTY_BUFFERS,
                                      (void **)&buffer) != 0) {
        perror("screen_get_window_property_pv(buffers)");
        return false;
    }

    if (!create_surface()) {
        return false;
    }

    // Make the window visible.
    int visible = 1;
    if (screen_set_window_property_iv(window, SCREEN_PROPERTY_VISIBLE, &visible)
        != 0) {
        perror("screen_set_window_property_iv(visible)");
        return false;
    }

    return true;
}

/**
 * Determine the size of the window, in pixels.
 * @param   cols    Terminal width, in characters
 * @param   rows    Terminal height, in lines
 */
static void
calc_window_size(int const cols, int const rows)
{
    // Create a temporary cairo surface.
    cairo_surface_t *surface =
        cairo_image_surface_create(CAIRO_FORMAT_ARGB32, 0, 0);

    cairo_t *cr = cairo_create(surface);
    cairo_set_font_face(cr, font_face);
    cairo_set_font_size(cr, font_size);

    // Get the extents of a single character (assume fixed font).
    cairo_font_extents_t extents;
    cairo_font_extents(cr, &extents);

    cairo_destroy(cr);
    cairo_surface_destroy(surface);

    // Calculate the window size.
    line_height = (int)extents.height + 2;
    glyph_height = line_height - (int)extents.descent;
    glyph_width = (int)extents.max_x_advance;
    window_width = (glyph_width * cols) + (margin_size * 2);
    window_height = (line_height * rows) + (margin_size * 2);
}

/**
 * Set a new size for the window and the terminal.
 * This function is called when the native window changes it size. It updates
 * both the window's drawing and the size of the terminal window.
 * @param   width   New window width, in pixels
 * @param   height  New window height, in pixels
 */
static void
resize_window(int const width, int const height)
{
    if ((width == window_width) && (height == window_height)) {
        // Nothing to do.
        return;
    }

    window_width = width;
    window_height = height;

    // Set a new buffer size to match.
    int bufsize[2] = { window_width, window_height };
    if (screen_set_window_property_iv(window, SCREEN_PROPERTY_BUFFER_SIZE,
                                      bufsize) == -1) {
        perror("screen_set_window_property_iv(buffer size)");
        exit(EXIT_FAILURE);
    }

    if (screen_set_window_property_iv(window, SCREEN_PROPERTY_SOURCE_SIZE,
                                      bufsize) == -1) {
        perror("screen_set_window_property_iv(buffer size)");
        exit(EXIT_FAILURE);
    }

    if (screen_get_window_property_pv(window, SCREEN_PROPERTY_BUFFERS,
                                      (void **)&buffer) != 0) {
        perror("screen_get_window_property_pv(buffers)");
        exit(EXIT_FAILURE);
    }

    create_surface();

    // Update terminal size.
    int cols = (window_width - (margin_size * 2)) / glyph_width;
    int rows = (window_height - (margin_size * 2)) / line_height;
    tresize(cols, rows);
    ttyresize(window_width, window_height);

    // Redraw the window.
    redraw();
}

////////////////////////////////////////////////////////////////////////////////
//
// Event handling.
//
////////////////////////////////////////////////////////////////////////////////

/**
 * Lookup the string associated with keymod from the terminfo capabilities.
 * @param   keycode     The sys/keycodes.h keycode for lookup
 * @param   keymods     A bitfield of the sys/keycodes.h keymods
 * @return  The associated string
 */
static const char *
keycode_to_string(int keycode, int keymods) {
    keymods = keymods & (KEYMOD_SHIFT | KEYMOD_CTRL | KEYMOD_ALT);
    if (keymods == 0) {
        keymods = KEYMOD_NONE;
    }
    for (int i = 0; i < TI_MAP_SIZE; ++i) {
        if ((ti_map[i].keycode == keycode) && (ti_map[i].keymods & keymods)) {
            return ti_map[i].str;
        }
    }
    return NULL;
}

/**
 * Handle a key press event.
 * Simple keys are written to the terminal as-is. Special keys are converted to
 * character sequences, which are then written to the terminal.
 * @param   event   The key event
 */
static void
handle_keyboard_event(screen_event_t const event)
{
    int flags;
    if (screen_get_event_property_iv(event, SCREEN_PROPERTY_FLAGS,
                                     &flags) == -1) {
        perror("screen_get_event_property_iv(flags)");
        exit(EXIT_FAILURE);
    }

    if ((flags & KEY_DOWN) == 0) {
        return;
    }

    int modifiers;
    if (screen_get_event_property_iv(event, SCREEN_PROPERTY_MODIFIERS,
                                     &modifiers) == -1) {
        perror("screen_get_event_property_iv(modifier)");
        exit(EXIT_FAILURE);
    }

    int cap;
    if (screen_get_event_property_iv(event, SCREEN_PROPERTY_KEY_CAP,
                                     &cap) == -1) {
        perror("screen_get_event_property_iv(cap)");
        exit(EXIT_FAILURE);
    }

    int sym;
    if (screen_get_event_property_iv(event, SCREEN_PROPERTY_SYM,
                                     &sym) == -1) {
        perror("screen_get_event_property_iv(sym)");
        exit(EXIT_FAILURE);
    }

    // FIXME:
    // This may need to be larger to support other terms, but AFAIK there
    // is no formal length requirement.
    //
    // We could be rid of it but that might have security implications...
    const size_t            max_len = 8;
    size_t                  len = 0;
    const char             *msg = NULL;
    char                    buf[max_len];

    if (sym < UNICODE_PRIVATE_USE_AREA_FIRST) {
        // FIXME:
        // Limited support for key modifiers.
        // May need a more systemic approach.
        if (modifiers == KEYMOD_CTRL) {
            if ((cap >= 'a') && (cap <= 'z')) {
                // Ctrl+<letter>, translates to 1-26.
                sym = cap - ('a' - 1);
            }
        }

        if (modifiers == KEYMOD_ALT) {
            sym = cap;
            buf[len++] = 0x1b;
        }

        if (sym > 255) {
            return;
        }

        buf[len++] = (char)sym;

        msg = buf;
    } else if (sym == KEYCODE_ESCAPE) {
        buf[len++] = 0x1b;

        msg = buf;
    } else {
        const char * result = keycode_to_string(sym, modifiers);
        if (result != NULL) {
            len = strnlen(result, max_len);
            msg = result;
        }
    }

    if (msg != NULL) {
        assert(msg != buf || len <= max_len);
        ttywrite(msg, len, 1);
    }
}

/**
 * Handle a property change event.
 * Currently only used to resize the terminal when the native window's size
 * changes.
 * @param   event   The key event
 */
static void
handle_property_event(screen_event_t const event)
{
    // Get the property that has changed.
    int name;
    if (screen_get_event_property_iv(event, SCREEN_PROPERTY_NAME,
                                     &name) == -1) {
        perror("screen_get_event_property_iv(name)");
        exit(EXIT_FAILURE);
    }

    if (name == SCREEN_PROPERTY_SIZE) {
        // Get the new window size.
        int newsize[2];
        if (screen_get_window_property_iv(window, SCREEN_PROPERTY_SIZE,
                                          newsize) == -1) {
            perror("screen_get_window_property_iv(size)");
            exit(EXIT_FAILURE);
        }

        resize_window(newsize[0], newsize[1]);
    }
}

/**
 * Screen event dispatcher.
 */
static void
screen_event(void)
{
    screen_event_t event;
    screen_create_event(&event);
    if (screen_get_event(context, event, 0) == -1) {
        perror("screen_get_event");
        exit(EXIT_FAILURE);
    }

    int type;
    if (screen_get_event_property_iv(event, SCREEN_PROPERTY_TYPE, &type) == -1) {
        perror("screen_get_event_property_iv(type)");
        exit(EXIT_FAILURE);
    }

    switch (type) {
    case SCREEN_EVENT_MANAGER:
        // The only manager event right now is to exit.
        exit(EXIT_SUCCESS);
        break;

    case SCREEN_EVENT_KEYBOARD:
        handle_keyboard_event(event);
        break;

    case SCREEN_EVENT_PROPERTY:
        handle_property_event(event);
        break;
    }
}

/**
 * Read input from the terminal when it becomes available and update the window
 * to display the new contents.
 * @param   coid    Connection ID on which to send pulse for pending events
 */
static void
tty_event(int const coid)
{
    uint64_t const start = clock_gettime_mon_ns();

    for (;;) {
        // Get data from the pseudo terminal.
        ttyread();

        // Check if there is more data to read.
        int const cond = ionotify(ttyfd, _NOTIFY_ACTION_POLLARM,
                                  _NOTIFY_COND_INPUT, &sigev_tty);
        if (cond == 0) {
            break;
        }

        // Let the loop run for at most 16ms.
        // In case there is a continuous stream of events, break out of the
        // loop, redraw the screen and handle any other events.
        if ((clock_gettime_mon_ns() - start) > 16000000) {
            // Queue a TTY_EVENT pulse so that this function is called again
            // after any screen events are handled. We know that there is more
            // to read, because ionotify() said so.
            MsgSendPulse(coid, -1, TTY_EVENT, 0);
            break;
        }
    }

    draw();
}

////////////////////////////////////////////////////////////////////////////////
//
// ST X interface, re-implemented for QNX Screen
//
////////////////////////////////////////////////////////////////////////////////

/**
 * Create the terminal window and the associated terminal.
 * @param   cols    Terminal width, in characters
 * @param   height  Terminal height, in lines
 */
void
xinit(int const cols, int const rows)
{
    // Set up colours.
    init_colours();

    // Set up font.
    init_font();

    // Set up terminfo.
    init_terminfo();

    // Calculate window size.
    calc_window_size(cols, rows);

    // Create an application context.
    if (screen_create_context(&context, SCREEN_APPLICATION_CONTEXT) == -1) {
        perror("screen_create_context");
        exit(EXIT_FAILURE);
    }

    if (!st_create_window()) {
        exit(EXIT_FAILURE);
    }

    // Create the shell, and obtain a file descriptor for the terminal.
    // /bin/sh is just a fallback, as the function will find the right shell to
    // use, based on the SHELL environment variable or the passwd file.
    // This call already exits if it fails, no need to check for an error.
    ttyfd = ttynew(opt_line, "/bin/sh", opt_io, opt_cmd);
    ttyresize(window_width, window_height);
}

void
xsetmode(int set, unsigned flags)
{
    dprint("%s: Not implemented\n", __func__);
}

void
xsetpointermotion(int set)
{
    dprint("%s: Not implemented\n", __func__);
}

int
xsetcursor(int cursor)
{
    dprint("%s: Not implemented\n", __func__);
    return 0;
}

int
xgetcolor(int x, unsigned char *r, unsigned char *g, unsigned char *b)
{
    dprint("%s: Not implemented\n", __func__);
    return 0;
}

/**
 * Set a new window title.
 * @param   title   The new title to set
 */
void
xsettitle(char *title)
{
    if (title == NULL) {
        // Called from resettitle().
        title = DEFAULT_TITLE;
    }

    screen_event_t event;
    screen_create_event(&event);

    char title_buf[64];
    snprintf(title_buf, sizeof(title_buf), "Title=%s", title);

    int type = SCREEN_EVENT_MANAGER;
    screen_set_event_property_iv(event, SCREEN_PROPERTY_TYPE, &type);
    screen_set_event_property_cv(event, SCREEN_PROPERTY_USER_DATA,
                                 sizeof(title_buf), title_buf);
    screen_set_event_property_pv(event, SCREEN_PROPERTY_WINDOW,
                                 (void **)&window);
    screen_set_event_property_pv(event, SCREEN_PROPERTY_CONTEXT,
                                 (void **)&context);

    screen_inject_event(NULL, event);
}

void
xseticontitle(char *p)
{
    dprint("%s: Not implemented\n", __func__);
}

void
xsetsel(char *str)
{
    dprint("%s: Not implemented\n", __func__);
}

void
xbell(void)
{
    dprint("%s: Not implemented\n", __func__);
}

void
xclipcopy(void)
{
    dprint("%s: Not implemented\n", __func__);
}

int
xsetcolorname(int x, const char *name)
{
    dprint("%s: Not implemented\n", __func__);
    return 0;
}

void
xloadcols(void)
{
    init_colours();
}

/**
 * Draw a line of characters.
 * @param   line    An array of glyphs for the line
 * @param   x1      Start column
 * @param   y       Row number
 * @param   x2      End column
 */
void
xdrawline(Line line, int x1, int y, int x2)
{
    // Determine initial position in pixels.
    int xpos = x1 * glyph_width + margin_size;
    int ypos = y * line_height + margin_size;

    // Draw text.
    for (int i = x1; i < x2; i++) {
        drawglyph(xpos, ypos, line[i]);
        xpos += glyph_width;
    }
}

/**
 * Re-draw the cursor, after it was moved.
 * @param   cx  New column number
 * @param   cy  New row number
 * @param   g   Glyph at cursor position
 * @param   ox  Old column number
 * @param   oy  Old row number
 * @param   og  Glyph at old cursor position
 */
void
xdrawcursor(int cx, int cy, Glyph g, int ox, int oy, Glyph og)
{
    // Restore glyph at old position.
    int oxpos = ox * glyph_width + margin_size;
    int oypos = oy * line_height + margin_size;
    drawglyph(oxpos, oypos, og);

    // Draw new cursor.
    int xpos = cx * glyph_width + margin_size;
    int ypos = cy * line_height + margin_size;
    g.bg = CURSOR;
    g.fg = BACKGROUND;
    drawglyph(xpos, ypos, g);

    cursor_x = cx;
    cursor_y = cy;
}

/**
 * Start a drawing operation.
 * Called before any calls to xdrawline() and xdrawcursor().
 * @return  Always 1
 */
int
xstartdraw(void)
{
    return 1;
}

/**
 * Finish a drawing operation.
 * Called after any calls to xdrawline() and xdrawcursor().
 */
void
xfinishdraw(void)
{
    screen_post_window(window, buffer, 0, NULL, 0);
}

void
xximspot(int x, int y)
{
    dprint("%s: Not implemented\n", __func__);
}

/**
 * Run the event loop.
 */
void
run()
{
    // Create a channel for the event loop.
    int const chid = ChannelCreate(_NTO_CHF_PRIVATE);
    if (chid == -1) {
        perror("ChannelCreate");
        exit(EXIT_FAILURE);
    }

    // Create a local connection to use for sending pulses.
    int const coid = ConnectAttach(0, 0, chid, _NTO_SIDE_CHANNEL, 0);
    if (coid == -1) {
        perror("ConnectAttach");
        exit(EXIT_FAILURE);
    }

    // Register a pulse event for Screen.
    SIGEV_PULSE_INIT(&sigev_screen, coid, -1, SCREEN_EVENT, 0);
    if (screen_register_event(context, &sigev_screen) == -1) {
        perror("screen_register_event");
        exit(EXIT_FAILURE);
    }

    if (screen_notify(context, SCREEN_NOTIFY_EVENT, NULL, &sigev_screen) == -1) {
        perror("screen_notify");
        exit(EXIT_FAILURE);
    }

    // Register a pulse event for the terminal file descriptor.
    SIGEV_PULSE_INIT(&sigev_tty, coid, -1, TTY_EVENT, 0);
    if (MsgRegisterEvent(&sigev_tty, ttyfd) == -1) {
        perror("MsgRegisterEvent");
        exit(EXIT_FAILURE);
    }

    // Arm the terminal notification, reading any pending data.
    int const cond = ionotify(ttyfd, _NOTIFY_ACTION_POLLARM,
                              _NOTIFY_COND_INPUT, &sigev_tty);
    if (cond == _NOTIFY_COND_INPUT) {
        tty_event(coid);
    }

    xsettitle(NULL);

    for (;;) {
        // Wait for a pulse.
        struct _pulse st_pulse;
        if (MsgReceivePulse(chid, &st_pulse, sizeof(st_pulse), NULL) == -1) {
            perror("MsgReceivePulse");
            exit(EXIT_FAILURE);
        }

        if (st_pulse.code == SCREEN_EVENT) {
            screen_event();
        } else if (st_pulse.code == TTY_EVENT) {
            tty_event(coid);
        } else {
            fprintf(stderr, "Unknown pulse %d\n", st_pulse.code);
        }
    }
}

#endif
