// QNX link shims for symbols the TUI/CLI path never calls.
//
//  * preadv/pwritev: QNX libc has no vectored positional I/O; implement them over
//    pread/pwrite. (std.Io.Threaded references them.)
//  * ma_*/ot_image_*/otv_*: audio (miniaudio), image (lcms2/webp) and video (FFmpeg)
//    are not part of the TUI/CLI build. The Zig side references these entry points, so
//    they must resolve at link time; they are never reached at runtime. Returning an
//    error/null is the correct "feature absent" behaviour.
#include <sys/uio.h>
#include <unistd.h>
#include <stddef.h>

ssize_t preadv(int fd, const struct iovec *iov, int iovcnt, off_t offset) {
    ssize_t total = 0;
    for (int i = 0; i < iovcnt; i++) {
        ssize_t n = pread(fd, iov[i].iov_base, iov[i].iov_len, offset);
        if (n < 0) return total ? total : n;
        total += n;
        offset += n;
        if ((size_t)n < iov[i].iov_len) break;
    }
    return total;
}

ssize_t pwritev(int fd, const struct iovec *iov, int iovcnt, off_t offset) {
    ssize_t total = 0;
    for (int i = 0; i < iovcnt; i++) {
        ssize_t n = pwrite(fd, iov[i].iov_base, iov[i].iov_len, offset);
        if (n < 0) return total ? total : n;
        total += n;
        offset += n;
        if ((size_t)n < iov[i].iov_len) break;
    }
    return total;
}

// ---- miniaudio (audio not built) ------------------------------------------
int ma_audio_buffer_ref_uninit(void) { return -1; }
int ma_context_uninit(void) { return -1; }
int ma_data_source_uninit(void) { return -1; }
int ma_device_stop(void) { return -1; }
int ma_device_uninit(void) { return -1; }
int ma_engine_uninit(void) { return -1; }
int ma_pcm_rb_uninit(void) { return -1; }
int ma_sound_group_uninit(void) { return -1; }
int ma_sound_stop(void) { return -1; }
int ma_sound_uninit(void) { return -1; }

// ---- image (lcms2/webp shims not built) -----------------------------------
int ot_image_icc_transform_rgba(void) { return -1; }
int ot_image_png_decode(void) { return -1; }
int ot_image_resize_rgba(void) { return -1; }

// ---- video (FFmpeg shim not built) ----------------------------------------
int otv_cancel(void) { return -1; }
int otv_close(void) { return -1; }
int otv_decode_frame(void) { return -1; }
int otv_last_error(void) { return -1; }
int otv_seek(void) { return -1; }
int otv_set_output_size(void) { return -1; }
int otv_stream_error(void) { return -1; }
