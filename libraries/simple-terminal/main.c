#include <stdlib.h>
#include <errno.h>
#include <math.h>
#include <limits.h>
#include <locale.h>
#include <signal.h>
#include <sys/select.h>
#include <time.h>
#include <unistd.h>
#include <libgen.h>
#include <wchar.h>

char *argv0;
#include "arg.h"
#include "st.h"
#include "win.h"

#include <fontconfig/fontconfig.h>

#ifndef __QNX__
#include <X11/Xlib.h>
/*
 * Default columns and rows numbers
 */

static unsigned int cols = 80;
static unsigned int rows = 24;
#else
extern unsigned cols;
extern unsigned rows;
#endif

static void
usage(void)
{
	die("usage: %s [-aiv] [-c class] [-f font] [-g geometry]"
	    " [-n name] [-o file]\n"
	    "          [-T title] [-t title] [-w windowid]"
	    " [[-e] command [args ...]]\n"
	    "       %s [-aiv] [-c class] [-f font] [-g geometry]"
	    " [-n name] [-o file]\n"
	    "          [-T title] [-t title] [-w windowid] -l line"
	    " [stty_args ...]\n", argv0, argv0);
}

int
main(int argc, char *argv[])
{
#ifndef __QNX__
	int isfixed = 0;
	int left = 0;
	int top = 0;
	int gm;
#endif

	ARGBEGIN {
	case 'a':
		allowaltscreen = 0;
		break;
	case 'c':
		opt_class = EARGF(usage());
		break;
	case 'e':
		if (argc > 0)
			--argc, ++argv;
		goto run;
	case 'f':
		opt_font = EARGF(usage());
		break;
#ifndef __QNX__
	case 'g':
		gm = XParseGeometry(EARGF(usage()),
				&left, &top, &cols, &rows);
		break;
	case 'i':
		isfixed = 1;
		break;
#endif
	case 'o':
		opt_io = EARGF(usage());
		break;
	case 'l':
		opt_line = EARGF(usage());
		break;
	case 'n':
		opt_name = EARGF(usage());
		break;
	case 't':
	case 'T':
		opt_title = EARGF(usage());
		break;
	case 'w':
		opt_embed = EARGF(usage());
		break;
#if 0
	case 'v':
		die("%s " VERSION "\n", argv0);
		break;
#endif
	default:
		usage();
	} ARGEND;

run:
	if (argc > 0) /* eat all remaining arguments */
		opt_cmd = argv;

	if (!opt_title)
		opt_title = (opt_line || !opt_cmd) ? "st" : opt_cmd[0];

	setlocale(LC_CTYPE, "");
	cols = MAX(cols, 1);
	rows = MAX(rows, 1);
	tnew(cols, rows);
	FcInit();
	xinit(cols, rows);
	selinit();
	run();

	return 0;
}
