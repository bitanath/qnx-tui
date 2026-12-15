/*
 * libnoslog — an LD_PRELOAD shim that quiets the QNX Sensor Framework's slog2
 * output. For the file_camera feed that cyclops drives, the sensor logs every
 * decoded frame at INFO/DEBUG, which buries cyclops's NOTICE alerts in a bare
 * `slog2info -a -w`.
 *
 * The sensor registers its buffer set without SLOG2_DYNAMIC_VERBOSITY, so it
 * caches its verbosity in-process and ignores `slog2info -V`; the only way to
 * quiet it is to interpose its slog2 write calls. This drops anything above
 * SLOG2_NOTICE (INFO/DEBUG1/DEBUG2) and forwards everything at NOTICE or higher
 * (ERROR/WARNING/NOTICE) to the real libslog2 via dlsym(RTLD_NEXT, ...).
 *
 * Build:  qcc -Vgcc_ntoaarch64le -shared -O2 -fPIC -o libnoslog.so noslog.c
 * Deploy: start the sensor with LD_PRELOAD=/proc/boot/libm.so.3:/data/qnxgui/libnoslog.so
 */
#include <sys/slog2.h>
#include <stdarg.h>
#include <dlfcn.h>

#define KEEP_MAX SLOG2_NOTICE /* 4: keep ERROR/WARNING/NOTICE, drop INFO/DEBUG */

typedef int (*vslog2f_fn)(slog2_buffer_t, unsigned short, unsigned char, const char *, va_list);
typedef int (*slog2c_fn)(slog2_buffer_t, unsigned short, unsigned char, const char *);

int vslog2f(slog2_buffer_t buffer, unsigned short code, unsigned char severity, const char *format, va_list arglist) {
    if (severity > KEEP_MAX) return 0;
    static vslog2f_fn real;
    if (real == 0) real = (vslog2f_fn)dlsym(RTLD_NEXT, "vslog2f");
    return real != 0 ? real(buffer, code, severity, format, arglist) : 0;
}

int slog2f(slog2_buffer_t buffer, unsigned short code, unsigned char severity, const char *format, ...) {
    if (severity > KEEP_MAX) return 0;
    va_list arglist;
    va_start(arglist, format);
    static vslog2f_fn real;
    if (real == 0) real = (vslog2f_fn)dlsym(RTLD_NEXT, "vslog2f");
    const int rc = real != 0 ? real(buffer, code, severity, format, arglist) : 0;
    va_end(arglist);
    return rc;
}

int slog2c(slog2_buffer_t buffer, unsigned short code, unsigned char severity, const char *data) {
    if (severity > KEEP_MAX) return 0;
    static slog2c_fn real;
    if (real == 0) real = (slog2c_fn)dlsym(RTLD_NEXT, "slog2c");
    return real != 0 ? real(buffer, code, severity, data) : 0;
}
