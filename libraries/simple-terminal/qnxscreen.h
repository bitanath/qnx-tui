#ifndef QNXSCREEN_H
#define QNXSCREEN_H

#include <screen/screen.h>
#include <sys/keycodes.h>
#include <fontconfig/fontconfig.h>

typedef int KeySym;

#define XC_xterm 0

#define ShiftMask       KEYMOD_SHIFT
#define ControlMask     KEYMOD_CTRL
#define Mod1Mask        KEYMOD_ALT
#define Mod2Mask        KEYMOD_NUM_LOCK

#define XK_BackSpace    KEYCODE_BACKSPACE
#define XK_Break        KEYCODE_BREAK
#define XK_C            KEYCODE_C
#define XK_Delete       KEYCODE_DELETE
#define XK_Down         KEYCODE_DOWN
#define XK_End          KEYCODE_END
#define XK_F1           KEYCODE_F1
#define XK_Home         KEYCODE_HOME
#define XK_Insert       KEYCODE_INSERT
#define XK_KP_Add       KEYCODE_KP_PLUS
#define XK_KP_Begin     KEYCODE_KP_HOME
#define XK_KP_Down      KEYCODE_KP_DOWN
#define XK_KP_Decimal   KEYCODE_KP_DELETE
#define XK_KP_Delete    KEYCODE_KP_DELETE
#define XK_KP_Divide    KEYCODE_KP_DIVIDE
#define XK_KP_End       KEYCODE_KP_END
#define XK_KP_Enter     KEYCODE_KP_ENTER
#define XK_KP_Home      KEYCODE_KP_HOME
#define XK_KP_Insert    KEYCODE_KP_INSERT
#define XK_KP_Left      KEYCODE_KP_LEFT
#define XK_KP_Multiply  KEYCODE_KP_MULTIPLY
#define XK_KP_Next      KEYCODE_KP_PG_DOWN
#define XK_KP_Prior     KEYCODE_KP_PG_UP
#define XK_KP_Right     KEYCODE_KP_RIGHT
#define XK_KP_Subtract  KEYCODE_KP_MINUS
#define XK_KP_Up        KEYCODE_KP_UP
#define XK_Left         KEYCODE_LEFT
#define XK_Next         KEYCODE_PG_DOWN
#define XK_Num_Lock     KEYCODE_NUM_LOCK
#define XK_Print        KEYCODE_PRINT
#define XK_Prior        KEYCODE_PG_UP
#define XK_Return       KEYCODE_RETURN
#define XK_Right        KEYCODE_RIGHT
#define XK_Up           KEYCODE_UP
#define XK_V            KEYCODE_V
#define XK_Y            KEYCODE_Y

enum {
    Button0,
    Button1,
    Button2,
    Button3,
    Button4,
    Button5
};

typedef int Atom;
typedef unsigned long Time;
typedef struct {} XftDraw;
typedef struct {} XftColor;
typedef struct {} XftGlyphFontSpec;
typedef struct {} XftFont;
typedef struct {} GC;
typedef struct {} Display;
typedef struct {} Colormap;
typedef struct {} Window;
typedef struct {} Visual;
typedef struct {} Drawable;
typedef struct {} XIM;
typedef struct {} XIC;
typedef struct {} XPoint;
typedef struct {} XPointer;
typedef struct {} XEvent;
typedef struct {} XVaNestedList;
typedef struct {} XSetWindowAttributes;

#endif
