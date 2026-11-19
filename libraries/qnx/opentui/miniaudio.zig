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
    pub const pthread_mutex_wakeup_np = __root.pthread_mutex_wakeup_np;
    pub const pthread_mutex_destroy = __root.pthread_mutex_destroy;
    pub const pthread_mutex_init = __root.pthread_mutex_init;
    pub const pthread_mutex_lock = __root.pthread_mutex_lock;
    pub const pthread_mutex_timedlock = __root.pthread_mutex_timedlock;
    pub const pthread_mutex_timedlock_monotonic = __root.pthread_mutex_timedlock_monotonic;
    pub const pthread_mutex_timedlock_np = __root.pthread_mutex_timedlock_np;
    pub const pthread_mutex_clocklock = __root.pthread_mutex_clocklock;
    pub const pthread_mutex_trylock = __root.pthread_mutex_trylock;
    pub const pthread_mutex_unlock = __root.pthread_mutex_unlock;
    pub const pthread_mutex_consistent = __root.pthread_mutex_consistent;
    pub const pthread_mutex_getprioceiling = __root.pthread_mutex_getprioceiling;
    pub const pthread_mutex_setprioceiling = __root.pthread_mutex_setprioceiling;
    pub const _mutex_lock = __root._mutex_lock;
    pub const _mutex_trylock = __root._mutex_trylock;
    pub const _mutex_haslock = __root._mutex_haslock;
    pub const _mutex_owner = __root._mutex_owner;
    pub const _mutex_init = __root._mutex_init;
    pub const _mutex_isfree = __root._mutex_isfree;
    pub const ma_mutex_init = __root.ma_mutex_init;
    pub const ma_mutex_uninit = __root.ma_mutex_uninit;
    pub const ma_mutex_lock = __root.ma_mutex_lock;
    pub const ma_mutex_unlock = __root.ma_mutex_unlock;
    pub const np = __root.pthread_mutex_wakeup_np;
    pub const destroy = __root.pthread_mutex_destroy;
    pub const init = __root.pthread_mutex_init;
    pub const lock = __root.pthread_mutex_lock;
    pub const timedlock = __root.pthread_mutex_timedlock;
    pub const monotonic = __root.pthread_mutex_timedlock_monotonic;
    pub const clocklock = __root.pthread_mutex_clocklock;
    pub const trylock = __root.pthread_mutex_trylock;
    pub const unlock = __root.pthread_mutex_unlock;
    pub const consistent = __root.pthread_mutex_consistent;
    pub const getprioceiling = __root.pthread_mutex_getprioceiling;
    pub const setprioceiling = __root.pthread_mutex_setprioceiling;
    pub const haslock = __root._mutex_haslock;
    pub const owner = __root._mutex_owner;
    pub const isfree = __root._mutex_isfree;
    pub const uninit = __root.ma_mutex_uninit;
};
const union_unnamed_3 = extern union {
    __clockid: c_int,
};
pub const struct__sync_cond = extern struct {
    __u: union_unnamed_3 = @import("std").mem.zeroes(union_unnamed_3),
    __owner: c_uint = 0,
    pub const pthread_cond_broadcast = __root.pthread_cond_broadcast;
    pub const pthread_cond_destroy = __root.pthread_cond_destroy;
    pub const pthread_cond_init = __root.pthread_cond_init;
    pub const pthread_cond_signal = __root.pthread_cond_signal;
    pub const pthread_cond_wait = __root.pthread_cond_wait;
    pub const pthread_cond_timedwait = __root.pthread_cond_timedwait;
    pub const __pthread_cond_timedwait = __root.__pthread_cond_timedwait;
    pub const pthread_cond_clockwait = __root.pthread_cond_clockwait;
    pub const broadcast = __root.pthread_cond_broadcast;
    pub const destroy = __root.pthread_cond_destroy;
    pub const init = __root.pthread_cond_init;
    pub const signal = __root.pthread_cond_signal;
    pub const wait = __root.pthread_cond_wait;
    pub const timedwait = __root.pthread_cond_timedwait;
    pub const clockwait = __root.pthread_cond_clockwait;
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
    pub const pthread_rwlock_destroy = __root.pthread_rwlock_destroy;
    pub const pthread_rwlock_init = __root.pthread_rwlock_init;
    pub const pthread_rwlock_rdlock = __root.pthread_rwlock_rdlock;
    pub const pthread_rwlock_tryrdlock = __root.pthread_rwlock_tryrdlock;
    pub const pthread_rwlock_timedrdlock = __root.pthread_rwlock_timedrdlock;
    pub const pthread_rwlock_clockrdlock = __root.pthread_rwlock_clockrdlock;
    pub const pthread_rwlock_wrlock = __root.pthread_rwlock_wrlock;
    pub const pthread_rwlock_trywrlock = __root.pthread_rwlock_trywrlock;
    pub const pthread_rwlock_timedwrlock = __root.pthread_rwlock_timedwrlock;
    pub const pthread_rwlock_clockwrlock = __root.pthread_rwlock_clockwrlock;
    pub const pthread_rwlock_unlock = __root.pthread_rwlock_unlock;
    pub const destroy = __root.pthread_rwlock_destroy;
    pub const init = __root.pthread_rwlock_init;
    pub const rdlock = __root.pthread_rwlock_rdlock;
    pub const tryrdlock = __root.pthread_rwlock_tryrdlock;
    pub const timedrdlock = __root.pthread_rwlock_timedrdlock;
    pub const clockrdlock = __root.pthread_rwlock_clockrdlock;
    pub const wrlock = __root.pthread_rwlock_wrlock;
    pub const trywrlock = __root.pthread_rwlock_trywrlock;
    pub const timedwrlock = __root.pthread_rwlock_timedwrlock;
    pub const clockwrlock = __root.pthread_rwlock_clockwrlock;
    pub const unlock = __root.pthread_rwlock_unlock;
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
pub const _Sysch_t = u8;
pub const char16_t = c_ushort;
pub const char32_t = c_uint;
pub extern fn _Locksyslock(__lockno: c_int) void;
pub extern fn _Unlocksyslock(__lockno: c_int) void;
pub const rsize_t = _Sizet;
pub const ptrdiff_t = _Ptrdifft;
pub const wchar_t = _Wchart;
pub const max_align_t = _Maxalignt;
pub const ma_int8 = i8;
pub const ma_uint8 = u8;
pub const ma_int16 = c_short;
pub const ma_uint16 = c_ushort;
pub const ma_int32 = c_int;
pub const ma_uint32 = c_uint;
pub const ma_int64 = c_longlong;
pub const ma_uint64 = c_ulonglong;
pub const ma_uintptr = ma_uint64;
pub const ma_bool8 = ma_uint8;
pub const ma_bool32 = ma_uint32;
pub const ma_float = f32;
pub const ma_double = f64;
pub const ma_handle = ?*anyopaque;
pub const ma_ptr = ?*anyopaque;
pub const ma_proc = ?*const fn () callconv(.c) void;
pub extern var __cpu_flags: _Uint64t;
pub const time_t = _Timet;
pub const time32_t = _Time32t;
pub const time64_t = _Time64t;
pub const clock_t = _Uint32t;
pub const timer_t = c_int;
pub const clockid_t = c_int;
pub const struct_timespec = extern struct {
    tv_sec: _Timet align(2) = 0,
    tv_nsec: c_long align(2) = 0,
    pub const nanosleep = __root.nanosleep;
    pub const nanospin = __root.nanospin;
    pub const nsec2timespec = __root.nsec2timespec;
    pub const timespec2nsec = __root.timespec2nsec;
    pub const __timespec2nsec = __root.__timespec2nsec;
    pub const timespecadd = __root.timespecadd;
    pub const timespec_get = __root.timespec_get;
    pub const get = __root.timespec_get;
};
pub extern fn _sysconf(__name: c_int) c_long;
pub const struct_itimerspec = extern struct {
    it_value: struct_timespec = @import("std").mem.zeroes(struct_timespec),
    it_interval: struct_timespec = @import("std").mem.zeroes(struct_timespec),
};
pub const union_sigval = extern union {
    sival_int: c_int align(2),
    sival_ptr: ?*anyopaque align(2),
    sival_long: c_long align(2),
    sival_ulong: c_ulong align(2),
};
const union_unnamed_6 = extern union {
    __sigev_signo: c_int align(2),
    __sigev_coid: c_int align(2),
    __sigev_id: c_int align(2),
    __sigev_notify_function: ?*const fn (union_sigval) callconv(.c) void align(2),
    __sigev_addr: [*c]volatile c_uint align(2),
    __sigev_handle: c_uint align(2),
};
const struct_unnamed_8 = extern struct {
    __sigev_code: c_short = 0,
    __sigev_priority: c_short = 0,
};
pub const struct___timespec = extern struct {
    __tv_sec: _Timet align(2) = 0,
    __tv_nsec: c_long align(2) = 0,
};
const struct_unnamed_10 = extern struct {
    __ss_low_priority: c_int align(2) = 0,
    __ss_max_repl: c_int align(2) = 0,
    __ss_repl_period: struct___timespec = @import("std").mem.zeroes(struct___timespec),
    __ss_init_budget: struct___timespec = @import("std").mem.zeroes(struct___timespec),
};
const union_unnamed_9 = extern union {
    __reserved: [8]c_int align(2),
    __ss: struct_unnamed_10 align(2),
};
pub const struct___sched_param = extern struct {
    __sched_priority: c_int align(2) = 0,
    __sched_curpriority: c_int align(2) = 0,
    __ss_un: union_unnamed_9 = @import("std").mem.zeroes(union_unnamed_9),
};
pub const struct__thread_attr = extern struct {
    __flags: c_int align(2) = 0,
    __stacksize: _Sizet align(2) = 0,
    __stackaddr: ?*anyopaque align(2) = null,
    __reserved0: _Uintptrt align(2) = 0,
    __policy: c_int align(2) = 0,
    __param: struct___sched_param = @import("std").mem.zeroes(struct___sched_param),
    __guardsize: c_uint align(2) = 0,
    __prealloc: c_uint align(2) = 0,
    __reserved1: _Uintptrt align(2) = 0,
    pub const pthread_attr_destroy = __root.pthread_attr_destroy;
    pub const pthread_attr_getdetachstate = __root.pthread_attr_getdetachstate;
    pub const pthread_attr_getstack = __root.pthread_attr_getstack;
    pub const pthread_attr_getstackaddr = __root.pthread_attr_getstackaddr;
    pub const pthread_attr_getstacksize = __root.pthread_attr_getstacksize;
    pub const pthread_attr_getpersistentstate_np = __root.pthread_attr_getpersistentstate_np;
    pub const pthread_attr_getsuspendstate_np = __root.pthread_attr_getsuspendstate_np;
    pub const pthread_attr_init = __root.pthread_attr_init;
    pub const pthread_attr_setdetachstate = __root.pthread_attr_setdetachstate;
    pub const pthread_attr_setstack = __root.pthread_attr_setstack;
    pub const pthread_attr_setstackaddr = __root.pthread_attr_setstackaddr;
    pub const pthread_attr_setstacksize = __root.pthread_attr_setstacksize;
    pub const pthread_attr_setpersistentstate_np = __root.pthread_attr_setpersistentstate_np;
    pub const pthread_attr_setsuspendstate_np = __root.pthread_attr_setsuspendstate_np;
    pub const pthread_attr_getguardsize = __root.pthread_attr_getguardsize;
    pub const pthread_attr_setguardsize = __root.pthread_attr_setguardsize;
    pub const pthread_attr_getstacklazy = __root.pthread_attr_getstacklazy;
    pub const pthread_attr_setstacklazy = __root.pthread_attr_setstacklazy;
    pub const pthread_attr_getstackprealloc = __root.pthread_attr_getstackprealloc;
    pub const pthread_attr_setstackprealloc = __root.pthread_attr_setstackprealloc;
    pub const pthread_attr_getinheritsched = __root.pthread_attr_getinheritsched;
    pub const pthread_attr_getschedparam = __root.pthread_attr_getschedparam;
    pub const pthread_attr_getschedpolicy = __root.pthread_attr_getschedpolicy;
    pub const pthread_attr_getscope = __root.pthread_attr_getscope;
    pub const pthread_attr_setinheritsched = __root.pthread_attr_setinheritsched;
    pub const pthread_attr_setschedparam = __root.pthread_attr_setschedparam;
    pub const pthread_attr_setschedpolicy = __root.pthread_attr_setschedpolicy;
    pub const pthread_attr_setscope = __root.pthread_attr_setscope;
    pub const destroy = __root.pthread_attr_destroy;
    pub const getdetachstate = __root.pthread_attr_getdetachstate;
    pub const getstack = __root.pthread_attr_getstack;
    pub const getstackaddr = __root.pthread_attr_getstackaddr;
    pub const getstacksize = __root.pthread_attr_getstacksize;
    pub const np = __root.pthread_attr_getpersistentstate_np;
    pub const init = __root.pthread_attr_init;
    pub const setdetachstate = __root.pthread_attr_setdetachstate;
    pub const setstack = __root.pthread_attr_setstack;
    pub const setstackaddr = __root.pthread_attr_setstackaddr;
    pub const setstacksize = __root.pthread_attr_setstacksize;
    pub const getguardsize = __root.pthread_attr_getguardsize;
    pub const setguardsize = __root.pthread_attr_setguardsize;
    pub const getstacklazy = __root.pthread_attr_getstacklazy;
    pub const setstacklazy = __root.pthread_attr_setstacklazy;
    pub const getstackprealloc = __root.pthread_attr_getstackprealloc;
    pub const setstackprealloc = __root.pthread_attr_setstackprealloc;
    pub const getinheritsched = __root.pthread_attr_getinheritsched;
    pub const getschedparam = __root.pthread_attr_getschedparam;
    pub const getschedpolicy = __root.pthread_attr_getschedpolicy;
    pub const getscope = __root.pthread_attr_getscope;
    pub const setinheritsched = __root.pthread_attr_setinheritsched;
    pub const setschedparam = __root.pthread_attr_setschedparam;
    pub const setschedpolicy = __root.pthread_attr_setschedpolicy;
    pub const setscope = __root.pthread_attr_setscope;
};
pub const pthread_attr_t = struct__thread_attr;
const union_unnamed_7 = extern union {
    __st: struct_unnamed_8 align(2),
    __sigev_notify_attributes: [*c]pthread_attr_t align(2),
    __sigev_memop: c_int align(2),
};
pub const struct_sigevent = extern struct {
    sigev_notify: c_int align(2) = 0,
    __sigev_un1: union_unnamed_6 = @import("std").mem.zeroes(union_unnamed_6),
    sigev_value: union_sigval = @import("std").mem.zeroes(union_sigval),
    __sigev_un2: union_unnamed_7 = @import("std").mem.zeroes(union_unnamed_7),
};
pub extern fn clock_getres(__clock_id: clockid_t, __res: [*c]struct_timespec) c_int;
pub extern fn clock_gettime(__clock_id: clockid_t, __tp: [*c]struct_timespec) c_int;
pub extern fn clock_gettime_ns(__clock_id: clockid_t, __now_ns: [*c]_Uint64t) c_int;
pub extern fn clock_gettime_rt_ns() _Uint64t;
pub extern fn clock_gettime_mon_ns() _Uint64t;
pub extern fn clock_cycles_to_ns(__cycles: _Uint64t) _Uint64t;
pub extern fn clock_cycles_to_time_ns(__cycles: _Uint64t, __clock_id: clockid_t, __time_ns: [*c]_Uint64t) c_int;
pub extern fn clock_settime(__clock_id: clockid_t, __tp: [*c]const struct_timespec) c_int;
pub const pid_t = c_int;
pub extern fn clock_getcpuclockid(__pid: pid_t, __clock_id: [*c]clockid_t) c_int;
pub extern fn nanosleep(__rqtp: [*c]const struct_timespec, __rmtp: [*c]struct_timespec) c_int;
pub extern fn timer_create(__clock_id: clockid_t, __evp: [*c]struct_sigevent, __timerid: [*c]timer_t) c_int;
pub extern fn timer_delete(__timerid: timer_t) c_int;
pub extern fn timer_getoverrun(__timerid: timer_t) c_int;
pub extern fn timer_gettime(__timerid: timer_t, __value: [*c]struct_itimerspec) c_int;
pub extern fn timer_settime(__timerid: timer_t, __flags: c_int, __value: [*c]const struct_itimerspec, __ovalue: [*c]struct_itimerspec) c_int;
pub extern fn nanosleep_abs(__clock_id: clockid_t, __rqtp: [*c]const struct_timespec) c_int;
pub extern fn nanosleep_rel(__clock_id: clockid_t, __rqtp: [*c]const struct_timespec, __rmtp: [*c]struct_timespec) c_int;
pub extern fn clock_nanosleep(__clock_id: clockid_t, __flags: c_int, __rqtp: [*c]const struct_timespec, __rmtp: [*c]struct_timespec) c_int;
pub extern fn timer_getexpstatus(__timerid: timer_t) c_int;
pub extern fn nanospin_calibrate(__disable: c_int) c_int;
pub extern fn nanospin(__rqtp: [*c]const struct_timespec) c_int;
pub extern fn nanospin_count(__count: c_ulong) void;
pub extern fn nanospin_ns(__nsec: c_ulong) c_int;
pub extern fn nanospin_ns_to_count(__nsec: c_ulong) c_ulong;
pub extern fn timer_timeout(__id: clockid_t, __flags: c_uint, __notify: [*c]const struct_sigevent, __ntime: [*c]const struct_timespec, __otime: [*c]struct_timespec) c_int;
pub extern fn timer_timeout_r(__id: clockid_t, __flags: c_uint, __notify: [*c]const struct_sigevent, __ntime: [*c]const struct_timespec, __otime: [*c]struct_timespec) c_int;
pub extern fn nsec2timespec(__ts: [*c]struct_timespec, __nsec: _Uint64t) void;
pub extern fn timespec2nsec(__ts: [*c]const struct_timespec) _Uint64t;
pub fn __timespec2nsec(__ts: [*c]const struct_timespec) callconv(.c) _Uint64t {
    _ = &__ts;
    var result: _Uint64t = undefined;
    _ = &result;
    if (__builtin.mul_overflow(@as(_Uint64t, @bitCast(@as(c_int, __ts.*.tv_sec))), @as(c_ulonglong, 1000000000), &result)) {
        return ~@as(_Uint64t, @bitCast(@as(c_int, @as(c_int, 0))));
    }
    if (__builtin.add_overflow(result, __ts.*.tv_nsec, &result)) {
        if (__ts.*.tv_nsec < @as(c_long, 0)) {
            return 0;
        } else {
            return ~@as(_Uint64t, @bitCast(@as(c_int, @as(c_int, 0))));
        }
    }
    return result;
}
pub extern fn timespecadd(a: [*c]const struct_timespec, b: [*c]const struct_timespec, result: [*c]struct_timespec) void;
pub const struct_tm = extern struct {
    tm_sec: c_int align(2) = 0,
    tm_min: c_int align(2) = 0,
    tm_hour: c_int align(2) = 0,
    tm_mday: c_int align(2) = 0,
    tm_mon: c_int align(2) = 0,
    tm_year: c_int align(2) = 0,
    tm_wday: c_int align(2) = 0,
    tm_yday: c_int align(2) = 0,
    tm_isdst: c_int align(2) = 0,
    tm_gmtoff: c_long align(2) = 0,
    tm_zone: [*c]const u8 align(2) = null,
    pub const asctime = __root.asctime;
    pub const mktime = __root.mktime;
    pub const asctime_r = __root.asctime_r;
    pub const timegm = __root.timegm;
    pub const r = __root.asctime_r;
};
pub extern fn asctime(__timeptr: [*c]const struct_tm) [*c]u8;
pub extern fn ctime(__timer: [*c]const time_t) [*c]u8;
pub extern fn clock() clock_t;
pub extern fn difftime(__t1: time_t, __t0: time_t) f64;
pub extern fn gmtime(__timer: [*c]const time_t) [*c]struct_tm;
pub extern fn localtime(__timer: [*c]const time_t) [*c]struct_tm;
pub extern fn mktime(__timeptr: [*c]struct_tm) time_t;
pub extern fn strftime(__s: [*c]u8, __maxsiz: usize, __fmt: [*c]const u8, __tp: [*c]const struct_tm) usize;
pub extern fn time(__timer: [*c]time_t) time_t;
pub extern fn asctime_r(__timeptr: [*c]const struct_tm, __buff: [*c]u8) [*c]u8;
pub extern fn ctime_r(__timer: [*c]const time_t, __buff: [*c]u8) [*c]u8;
pub extern fn gmtime_r(__timer: [*c]const time_t, __tm: [*c]struct_tm) [*c]struct_tm;
pub extern fn localtime_r(__timer: [*c]const time_t, __tm: [*c]struct_tm) [*c]struct_tm;
pub extern fn tzset() void;
pub const tzname: [*c][*c]u8 = @extern([*c][*c]u8, .{
    .name = "tzname",
});
pub extern var daylight: c_int;
pub extern var timezone: c_long;
pub extern fn getdate(__string: [*c]const u8) [*c]struct_tm;
pub extern fn strptime(__buf: [*c]const u8, __format: [*c]const u8, __tm: [*c]struct_tm) [*c]u8;
pub extern fn timegm(__tp: [*c]struct_tm) time_t;
pub extern fn timespec_get(__ts: [*c]struct_timespec, __base: c_int) c_int;
pub const mode_t = _Uint32t;
pub const dev_t = _Uint32t;
pub const size32_t = _Size32t;
pub const size64_t = _Size64t;
pub const ssize32_t = _Ssize32t;
pub const ssize64_t = _Ssize64t;
pub const cid_t = c_uint;
pub const pid64_t = _Int64t;
pub const blkcnt_t = _Uint64t;
pub const blksize_t = _Uint32t;
pub const fsblkcnt_t = _Uint64t;
pub const fsfilcnt_t = _Uint64t;
pub const nlink_t = _Uint32t;
pub const off_t = _Offt;
pub const off64_t = _Off64t;
pub const ino_t = _Uint64t;
pub const ino64_t = _Uint64t;
pub const id_t = c_int;
pub const uid_t = c_int;
pub const gid_t = c_int;
pub const useconds_t = _Uint32t;
pub const suseconds_t = _Int32t;
pub const pthread_t = _Int32t;
const union_unnamed_11 = extern union {
    __count: c_uint align(2),
    __fd: c_int align(2),
    __clockid: c_int align(2),
};
pub const struct__sync = extern struct {
    __u: union_unnamed_11 align(2) = @import("std").mem.zeroes(union_unnamed_11),
    __owner: c_uint align(2) = 0,
    pub const pthread_barrier_destroy = __root.pthread_barrier_destroy;
    pub const pthread_barrier_init = __root.pthread_barrier_init;
    pub const pthread_barrier_wait = __root.pthread_barrier_wait;
    pub const pthread_spin_init = __root.pthread_spin_init;
    pub const pthread_spin_destroy = __root.pthread_spin_destroy;
    pub const pthread_spin_lock = __root.pthread_spin_lock;
    pub const pthread_spin_trylock = __root.pthread_spin_trylock;
    pub const pthread_spin_unlock = __root.pthread_spin_unlock;
    pub const SyncMutexLock_r = __root.SyncMutexLock_r;
    pub const SyncMutexUnlock_r = __root.SyncMutexUnlock_r;
    pub const destroy = __root.pthread_barrier_destroy;
    pub const init = __root.pthread_barrier_init;
    pub const wait = __root.pthread_barrier_wait;
    pub const lock = __root.pthread_spin_lock;
    pub const trylock = __root.pthread_spin_trylock;
    pub const unlock = __root.pthread_spin_unlock;
    pub const r = __root.SyncMutexLock_r;
};
pub const sync_t = struct__sync;
pub const struct__sync_attr = extern struct {
    __protocol: c_int align(2) = 0,
    __flags: c_int align(2) = 0,
    __prioceiling: c_int align(2) = 0,
    __clockid: c_int align(2) = 0,
    __count: c_int align(2) = 0,
    __reserved: [3]c_int align(2) = @import("std").mem.zeroes([3]c_int),
    pub const pthread_mutexattr_destroy = __root.pthread_mutexattr_destroy;
    pub const pthread_mutexattr_init = __root.pthread_mutexattr_init;
    pub const pthread_mutexattr_getpshared = __root.pthread_mutexattr_getpshared;
    pub const pthread_mutexattr_setpshared = __root.pthread_mutexattr_setpshared;
    pub const pthread_mutexattr_setwakeup_np = __root.pthread_mutexattr_setwakeup_np;
    pub const pthread_mutexattr_getwakeup_np = __root.pthread_mutexattr_getwakeup_np;
    pub const pthread_mutexattr_getprioceiling = __root.pthread_mutexattr_getprioceiling;
    pub const pthread_mutexattr_getprotocol = __root.pthread_mutexattr_getprotocol;
    pub const pthread_mutexattr_setprioceiling = __root.pthread_mutexattr_setprioceiling;
    pub const pthread_mutexattr_setprotocol = __root.pthread_mutexattr_setprotocol;
    pub const pthread_mutexattr_getrecursive = __root.pthread_mutexattr_getrecursive;
    pub const pthread_mutexattr_setrecursive = __root.pthread_mutexattr_setrecursive;
    pub const pthread_mutexattr_gettype = __root.pthread_mutexattr_gettype;
    pub const pthread_mutexattr_settype = __root.pthread_mutexattr_settype;
    pub const pthread_mutexattr_getrobust = __root.pthread_mutexattr_getrobust;
    pub const pthread_mutexattr_setrobust = __root.pthread_mutexattr_setrobust;
    pub const pthread_condattr_destroy = __root.pthread_condattr_destroy;
    pub const pthread_condattr_init = __root.pthread_condattr_init;
    pub const pthread_condattr_getpshared = __root.pthread_condattr_getpshared;
    pub const pthread_condattr_setpshared = __root.pthread_condattr_setpshared;
    pub const pthread_condattr_getclock = __root.pthread_condattr_getclock;
    pub const pthread_condattr_setclock = __root.pthread_condattr_setclock;
    pub const pthread_barrierattr_init = __root.pthread_barrierattr_init;
    pub const pthread_barrierattr_destroy = __root.pthread_barrierattr_destroy;
    pub const pthread_barrierattr_getpshared = __root.pthread_barrierattr_getpshared;
    pub const pthread_barrierattr_setpshared = __root.pthread_barrierattr_setpshared;
    pub const pthread_rwlockattr_init = __root.pthread_rwlockattr_init;
    pub const pthread_rwlockattr_destroy = __root.pthread_rwlockattr_destroy;
    pub const pthread_rwlockattr_getpshared = __root.pthread_rwlockattr_getpshared;
    pub const pthread_rwlockattr_setpshared = __root.pthread_rwlockattr_setpshared;
    pub const pthread_rwlockattr_getclock = __root.pthread_rwlockattr_getclock;
    pub const pthread_rwlockattr_setclock = __root.pthread_rwlockattr_setclock;
    pub const destroy = __root.pthread_mutexattr_destroy;
    pub const init = __root.pthread_mutexattr_init;
    pub const getpshared = __root.pthread_mutexattr_getpshared;
    pub const setpshared = __root.pthread_mutexattr_setpshared;
    pub const np = __root.pthread_mutexattr_setwakeup_np;
    pub const getprioceiling = __root.pthread_mutexattr_getprioceiling;
    pub const getprotocol = __root.pthread_mutexattr_getprotocol;
    pub const setprioceiling = __root.pthread_mutexattr_setprioceiling;
    pub const setprotocol = __root.pthread_mutexattr_setprotocol;
    pub const getrecursive = __root.pthread_mutexattr_getrecursive;
    pub const setrecursive = __root.pthread_mutexattr_setrecursive;
    pub const gettype = __root.pthread_mutexattr_gettype;
    pub const settype = __root.pthread_mutexattr_settype;
    pub const getrobust = __root.pthread_mutexattr_getrobust;
    pub const setrobust = __root.pthread_mutexattr_setrobust;
    pub const getclock = __root.pthread_condattr_getclock;
    pub const setclock = __root.pthread_condattr_setclock;
};
pub const sync_attr_t = struct__sync_attr;
pub const struct___timespec32 = extern struct {
    _tv_sec: _Time32t align(2) = 0,
    _tv_nsec: _Int32t align(2) = 0,
};
pub const struct___timespec64 = extern struct {
    _tv_sec: _Time64t align(2) = 0,
    _tv_nsec: _Int64t align(2) = 0,
};
const struct_unnamed_13 = extern struct {
    __ss_low_priority: c_int align(2) = 0,
    __ss_max_repl: c_int align(2) = 0,
    __ss_repl_period: struct___timespec32 = @import("std").mem.zeroes(struct___timespec32),
    __ss_init_budget: struct___timespec32 = @import("std").mem.zeroes(struct___timespec32),
};
const union_unnamed_12 = extern union {
    __reserved: [8]c_int align(2),
    __ss: struct_unnamed_13 align(2),
};
pub const struct___sched_param32 = extern struct {
    __sched_priority: c_int align(2) = 0,
    __sched_curpriority: c_int align(2) = 0,
    __ss_un: union_unnamed_12 = @import("std").mem.zeroes(union_unnamed_12),
};
const struct_unnamed_15 = extern struct {
    __ss_low_priority: c_int align(2) = 0,
    __ss_max_repl: c_int align(2) = 0,
    __ss_repl_period: struct___timespec64 = @import("std").mem.zeroes(struct___timespec64),
    __ss_init_budget: struct___timespec64 = @import("std").mem.zeroes(struct___timespec64),
};
const union_unnamed_14 = extern union {
    __reserved: [8]c_int align(2),
    __ss: struct_unnamed_15 align(2),
};
pub const struct___sched_param64 = extern struct {
    __sched_priority: c_int align(2) = 0,
    __sched_curpriority: c_int align(2) = 0,
    __ss_un: union_unnamed_14 = @import("std").mem.zeroes(union_unnamed_14),
};
pub const pthread_cond_t = struct__sync_cond;
pub const pthread_condattr_t = struct__sync_attr;
pub const pthread_key_t = c_int;
pub const pthread_mutex_t = struct__sync_mutex;
pub const pthread_mutexattr_t = struct__sync_attr;
pub const struct__pthread_once = extern struct {
    __once: c_int align(2) = 0,
    __mutex: struct__sync_mutex align(2) = @import("std").mem.zeroes(struct__sync_mutex),
    pub const pthread_once = __root.pthread_once;
    pub const __pthread_once = __root.__pthread_once;
    pub const once = __root.pthread_once;
};
pub const pthread_once_t = struct__pthread_once;
pub const pthread_rwlock_t = struct__sync_rwlock;
pub const pthread_rwlockattr_t = struct__sync_attr;
pub const key_t = _Uint32t;
pub const caddr_t = [*c]u8;
pub const paddr_t = _Paddrt;
pub const paddr32_t = _Paddr32t;
pub const paddr64_t = _Paddr64t;
pub const daddr_t = _Int32t;
pub const msg_t = _Uint16t;
const union_unnamed_16 = extern union {
    iov_base: ?*anyopaque align(2),
    iov_base_const: ?*const anyopaque align(2),
};
pub const struct_iovec = extern struct {
    unnamed_0: union_unnamed_16 align(2) = @import("std").mem.zeroes(union_unnamed_16),
    iov_len: _Sizet align(2) = 0,
};
pub const iov_t = struct_iovec;
pub const struct__clockadjust = extern struct {
    tick_count: _Uint32t align(2) = 0,
    tick_nsec_inc: _Int32t align(2) = 0,
};
pub const uchar_t = u8;
pub const ushort_t = c_ushort;
pub const uint_t = c_uint;
pub const ulong_t = c_ulong;
pub const u_char = u8;
pub const u_short = c_ushort;
pub const u_int = c_uint;
pub const u_long = c_ulong;
pub const fixpt_t = c_ulong;
pub const sel_t = c_ushort;
pub const ushort = c_ushort;
pub const uint = c_uint;
pub const ulong = c_ulong;
pub const struct__itimer = extern struct {
    nsec: _Uint64t align(2) = 0,
    interval_nsec: _Uint64t align(2) = 0,
};
pub const SCHED_QUERY_SCHED_EXT: c_int = 0;
pub const SCHED_PROCESSOR_ONLINE: c_int = 4;
pub const SCHED_PROCESSOR_OFFLINE: c_int = 5;
pub const SCHED_PROCESSORS_STATUS: c_int = 6;
const enum_unnamed_17 = c_uint;
pub const struct__sched_processors_status = extern struct {
    num_processors: _Uint32t align(2) = 0,
    num_processors_online: _Uint32t align(2) = 0,
    processors_online: [1]_Uint64t align(2) = @import("std").mem.zeroes([1]_Uint64t),
};
pub const struct_sched_query = extern struct {
    extsched: _Uint32t align(2) = 0,
    reserved: _Uint32t align(2) = 0,
};
pub const struct_sched_config = extern struct {
    low_latency_priority: _Int32t align(2) = 0,
    migrate_priority: _Int32t align(2) = 0,
    reserved: [5]_Uint64t align(2) = @import("std").mem.zeroes([5]_Uint64t),
};
const struct_unnamed_19 = extern struct {
    __ss_low_priority: c_int align(2) = 0,
    __ss_max_repl: c_int align(2) = 0,
    __ss_repl_period: struct_timespec = @import("std").mem.zeroes(struct_timespec),
    __ss_init_budget: struct_timespec = @import("std").mem.zeroes(struct_timespec),
};
const union_unnamed_18 = extern union {
    __reserved: [8]c_int align(2),
    __ss: struct_unnamed_19 align(2),
};
pub const struct_sched_param = extern struct {
    sched_priority: c_int align(2) = 0,
    sched_curpriority: c_int align(2) = 0,
    __ss_un: union_unnamed_18 = @import("std").mem.zeroes(union_unnamed_18),
};
pub const sched_param_t = struct_sched_param;
pub extern fn sched_getparam(__pid: pid_t, __parms: [*c]struct_sched_param) c_int;
pub extern fn sched_getscheduler(__pid: pid_t) c_int;
pub extern fn sched_setparam(__pid: pid_t, __parms: [*c]const struct_sched_param) c_int;
pub extern fn sched_setscheduler(__pid: pid_t, __policy: c_int, __parms: [*c]const struct_sched_param) c_int;
pub extern fn sched_yield() c_int;
pub extern fn sched_rr_get_interval(__pid: pid_t, __t: [*c]struct_timespec) c_int;
pub extern fn sched_get_priority_min(__alg: c_int) c_int;
pub extern fn sched_get_priority_max(__alg: c_int) c_int;
pub extern fn sched_get_priority_adjust(__prio: c_int, __alg: c_int, __adjust: c_int) c_int;
const struct_unnamed_23 = extern struct {
    __uid: uid_t align(2) = 0,
    __value: union_sigval = @import("std").mem.zeroes(union_sigval),
};
const struct_unnamed_24 = extern struct {
    __utime: clock_t align(2) = 0,
    __status: c_int align(2) = 0,
    __stime: clock_t align(2) = 0,
};
const union_unnamed_22 = extern union {
    __kill: struct_unnamed_23,
    __chld: struct_unnamed_24,
};
const struct_unnamed_21 = extern struct {
    __pid: pid_t align(2) = 0,
    __pdata: union_unnamed_22 = @import("std").mem.zeroes(union_unnamed_22),
};
const struct_unnamed_25 = extern struct {
    __fltno: c_int align(2) = 0,
    __fltip: ?*anyopaque align(2) = null,
    __addr: ?*anyopaque align(2) = null,
};
const union_unnamed_20 = extern union {
    __pad: [7]c_int align(2),
    __proc: struct_unnamed_21 align(2),
    __fault: struct_unnamed_25 align(2),
};
pub const struct__siginfo = extern struct {
    si_signo: c_int align(2) = 0,
    si_code: c_int align(2) = 0,
    si_errno: c_int align(2) = 0,
    __data: union_unnamed_20 = @import("std").mem.zeroes(union_unnamed_20),
};
pub const __sa_action_func_t = fn (c_int, [*c]struct__siginfo, ?*anyopaque) callconv(.c) void;
pub const siginfo_t = struct__siginfo;
pub const struct__thread_local_storage = extern struct {
    __stacksize: _Sizet align(2) = 0,
    __arg: ?*anyopaque align(2) = null,
    __errptr: [*c]c_int align(2) = null,
    __errval: c_int align(2) = 0,
    __flags: c_uint align(2) = 0,
    __pid: c_int align(2) = 0,
    __tid: c_int align(2) = 0,
    __owner: c_uint align(2) = 0,
    __stackaddr: ?*anyopaque align(2) = null,
    __guardsize: c_uint align(2) = 0,
    __numkeys: c_uint align(2) = 0,
    __keydata: [*c]?*anyopaque align(2) = null,
    __cleanup: ?*anyopaque align(2) = null,
    __pt_tsd: ?*anyopaque align(2) = null,
    __ldd_data: ?*anyopaque align(2) = null,
    __sigaction: ?*const __sa_action_func_t align(2) = null,
    __proc_thread_chid: c_int align(2) = 0,
    __reserved: c_int align(2) = 0,
    __cxa_atexit_data: ?*anyopaque align(2) = null,
};
pub extern fn __tls() [*c]struct__thread_local_storage;
pub const __getgot_func_t = fn (__pltaddr: ?*anyopaque) callconv(.c) ?*anyopaque;
pub const __threadwatch_func_t = fn (__tid: c_int) callconv(.c) void;
pub const struct__process_local_storage = extern struct {
    _getgot: ?*const __getgot_func_t align(2) = null,
    __spare: ?*anyopaque align(2) = null,
    __dll_list: ?*anyopaque align(2) = null,
    __entryfunc: ?*const __entryfunc_t align(2) = null,
    __def_thr_stacksize: _Sizet align(2) = 0,
    __reserved: [4]?*anyopaque align(2) = @import("std").mem.zeroes([4]?*anyopaque),
    __threadwatch: ?*const __threadwatch_func_t align(2) = null,
};
pub extern fn pthread_attr_destroy(__attr: [*c]pthread_attr_t) c_int;
pub extern fn pthread_attr_getdetachstate(__attr: [*c]const pthread_attr_t, __detachstate: [*c]c_int) c_int;
pub extern fn pthread_attr_getstack(__attr: [*c]const pthread_attr_t, __stackaddr: [*c]?*anyopaque, __stacksize: [*c]usize) c_int;
pub extern fn pthread_attr_getstackaddr(__addr: [*c]const pthread_attr_t, __stackaddr: [*c]?*anyopaque) c_int;
pub extern fn pthread_attr_getstacksize(__attr: [*c]const pthread_attr_t, __stacksize: [*c]usize) c_int;
pub extern fn pthread_attr_getpersistentstate_np(__attr: [*c]const pthread_attr_t, __persistent: [*c]c_int) c_int;
pub extern fn pthread_attr_getsuspendstate_np(__attr: [*c]const pthread_attr_t, __suspend: [*c]c_int) c_int;
pub extern fn pthread_attr_init(__attr: [*c]pthread_attr_t) c_int;
pub extern fn pthread_attr_setdetachstate(__attr: [*c]pthread_attr_t, __detachstate: c_int) c_int;
pub extern fn pthread_attr_setstack(__attr: [*c]pthread_attr_t, __stackaddr: ?*anyopaque, __stacksize: usize) c_int;
pub extern fn pthread_attr_setstackaddr(__attr: [*c]pthread_attr_t, __stackaddr: ?*anyopaque) c_int;
pub extern fn pthread_attr_setstacksize(__attr: [*c]pthread_attr_t, __stacksize: usize) c_int;
pub extern fn pthread_attr_setpersistentstate_np(__attr: [*c]pthread_attr_t, __persistent: c_int) c_int;
pub extern fn pthread_attr_setsuspendstate_np(__attr: [*c]pthread_attr_t, __suspend: c_int) c_int;
pub extern fn pthread_attr_getguardsize(__attr: [*c]const pthread_attr_t, __guardsize: [*c]usize) c_int;
pub extern fn pthread_attr_setguardsize(__attr: [*c]pthread_attr_t, __guardsize: usize) c_int;
pub extern fn pthread_getconcurrency() c_int;
pub extern fn pthread_setconcurrency(__new_level: c_int) c_int;
pub extern fn pthread_attr_getstacklazy(__attr: [*c]const pthread_attr_t, __lazystack: [*c]c_int) c_int;
pub extern fn pthread_attr_setstacklazy(__attr: [*c]pthread_attr_t, __lazystack: c_int) c_int;
pub extern fn pthread_attr_getstackprealloc(__attr: [*c]const pthread_attr_t, __prealloc: [*c]usize) c_int;
pub extern fn pthread_attr_setstackprealloc(__attr: [*c]pthread_attr_t, __prealloc: usize) c_int;
pub extern fn pthread_attr_getdefaultstacksize() usize;
pub extern fn pthread_attr_setdefaultstacksize(__stacksize: usize) c_int;
pub extern fn pthread_attr_getdefaultguardsize() usize;
pub extern fn pthread_attr_setdefaultguardsize(__guardsize: usize) c_int;
pub extern var pthread_attr_default: pthread_attr_t;
pub extern fn pthread_attr_getinheritsched(__attr: [*c]const pthread_attr_t, __inheritsched: [*c]c_int) c_int;
pub extern fn pthread_attr_getschedparam(__attr: [*c]const pthread_attr_t, __param: [*c]struct_sched_param) c_int;
pub extern fn pthread_attr_getschedpolicy(__attr: [*c]const pthread_attr_t, __policy: [*c]c_int) c_int;
pub extern fn pthread_attr_getscope(__attr: [*c]const pthread_attr_t, __contentionscope: [*c]c_int) c_int;
pub extern fn pthread_attr_setinheritsched(__attr: [*c]pthread_attr_t, __inheritsched: c_int) c_int;
pub extern fn pthread_attr_setschedparam(__attr: [*c]pthread_attr_t, __param: [*c]const struct_sched_param) c_int;
pub extern fn pthread_attr_setschedpolicy(__attr: [*c]pthread_attr_t, __policy: c_int) c_int;
pub extern fn pthread_attr_setscope(__attr: [*c]pthread_attr_t, __contentionscope: c_int) c_int;
pub extern fn pthread_cancel(__thr: pthread_t) c_int;
pub extern fn pthread_create(__thr: [*c]pthread_t, __attr: [*c]const pthread_attr_t, __start_routine: ?*const fn (?*anyopaque) callconv(.c) ?*anyopaque, __arg: ?*anyopaque) c_int;
pub extern fn pthread_detach(__thr: pthread_t) c_int;
pub extern fn pthread_equal(__t1: pthread_t, __t2: pthread_t) c_int;
pub extern fn pthread_exit(__value_ptr: ?*anyopaque) noreturn;
pub extern fn pthread_join(__thr: pthread_t, __value_ptr: [*c]?*anyopaque) c_int;
pub extern fn pthread_self() pthread_t;
pub extern fn pthread_setcancelstate(__state: c_int, __oldstate: [*c]c_int) c_int;
pub extern fn pthread_setcanceltype(__type: c_int, __oldtype: [*c]c_int) c_int;
pub extern fn pthread_getschedparam(__thr: pthread_t, __policy: [*c]c_int, __param: [*c]struct_sched_param) c_int;
pub extern fn pthread_setschedparam(__thr: pthread_t, __policy: c_int, __param: [*c]const struct_sched_param) c_int;
pub extern fn pthread_setschedprio(__thr: pthread_t, __prio: c_int) c_int;
pub extern fn pthread_atfork(__prepare: ?*const fn () callconv(.c) void, __parent: ?*const fn () callconv(.c) void, __child: ?*const fn () callconv(.c) void) c_int;
pub extern fn pthread_testcancel() void;
pub extern fn pthread_getname_np(__thr: pthread_t, __buff: [*c]u8, __buff_size: c_int) c_int;
pub extern fn pthread_setname_np(__thr: pthread_t, __name: [*c]const u8) c_int;
pub extern fn __getset_thread_name(__pid: pid_t, __thr: pthread_t, __newname: [*c]const u8, __newname_len: c_int, __prevname: [*c]u8, __prevname_len: c_int) c_int;
pub extern fn pthread_cluster_get_runmask(__name: [*c]const u8, __runmask: [*c]_Uint64t) c_int;
pub extern fn pthread_cluster_set(__thr: pthread_t, __name: [*c]const u8) c_int;
pub extern fn pthread_cluster_set_and_inherit(__thr: pthread_t, __name: [*c]const u8, __inherit_name: [*c]const u8) c_int;
pub const struct___cleanup_handler = extern struct {
    __next: [*c]struct___cleanup_handler align(2) = null,
    __routine: ?*const fn (__arg: ?*anyopaque) callconv(.c) void align(2) = null,
    __save: ?*anyopaque align(2) = null,
    pub const __cleanup_push = __root.__cleanup_push;
    pub const push = __root.__cleanup_push;
};
pub extern fn __cleanup_push(__cleanup: [*c]struct___cleanup_handler, __func: ?*const fn (__arg: ?*anyopaque) callconv(.c) void, __arg: ?*anyopaque) void;
pub extern fn __cleanup_pop(__ex: c_int) [*c]struct___cleanup_handler;
pub extern fn pthread_getspecific(__key: pthread_key_t) ?*anyopaque;
pub extern fn pthread_key_create(__key: [*c]pthread_key_t, __destructor: ?*const fn (?*anyopaque) callconv(.c) void) c_int;
pub extern fn pthread_key_delete(__key: pthread_key_t) c_int;
pub extern fn pthread_setspecific(__key: pthread_key_t, __value: ?*const anyopaque) c_int;
pub extern fn pthread_mutexattr_destroy(__attr: [*c]pthread_mutexattr_t) c_int;
pub extern fn pthread_mutexattr_init(__attr: [*c]pthread_mutexattr_t) c_int;
pub extern fn pthread_mutexattr_getpshared(__attr: [*c]const pthread_mutexattr_t, __pshared: [*c]c_int) c_int;
pub extern fn pthread_mutexattr_setpshared(__attr: [*c]pthread_mutexattr_t, __pshared: c_int) c_int;
pub extern fn pthread_mutexattr_setwakeup_np(__attr: [*c]pthread_mutexattr_t, __wakeup: c_int) c_int;
pub extern fn pthread_mutexattr_getwakeup_np(__attr: [*c]const pthread_mutexattr_t, __wakeup: [*c]c_int) c_int;
pub extern fn pthread_mutex_wakeup_np(__mutex: [*c]pthread_mutex_t, __pid: pid_t, __tid: pthread_t) c_int;
pub extern fn pthread_mutexattr_getprioceiling(__attr: [*c]const pthread_mutexattr_t, __prioceiling: [*c]c_int) c_int;
pub extern fn pthread_mutexattr_getprotocol(__attr: [*c]const pthread_mutexattr_t, __protocol: [*c]c_int) c_int;
pub extern fn pthread_mutexattr_setprioceiling(__attr: [*c]pthread_mutexattr_t, __prioceiling: c_int) c_int;
pub extern fn pthread_mutexattr_setprotocol(__attr: [*c]pthread_mutexattr_t, __protocol: c_int) c_int;
pub extern fn pthread_mutex_destroy(__mutex: [*c]pthread_mutex_t) c_int;
pub extern fn pthread_mutex_init(__mutex: [*c]pthread_mutex_t, __attr: [*c]const pthread_mutexattr_t) c_int;
pub extern fn pthread_mutex_lock(__mutex: [*c]pthread_mutex_t) c_int;
pub extern fn pthread_mutex_timedlock(__mutex: [*c]pthread_mutex_t, __abs_timeout: [*c]const struct_timespec) c_int;
pub extern fn pthread_mutex_timedlock_monotonic(__mutex: [*c]pthread_mutex_t, __abs_timeout: [*c]const struct_timespec) c_int;
pub extern fn pthread_mutex_timedlock_np(__mutex: [*c]pthread_mutex_t, __abs_timeout: [*c]const struct_timespec, __clk: clockid_t) c_int;
pub extern fn pthread_mutex_clocklock(__mutex: [*c]pthread_mutex_t, __clk: clockid_t, __abstime: [*c]const struct_timespec) c_int;
pub extern fn pthread_mutex_trylock(__mutex: [*c]pthread_mutex_t) c_int;
pub extern fn pthread_mutex_unlock(__mutex: [*c]pthread_mutex_t) c_int;
pub extern fn pthread_mutex_consistent(__mutex: [*c]pthread_mutex_t) c_int;
pub extern fn pthread_mutexattr_getrecursive(__attr: [*c]const pthread_mutexattr_t, __recursive: [*c]c_int) c_int;
pub extern fn pthread_mutexattr_setrecursive(__attr: [*c]pthread_mutexattr_t, __recursive: c_int) c_int;
pub extern fn pthread_mutexattr_gettype(__attr: [*c]const pthread_mutexattr_t, __type: [*c]c_int) c_int;
pub extern fn pthread_mutexattr_settype(__attr: [*c]pthread_mutexattr_t, __type: c_int) c_int;
pub extern fn pthread_mutexattr_getrobust(__attr: [*c]const pthread_mutexattr_t, __robust: [*c]c_int) c_int;
pub extern fn pthread_mutexattr_setrobust(__attr: [*c]pthread_mutexattr_t, __robust: c_int) c_int;
pub extern fn pthread_condattr_destroy(__attr: [*c]pthread_condattr_t) c_int;
pub extern fn pthread_condattr_init(__attr: [*c]pthread_condattr_t) c_int;
pub extern fn pthread_mutex_getprioceiling(__mutex: [*c]const pthread_mutex_t, __prioceiling: [*c]c_int) c_int;
pub extern fn pthread_mutex_setprioceiling(__mutex: [*c]pthread_mutex_t, __prioceiling: c_int, __old_ceiling: [*c]c_int) c_int;
pub extern fn pthread_cond_broadcast(__cond: [*c]pthread_cond_t) c_int;
pub extern fn pthread_cond_destroy(__cond: [*c]pthread_cond_t) c_int;
pub extern fn pthread_cond_init(__cond: [*c]pthread_cond_t, __attr: [*c]const pthread_condattr_t) c_int;
pub extern fn pthread_cond_signal(__cond: [*c]pthread_cond_t) c_int;
pub extern fn pthread_cond_wait(__cond: [*c]pthread_cond_t, __mutex: [*c]pthread_mutex_t) c_int;
pub extern fn pthread_condattr_getpshared(__attr: [*c]const pthread_condattr_t, __pshared: [*c]c_int) c_int;
pub extern fn pthread_condattr_setpshared(__attr: [*c]pthread_condattr_t, __pshared: c_int) c_int;
pub extern fn pthread_cond_timedwait(__cond: [*c]pthread_cond_t, __mutex: [*c]pthread_mutex_t, __abstime: [*c]const struct_timespec) c_int;
pub extern fn __pthread_cond_timedwait(cond: [*c]pthread_cond_t, mutex: [*c]pthread_mutex_t, abstime: [*c]const struct_timespec) c_int;
pub extern fn pthread_cond_clockwait(__cond: [*c]pthread_cond_t, __mutex: [*c]pthread_mutex_t, __clk: clockid_t, __abstime: [*c]const struct_timespec) c_int;
pub extern fn pthread_once(__once_control: [*c]pthread_once_t, __init_routine: ?*const fn () callconv(.c) void) c_int;
pub extern fn __pthread_once(__once_control: [*c]pthread_once_t, __init_routine: ?*const fn () callconv(.c) void) c_int;
pub extern fn pthread_getcpuclockid(__id: pthread_t, __clock_id: [*c]clockid_t) c_int;
pub extern fn pthread_condattr_getclock(__attr: [*c]const pthread_condattr_t, __id: [*c]clockid_t) c_int;
pub extern fn pthread_condattr_setclock(__attr: [*c]pthread_condattr_t, __id: c_int) c_int;
pub const pthread_barrierattr_t = struct__sync_attr;
pub const pthread_barrier_t = sync_t;
pub extern fn pthread_barrierattr_init(__attr: [*c]pthread_barrierattr_t) c_int;
pub extern fn pthread_barrierattr_destroy(__attr: [*c]pthread_barrierattr_t) c_int;
pub extern fn pthread_barrierattr_getpshared(__attr: [*c]const pthread_barrierattr_t, __pshared: [*c]c_int) c_int;
pub extern fn pthread_barrierattr_setpshared(__attr: [*c]pthread_barrierattr_t, __pshared: c_int) c_int;
pub extern fn pthread_barrier_destroy(__barrier: [*c]pthread_barrier_t) c_int;
pub extern fn pthread_barrier_init(__barrier: [*c]pthread_barrier_t, __attr: [*c]const pthread_barrierattr_t, __count: c_uint) c_int;
pub extern fn pthread_barrier_wait(__barrier: [*c]pthread_barrier_t) c_int;
pub extern fn pthread_rwlockattr_init(__attr: [*c]pthread_rwlockattr_t) c_int;
pub extern fn pthread_rwlockattr_destroy(__attr: [*c]pthread_rwlockattr_t) c_int;
pub extern fn pthread_rwlockattr_getpshared(__attr: [*c]const pthread_rwlockattr_t, __pshared: [*c]c_int) c_int;
pub extern fn pthread_rwlockattr_setpshared(__attr: [*c]pthread_rwlockattr_t, __pshared: c_int) c_int;
pub extern fn pthread_rwlockattr_getclock(__attr: [*c]const pthread_rwlockattr_t, __id: [*c]clockid_t) c_int;
pub extern fn pthread_rwlockattr_setclock(__attr: [*c]pthread_rwlockattr_t, __id: clockid_t) c_int;
pub extern fn pthread_rwlock_destroy([*c]pthread_rwlock_t) c_int;
pub extern fn pthread_rwlock_init([*c]pthread_rwlock_t, [*c]const pthread_rwlockattr_t) c_int;
pub extern fn pthread_rwlock_rdlock([*c]pthread_rwlock_t) c_int;
pub extern fn pthread_rwlock_tryrdlock([*c]pthread_rwlock_t) c_int;
pub extern fn pthread_rwlock_timedrdlock([*c]pthread_rwlock_t, __abs_timeout: [*c]const struct_timespec) c_int;
pub extern fn pthread_rwlock_clockrdlock(__lock: [*c]pthread_rwlock_t, __clk: clockid_t, __abs_timeout: [*c]const struct_timespec) c_int;
pub extern fn pthread_rwlock_wrlock([*c]pthread_rwlock_t) c_int;
pub extern fn pthread_rwlock_trywrlock([*c]pthread_rwlock_t) c_int;
pub extern fn pthread_rwlock_timedwrlock([*c]pthread_rwlock_t, __abs_timeout: [*c]const struct_timespec) c_int;
pub extern fn pthread_rwlock_clockwrlock(__lock: [*c]pthread_rwlock_t, __clk: clockid_t, __abs_timeout: [*c]const struct_timespec) c_int;
pub extern fn pthread_rwlock_unlock([*c]pthread_rwlock_t) c_int;
pub const pthread_spinlock_t = struct__sync;
pub extern var _spin_lock_v: ?*const fn (__sync: [*c]struct__sync) callconv(.c) c_int;
pub extern var _spin_trylock_v: ?*const fn (__sync: [*c]struct__sync) callconv(.c) c_int;
pub extern var _spin_unlock_v: ?*const fn (__sync: [*c]struct__sync) callconv(.c) c_int;
pub extern fn pthread_spin_init(__lock: [*c]pthread_spinlock_t, __pshared: c_int) c_int;
pub extern fn pthread_spin_destroy(__lock: [*c]pthread_spinlock_t) c_int;
pub extern fn pthread_spin_lock(__lock: [*c]pthread_spinlock_t) c_int;
pub extern fn pthread_spin_trylock(__lock: [*c]pthread_spinlock_t) c_int;
pub extern fn pthread_spin_unlock(__lock: [*c]pthread_spinlock_t) c_int;
pub extern fn pthread_timedjoin(__thr: pthread_t, __value_ptr: [*c]?*anyopaque, __abstime: [*c]const struct_timespec) c_int;
pub extern fn pthread_timedjoin_monotonic(__thr: pthread_t, __value_ptr: [*c]?*anyopaque, __abstime: [*c]const struct_timespec) c_int;
pub extern fn pthread_abort(__thr: pthread_t) c_int;
pub const struct__sleepon_handle = opaque {
    pub const _sleepon_destroy = __root._sleepon_destroy;
    pub const _sleepon_lock = __root._sleepon_lock;
    pub const _sleepon_unlock = __root._sleepon_unlock;
    pub const _sleepon_wait = __root._sleepon_wait;
    pub const _sleepon_signal = __root._sleepon_signal;
    pub const _sleepon_broadcast = __root._sleepon_broadcast;
    pub const destroy = __root._sleepon_destroy;
    pub const lock = __root._sleepon_lock;
    pub const unlock = __root._sleepon_unlock;
    pub const wait = __root._sleepon_wait;
    pub const signal = __root._sleepon_signal;
    pub const broadcast = __root._sleepon_broadcast;
};
pub const sleepon_t = struct__sleepon_handle;
pub extern var _sleepon_default: sleepon_t;
pub extern fn _sleepon_init(__list: [*c]?*sleepon_t, __flags: c_uint) c_int;
pub extern fn _sleepon_destroy(__handle: ?*sleepon_t) c_int;
pub extern fn _sleepon_lock(__handle: ?*sleepon_t) c_int;
pub extern fn _sleepon_unlock(__handle: ?*sleepon_t) c_int;
pub extern fn _sleepon_wait(__handle: ?*sleepon_t, __addr: ?*const volatile anyopaque, __nsec: _Uint64t) c_int;
pub extern fn _sleepon_signal(__handle: ?*sleepon_t, __addr: ?*const volatile anyopaque) c_int;
pub extern fn _sleepon_broadcast(__handle: ?*sleepon_t, __addr: ?*const volatile anyopaque) c_int;
pub extern fn pthread_sleepon_lock() c_int;
pub extern fn pthread_sleepon_unlock() c_int;
pub extern fn pthread_sleepon_wait(__addr: ?*const volatile anyopaque) c_int;
pub extern fn pthread_sleepon_timedwait(__addr: ?*const volatile anyopaque, __nsec: _Uint64t) c_int;
pub extern fn pthread_sleepon_signal(__addr: ?*const volatile anyopaque) c_int;
pub extern fn pthread_sleepon_broadcast(__addr: ?*const volatile anyopaque) c_int;
pub const sys_errlist: [*c]const [*c]const u8 = @extern([*c]const [*c]const u8, .{
    .name = "sys_errlist",
});
pub extern const sys_nerr: c_int;
pub extern var errno: c_int;
pub extern fn __get_errno_ptr() [*c]c_int;
pub const errno_t = c_int;
pub extern fn _smp_cmpxchg(__dst: [*c]volatile c_uint, __cmp: c_uint, __src: c_uint) c_uint;
pub extern fn _smp_xchg(__dst: [*c]volatile c_uint, __new: c_uint) c_uint;
pub extern fn _smp_cmpxchg_ul(__dst: [*c]volatile c_ulong, __cmp: c_ulong, __src: c_ulong) c_ulong;
pub extern fn _smp_xchg_ul(__dst: [*c]volatile c_ulong, __new: c_ulong) c_ulong;
// /Users/bitan/.qnx800/target/qnx/usr/include/aarch64/smpxchg.h:56:2: warning: TODO asm stmt

// /Users/bitan/.qnx800/target/qnx/usr/include/aarch64/smpxchg.h:51:1: warning: unable to translate function, demoted to extern
pub extern fn _llsc_smp_cmpxchg(__dst: [*c]volatile c_uint, __cmp: c_uint, __src: c_uint) callconv(.c) c_uint;
// /Users/bitan/.qnx800/target/qnx/usr/include/aarch64/smpxchg.h:75:2: warning: TODO asm stmt

// /Users/bitan/.qnx800/target/qnx/usr/include/aarch64/smpxchg.h:71:1: warning: unable to translate function, demoted to extern
pub extern fn _llsc_smp_xchg(__dst: [*c]volatile c_uint, __new: c_uint) callconv(.c) c_uint;
// /Users/bitan/.qnx800/target/qnx/usr/include/aarch64/smpxchg.h:92:2: warning: TODO asm stmt

// /Users/bitan/.qnx800/target/qnx/usr/include/aarch64/smpxchg.h:87:1: warning: unable to translate function, demoted to extern
pub extern fn _llsc_smp_cmpxchg_ul(__dst: [*c]volatile c_ulong, __cmp: c_ulong, __src: c_ulong) callconv(.c) c_ulong;
// /Users/bitan/.qnx800/target/qnx/usr/include/aarch64/smpxchg.h:111:2: warning: TODO asm stmt

// /Users/bitan/.qnx800/target/qnx/usr/include/aarch64/smpxchg.h:107:1: warning: unable to translate function, demoted to extern
pub extern fn _llsc_smp_xchg_ul(__dst: [*c]volatile c_ulong, __new: c_ulong) callconv(.c) c_ulong;
// /Users/bitan/.qnx800/target/qnx/usr/include/aarch64/smpxchg.h:131:2: warning: TODO asm stmt

// /Users/bitan/.qnx800/target/qnx/usr/include/aarch64/smpxchg.h:127:1: warning: unable to translate function, demoted to extern
pub extern fn _lse_smp_cmpxchg(__dst: [*c]volatile c_uint, __cmp: c_uint, __src: c_uint) callconv(.c) c_uint;
// /Users/bitan/.qnx800/target/qnx/usr/include/aarch64/smpxchg.h:146:2: warning: TODO asm stmt

// /Users/bitan/.qnx800/target/qnx/usr/include/aarch64/smpxchg.h:143:1: warning: unable to translate function, demoted to extern
pub extern fn _lse_smp_xchg(__dst: [*c]volatile c_uint, __new: c_uint) callconv(.c) c_uint;
// /Users/bitan/.qnx800/target/qnx/usr/include/aarch64/smpxchg.h:162:2: warning: TODO asm stmt

// /Users/bitan/.qnx800/target/qnx/usr/include/aarch64/smpxchg.h:158:1: warning: unable to translate function, demoted to extern
pub extern fn _lse_smp_cmpxchg_ul(__dst: [*c]volatile c_ulong, __cmp: c_ulong, __src: c_ulong) callconv(.c) c_ulong;
// /Users/bitan/.qnx800/target/qnx/usr/include/aarch64/smpxchg.h:177:2: warning: TODO asm stmt

// /Users/bitan/.qnx800/target/qnx/usr/include/aarch64/smpxchg.h:174:1: warning: unable to translate function, demoted to extern
pub extern fn _lse_smp_xchg_ul(__dst: [*c]volatile c_ulong, __new: c_ulong) callconv(.c) c_ulong;
pub extern fn SyncMutexLock_r(__mutex: [*c]sync_t) c_int;
pub extern fn SyncMutexUnlock_r(__mutex: [*c]sync_t) c_int;
pub fn _mutex_lock(mux: [*c]struct__sync_mutex) callconv(.c) c_int {
    _ = &mux;
    const owner: c_uint = __tls().*.__owner;
    _ = &owner;
    if (_smp_cmpxchg(&mux.*.__owner, @bitCast(@as(c_int, @as(c_int, 0))), owner) == @as(c_uint, 0)) {
        return EOK;
    }
    return SyncMutexLock_r(@ptrCast(@alignCast(mux)));
}
pub fn _mutex_trylock(mux: [*c]struct__sync_mutex) callconv(.c) c_int {
    _ = &mux;
    const owner: c_uint = __tls().*.__owner;
    _ = &owner;
    if (_smp_cmpxchg(&mux.*.__owner, @bitCast(@as(c_int, @as(c_int, 0))), owner) == @as(c_uint, 0)) {
        return EOK;
    }
    return EBUSY;
}
// /Users/bitan/.qnx800/target/qnx/usr/include/aarch64/cpuinline.h:32:21: warning: TODO asm stmt

// /Users/bitan/.qnx800/target/qnx/usr/include/sys/inline_mutex.h:87:1: warning: unable to translate function, demoted to extern
pub extern fn _mutex_unlock(mux: [*c]struct__sync_mutex) callconv(.c) c_int;
pub fn _mutex_haslock(mux: [*c]const struct__sync_mutex) callconv(.c) c_int {
    _ = &mux;
    return @intFromBool((mux.*.__owner & ~_NTO_SYNC_WAITING) == __tls().*.__owner);
}
pub fn _mutex_owner(mux: [*c]const struct__sync_mutex) callconv(.c) c_uint {
    _ = &mux;
    var owner: c_uint = undefined;
    _ = &owner;
    blk: {
        switch (mux.*.__owner) {
            _NTO_SYNC_INITIALIZER, _NTO_SYNC_DESTROYED, _NTO_SYNC_NAMED_SEM, _NTO_SYNC_SEM, _NTO_SYNC_COND, _NTO_SYNC_SPIN, _NTO_SYNC_JOB, _NTO_SYNC_OWNERDEAD => {
                owner = _NTO_SYNC_MUTEX_FREE;
                break :blk;
            },
            else => {
                owner = mux.*.__owner & ~_NTO_SYNC_WAITING;
                break :blk;
            },
        }
    }
    return owner;
}
pub fn _mutex_init(mux: [*c]struct__sync_mutex) callconv(.c) void {
    _ = &mux;
    const init_mux: struct__sync_mutex = struct__sync_mutex{
        .__u = union_unnamed_2{
            .__count = 0,
        },
        .__owner = _NTO_SYNC_MUTEX_FREE,
    };
    _ = &init_mux;
    mux.* = init_mux;
}
pub fn _mutex_isfree(mux: [*c]const struct__sync_mutex) callconv(.c) c_int {
    _ = &mux;
    {
        switch (mux.*.__owner) {
            _NTO_SYNC_MUTEX_FREE, _NTO_SYNC_INITIALIZER => {
                return 1;
            },
            else => {
                return 0;
            },
        }
    }
}
pub const ma_pthread_t = pthread_t;
pub const ma_pthread_mutex_t = pthread_mutex_t;
pub const ma_pthread_cond_t = pthread_cond_t;
pub const ma_wchar_win32 = ma_uint16;
pub const MA_LOG_LEVEL_DEBUG: c_int = 4;
pub const MA_LOG_LEVEL_INFO: c_int = 3;
pub const MA_LOG_LEVEL_WARNING: c_int = 2;
pub const MA_LOG_LEVEL_ERROR: c_int = 1;
pub const ma_log_level = c_uint;
pub const ma_context = struct_ma_context;
const struct_unnamed_26 = extern struct {
    hWnd: ma_handle align(2) = null,
};
const struct_unnamed_27 = extern struct {
    useVerboseDeviceEnumeration: ma_bool32 align(2) = 0,
};
const struct_unnamed_28 = extern struct {
    pApplicationName: [*c]const u8 align(2) = null,
    pServerName: [*c]const u8 align(2) = null,
    tryAutoSpawn: ma_bool32 align(2) = 0,
};
const struct_unnamed_29 = extern struct {
    sessionCategory: ma_ios_session_category align(2) = @import("std").mem.zeroes(ma_ios_session_category),
    sessionCategoryOptions: ma_uint32 align(2) = 0,
    noAudioSessionActivate: ma_bool32 align(2) = 0,
    noAudioSessionDeactivate: ma_bool32 align(2) = 0,
};
const struct_unnamed_30 = extern struct {
    pClientName: [*c]const u8 align(2) = null,
    tryStartServer: ma_bool32 align(2) = 0,
};
pub const struct_ma_context_config = extern struct {
    pLog: [*c]ma_log align(2) = null,
    threadPriority: ma_thread_priority align(2) = @import("std").mem.zeroes(ma_thread_priority),
    threadStackSize: usize align(2) = 0,
    pUserData: ?*anyopaque align(2) = null,
    allocationCallbacks: ma_allocation_callbacks = @import("std").mem.zeroes(ma_allocation_callbacks),
    dsound: struct_unnamed_26 = @import("std").mem.zeroes(struct_unnamed_26),
    alsa: struct_unnamed_27 = @import("std").mem.zeroes(struct_unnamed_27),
    pulse: struct_unnamed_28 = @import("std").mem.zeroes(struct_unnamed_28),
    coreaudio: struct_unnamed_29 = @import("std").mem.zeroes(struct_unnamed_29),
    jack: struct_unnamed_30 = @import("std").mem.zeroes(struct_unnamed_30),
    custom: ma_backend_callbacks = @import("std").mem.zeroes(ma_backend_callbacks),
};
pub const ma_context_config = struct_ma_context_config;
pub const ma_enum_devices_callback_proc = ?*const fn (pContext: [*c]ma_context, deviceType: ma_device_type, pInfo: [*c]const ma_device_info, pUserData: ?*anyopaque) callconv(.c) ma_bool32;
pub const ma_device_data_proc = ?*const fn (pDevice: [*c]ma_device, pOutput: ?*anyopaque, pInput: ?*const anyopaque, frameCount: ma_uint32) callconv(.c) void;
pub const ma_device_notification_proc = ?*const fn (pNotification: [*c]const ma_device_notification) callconv(.c) void;
pub const ma_stop_proc = ?*const fn (pDevice: [*c]ma_device) callconv(.c) void;
pub const ma_mutex = ma_pthread_mutex_t;
pub const ma_thread = ma_pthread_t;
const struct_unnamed_32 = extern struct {
    lpfOrder: ma_uint32 align(2) = 0,
};
const struct_unnamed_31 = extern struct {
    algorithm: ma_resample_algorithm align(2) = @import("std").mem.zeroes(ma_resample_algorithm),
    pBackendVTable: [*c]ma_resampling_backend_vtable align(2) = null,
    pBackendUserData: ?*anyopaque align(2) = null,
    linear: struct_unnamed_32 = @import("std").mem.zeroes(struct_unnamed_32),
};
pub const ma_channel = ma_uint8;
const struct_unnamed_33 = extern struct {
    pID: [*c]ma_device_id align(2) = null,
    id: ma_device_id = @import("std").mem.zeroes(ma_device_id),
    name: [256]u8 = @import("std").mem.zeroes([256]u8),
    shareMode: ma_share_mode align(2) = @import("std").mem.zeroes(ma_share_mode),
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    channelMap: [254]ma_channel = @import("std").mem.zeroes([254]ma_channel),
    internalFormat: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    internalChannels: ma_uint32 align(2) = 0,
    internalSampleRate: ma_uint32 align(2) = 0,
    internalChannelMap: [254]ma_channel = @import("std").mem.zeroes([254]ma_channel),
    internalPeriodSizeInFrames: ma_uint32 align(2) = 0,
    internalPeriods: ma_uint32 align(2) = 0,
    channelMixMode: ma_channel_mix_mode align(2) = @import("std").mem.zeroes(ma_channel_mix_mode),
    calculateLFEFromSpatialChannels: ma_bool32 align(2) = 0,
    converter: ma_data_converter = @import("std").mem.zeroes(ma_data_converter),
    pIntermediaryBuffer: ?*anyopaque align(1) = null,
    intermediaryBufferCap: ma_uint32 align(2) = 0,
    intermediaryBufferLen: ma_uint32 align(2) = 0,
    pInputCache: ?*anyopaque align(1) = null,
    inputCacheCap: ma_uint64 align(1) = 0,
    inputCacheConsumed: ma_uint64 align(1) = 0,
    inputCacheRemaining: ma_uint64 align(1) = 0,
};
const struct_unnamed_34 = extern struct {
    pID: [*c]ma_device_id align(2) = null,
    id: ma_device_id = @import("std").mem.zeroes(ma_device_id),
    name: [256]u8 = @import("std").mem.zeroes([256]u8),
    shareMode: ma_share_mode align(2) = @import("std").mem.zeroes(ma_share_mode),
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    channelMap: [254]ma_channel = @import("std").mem.zeroes([254]ma_channel),
    internalFormat: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    internalChannels: ma_uint32 align(2) = 0,
    internalSampleRate: ma_uint32 align(2) = 0,
    internalChannelMap: [254]ma_channel = @import("std").mem.zeroes([254]ma_channel),
    internalPeriodSizeInFrames: ma_uint32 align(2) = 0,
    internalPeriods: ma_uint32 align(2) = 0,
    channelMixMode: ma_channel_mix_mode align(2) = @import("std").mem.zeroes(ma_channel_mix_mode),
    calculateLFEFromSpatialChannels: ma_bool32 align(2) = 0,
    converter: ma_data_converter = @import("std").mem.zeroes(ma_data_converter),
    pIntermediaryBuffer: ?*anyopaque align(1) = null,
    intermediaryBufferCap: ma_uint32 align(2) = 0,
    intermediaryBufferLen: ma_uint32 align(2) = 0,
};
const struct_unnamed_36 = extern struct {
    pMainLoop: ma_ptr align(2) = null,
    pPulseContext: ma_ptr align(2) = null,
    pStreamPlayback: ma_ptr align(2) = null,
    pStreamCapture: ma_ptr align(2) = null,
};
const struct_unnamed_37 = extern struct {
    pClient: ma_ptr align(2) = null,
    ppPortsPlayback: [*c]ma_ptr align(2) = null,
    ppPortsCapture: [*c]ma_ptr align(2) = null,
    pIntermediaryBufferPlayback: [*c]f32 align(2) = null,
    pIntermediaryBufferCapture: [*c]f32 align(2) = null,
};
const struct_unnamed_38 = extern struct {
    deviceThread: ma_thread align(2) = 0,
    operationEvent: ma_event = @import("std").mem.zeroes(ma_event),
    operationCompletionEvent: ma_event = @import("std").mem.zeroes(ma_event),
    operationSemaphore: ma_semaphore = @import("std").mem.zeroes(ma_semaphore),
    operation: ma_uint32 align(2) = 0,
    operationResult: ma_result align(2) = @import("std").mem.zeroes(ma_result),
    timer: ma_timer = @import("std").mem.zeroes(ma_timer),
    priorRunTime: f64 align(2) = 0,
    currentPeriodFramesRemainingPlayback: ma_uint32 align(2) = 0,
    currentPeriodFramesRemainingCapture: ma_uint32 align(2) = 0,
    lastProcessedFramePlayback: ma_uint64 align(2) = 0,
    lastProcessedFrameCapture: ma_uint64 align(2) = 0,
    isStarted: ma_atomic_bool32 = @import("std").mem.zeroes(ma_atomic_bool32),
};
const union_unnamed_35 = extern union {
    pulse: struct_unnamed_36,
    jack: struct_unnamed_37,
    null_device: struct_unnamed_38,
};
pub const struct_ma_device = extern struct {
    pContext: [*c]ma_context align(2) = null,
    type: ma_device_type align(2) = @import("std").mem.zeroes(ma_device_type),
    sampleRate: ma_uint32 align(2) = 0,
    state: ma_atomic_device_state = @import("std").mem.zeroes(ma_atomic_device_state),
    onData: ma_device_data_proc align(2) = null,
    onNotification: ma_device_notification_proc align(2) = null,
    onStop: ma_stop_proc align(2) = null,
    pUserData: ?*anyopaque align(2) = null,
    startStopLock: ma_mutex align(2) = @import("std").mem.zeroes(ma_mutex),
    wakeupEvent: ma_event = @import("std").mem.zeroes(ma_event),
    startEvent: ma_event = @import("std").mem.zeroes(ma_event),
    stopEvent: ma_event = @import("std").mem.zeroes(ma_event),
    thread: ma_thread align(2) = 0,
    workResult: ma_result align(2) = @import("std").mem.zeroes(ma_result),
    isOwnerOfContext: ma_bool8 = 0,
    noPreSilencedOutputBuffer: ma_bool8 = 0,
    noClip: ma_bool8 = 0,
    noDisableDenormals: ma_bool8 = 0,
    noFixedSizedCallback: ma_bool8 = 0,
    masterVolumeFactor: ma_atomic_float = @import("std").mem.zeroes(ma_atomic_float),
    duplexRB: ma_duplex_rb = @import("std").mem.zeroes(ma_duplex_rb),
    resampling: struct_unnamed_31 = @import("std").mem.zeroes(struct_unnamed_31),
    playback: struct_unnamed_33 = @import("std").mem.zeroes(struct_unnamed_33),
    capture: struct_unnamed_34 = @import("std").mem.zeroes(struct_unnamed_34),
    unnamed_0: union_unnamed_35 = @import("std").mem.zeroes(union_unnamed_35),
    pub const ma_device_uninit = __root.ma_device_uninit;
    pub const ma_device_get_context = __root.ma_device_get_context;
    pub const ma_device_get_log = __root.ma_device_get_log;
    pub const ma_device_get_info = __root.ma_device_get_info;
    pub const ma_device_get_name = __root.ma_device_get_name;
    pub const ma_device_start = __root.ma_device_start;
    pub const ma_device_stop = __root.ma_device_stop;
    pub const ma_device_is_started = __root.ma_device_is_started;
    pub const ma_device_get_state = __root.ma_device_get_state;
    pub const ma_device_post_init = __root.ma_device_post_init;
    pub const ma_device_set_master_volume = __root.ma_device_set_master_volume;
    pub const ma_device_get_master_volume = __root.ma_device_get_master_volume;
    pub const ma_device_set_master_volume_db = __root.ma_device_set_master_volume_db;
    pub const ma_device_get_master_volume_db = __root.ma_device_get_master_volume_db;
    pub const ma_device_handle_backend_data_callback = __root.ma_device_handle_backend_data_callback;
    pub const uninit = __root.ma_device_uninit;
    pub const get_context = __root.ma_device_get_context;
    pub const get_log = __root.ma_device_get_log;
    pub const get_info = __root.ma_device_get_info;
    pub const get_name = __root.ma_device_get_name;
    pub const start = __root.ma_device_start;
    pub const stop = __root.ma_device_stop;
    pub const is_started = __root.ma_device_is_started;
    pub const get_state = __root.ma_device_get_state;
    pub const post_init = __root.ma_device_post_init;
    pub const set_master_volume = __root.ma_device_set_master_volume;
    pub const get_master_volume = __root.ma_device_get_master_volume;
    pub const set_master_volume_db = __root.ma_device_set_master_volume_db;
    pub const get_master_volume_db = __root.ma_device_get_master_volume_db;
    pub const handle_backend_data_callback = __root.ma_device_handle_backend_data_callback;
};
pub const ma_device = struct_ma_device;
const struct_unnamed_39 = extern struct {
    lpfOrder: ma_uint32 align(2) = 0,
};
pub const struct_ma_resampler_config = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRateIn: ma_uint32 align(2) = 0,
    sampleRateOut: ma_uint32 align(2) = 0,
    algorithm: ma_resample_algorithm align(2) = @import("std").mem.zeroes(ma_resample_algorithm),
    pBackendVTable: [*c]ma_resampling_backend_vtable align(2) = null,
    pBackendUserData: ?*anyopaque align(2) = null,
    linear: struct_unnamed_39 = @import("std").mem.zeroes(struct_unnamed_39),
    pub const ma_resampler_get_heap_size = __root.ma_resampler_get_heap_size;
    pub const ma_resampler_init_preallocated = __root.ma_resampler_init_preallocated;
    pub const ma_resampler_init = __root.ma_resampler_init;
    pub const size = __root.ma_resampler_get_heap_size;
    pub const preallocated = __root.ma_resampler_init_preallocated;
    pub const init = __root.ma_resampler_init;
};
pub const ma_resampler_config = struct_ma_resampler_config;
const struct_unnamed_40 = extern struct {
    pDeviceID: [*c]const ma_device_id align(2) = null,
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    pChannelMap: [*c]ma_channel align(2) = null,
    channelMixMode: ma_channel_mix_mode align(2) = @import("std").mem.zeroes(ma_channel_mix_mode),
    calculateLFEFromSpatialChannels: ma_bool32 align(2) = 0,
    shareMode: ma_share_mode align(2) = @import("std").mem.zeroes(ma_share_mode),
};
const struct_unnamed_41 = extern struct {
    pDeviceID: [*c]const ma_device_id align(2) = null,
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    pChannelMap: [*c]ma_channel align(2) = null,
    channelMixMode: ma_channel_mix_mode align(2) = @import("std").mem.zeroes(ma_channel_mix_mode),
    calculateLFEFromSpatialChannels: ma_bool32 align(2) = 0,
    shareMode: ma_share_mode align(2) = @import("std").mem.zeroes(ma_share_mode),
};
const struct_unnamed_42 = extern struct {
    usage: ma_wasapi_usage align(2) = @import("std").mem.zeroes(ma_wasapi_usage),
    noAutoConvertSRC: ma_bool8 = 0,
    noDefaultQualitySRC: ma_bool8 = 0,
    noAutoStreamRouting: ma_bool8 = 0,
    noHardwareOffloading: ma_bool8 = 0,
    loopbackProcessID: ma_uint32 align(2) = 0,
    loopbackProcessExclude: ma_bool8 = 0,
};
const struct_unnamed_43 = extern struct {
    noMMap: ma_bool32 align(2) = 0,
    noAutoFormat: ma_bool32 align(2) = 0,
    noAutoChannels: ma_bool32 align(2) = 0,
    noAutoResample: ma_bool32 align(2) = 0,
};
const struct_unnamed_44 = extern struct {
    pStreamNamePlayback: [*c]const u8 align(2) = null,
    pStreamNameCapture: [*c]const u8 align(2) = null,
    channelMap: c_int align(2) = 0,
};
const struct_unnamed_45 = extern struct {
    allowNominalSampleRateChange: ma_bool32 align(2) = 0,
};
const struct_unnamed_46 = extern struct {
    streamType: ma_opensl_stream_type align(2) = @import("std").mem.zeroes(ma_opensl_stream_type),
    recordingPreset: ma_opensl_recording_preset align(2) = @import("std").mem.zeroes(ma_opensl_recording_preset),
    enableCompatibilityWorkarounds: ma_bool32 align(2) = 0,
};
const struct_unnamed_47 = extern struct {
    usage: ma_aaudio_usage align(2) = @import("std").mem.zeroes(ma_aaudio_usage),
    contentType: ma_aaudio_content_type align(2) = @import("std").mem.zeroes(ma_aaudio_content_type),
    inputPreset: ma_aaudio_input_preset align(2) = @import("std").mem.zeroes(ma_aaudio_input_preset),
    allowedCapturePolicy: ma_aaudio_allowed_capture_policy align(2) = @import("std").mem.zeroes(ma_aaudio_allowed_capture_policy),
    noAutoStartAfterReroute: ma_bool32 align(2) = 0,
    enableCompatibilityWorkarounds: ma_bool32 align(2) = 0,
    allowSetBufferCapacity: ma_bool32 align(2) = 0,
};
pub const struct_ma_device_config = extern struct {
    deviceType: ma_device_type align(2) = @import("std").mem.zeroes(ma_device_type),
    sampleRate: ma_uint32 align(2) = 0,
    periodSizeInFrames: ma_uint32 align(2) = 0,
    periodSizeInMilliseconds: ma_uint32 align(2) = 0,
    periods: ma_uint32 align(2) = 0,
    performanceProfile: ma_performance_profile align(2) = @import("std").mem.zeroes(ma_performance_profile),
    noPreSilencedOutputBuffer: ma_bool8 = 0,
    noClip: ma_bool8 = 0,
    noDisableDenormals: ma_bool8 = 0,
    noFixedSizedCallback: ma_bool8 = 0,
    dataCallback: ma_device_data_proc align(2) = null,
    notificationCallback: ma_device_notification_proc align(2) = null,
    stopCallback: ma_stop_proc align(2) = null,
    pUserData: ?*anyopaque align(2) = null,
    resampling: ma_resampler_config = @import("std").mem.zeroes(ma_resampler_config),
    playback: struct_unnamed_40 = @import("std").mem.zeroes(struct_unnamed_40),
    capture: struct_unnamed_41 = @import("std").mem.zeroes(struct_unnamed_41),
    wasapi: struct_unnamed_42 = @import("std").mem.zeroes(struct_unnamed_42),
    alsa: struct_unnamed_43 = @import("std").mem.zeroes(struct_unnamed_43),
    pulse: struct_unnamed_44 = @import("std").mem.zeroes(struct_unnamed_44),
    coreaudio: struct_unnamed_45 = @import("std").mem.zeroes(struct_unnamed_45),
    opensl: struct_unnamed_46 = @import("std").mem.zeroes(struct_unnamed_46),
    aaudio: struct_unnamed_47 = @import("std").mem.zeroes(struct_unnamed_47),
};
pub const ma_device_config = struct_ma_device_config;
pub const struct_ma_backend_callbacks = extern struct {
    onContextInit: ?*const fn (pContext: [*c]ma_context, pConfig: [*c]const ma_context_config, pCallbacks: [*c]ma_backend_callbacks) callconv(.c) ma_result align(2) = null,
    onContextUninit: ?*const fn (pContext: [*c]ma_context) callconv(.c) ma_result align(2) = null,
    onContextEnumerateDevices: ?*const fn (pContext: [*c]ma_context, callback: ma_enum_devices_callback_proc, pUserData: ?*anyopaque) callconv(.c) ma_result align(2) = null,
    onContextGetDeviceInfo: ?*const fn (pContext: [*c]ma_context, deviceType: ma_device_type, pDeviceID: [*c]const ma_device_id, pDeviceInfo: [*c]ma_device_info) callconv(.c) ma_result align(2) = null,
    onDeviceInit: ?*const fn (pDevice: [*c]ma_device, pConfig: [*c]const ma_device_config, pDescriptorPlayback: [*c]ma_device_descriptor, pDescriptorCapture: [*c]ma_device_descriptor) callconv(.c) ma_result align(2) = null,
    onDeviceUninit: ?*const fn (pDevice: [*c]ma_device) callconv(.c) ma_result align(2) = null,
    onDeviceStart: ?*const fn (pDevice: [*c]ma_device) callconv(.c) ma_result align(2) = null,
    onDeviceStop: ?*const fn (pDevice: [*c]ma_device) callconv(.c) ma_result align(2) = null,
    onDeviceRead: ?*const fn (pDevice: [*c]ma_device, pFrames: ?*anyopaque, frameCount: ma_uint32, pFramesRead: [*c]ma_uint32) callconv(.c) ma_result align(2) = null,
    onDeviceWrite: ?*const fn (pDevice: [*c]ma_device, pFrames: ?*const anyopaque, frameCount: ma_uint32, pFramesWritten: [*c]ma_uint32) callconv(.c) ma_result align(2) = null,
    onDeviceDataLoop: ?*const fn (pDevice: [*c]ma_device) callconv(.c) ma_result align(2) = null,
    onDeviceDataLoopWakeup: ?*const fn (pDevice: [*c]ma_device) callconv(.c) ma_result align(2) = null,
    onDeviceGetInfo: ?*const fn (pDevice: [*c]ma_device, @"type": ma_device_type, pDeviceInfo: [*c]ma_device_info) callconv(.c) ma_result align(2) = null,
};
pub const ma_backend_callbacks = struct_ma_backend_callbacks;
const struct_unnamed_49 = extern struct {
    pulseSO: ma_handle align(2) = null,
    pa_mainloop_new: ma_proc align(2) = null,
    pa_mainloop_free: ma_proc align(2) = null,
    pa_mainloop_quit: ma_proc align(2) = null,
    pa_mainloop_get_api: ma_proc align(2) = null,
    pa_mainloop_iterate: ma_proc align(2) = null,
    pa_mainloop_wakeup: ma_proc align(2) = null,
    pa_threaded_mainloop_new: ma_proc align(2) = null,
    pa_threaded_mainloop_free: ma_proc align(2) = null,
    pa_threaded_mainloop_start: ma_proc align(2) = null,
    pa_threaded_mainloop_stop: ma_proc align(2) = null,
    pa_threaded_mainloop_lock: ma_proc align(2) = null,
    pa_threaded_mainloop_unlock: ma_proc align(2) = null,
    pa_threaded_mainloop_wait: ma_proc align(2) = null,
    pa_threaded_mainloop_signal: ma_proc align(2) = null,
    pa_threaded_mainloop_accept: ma_proc align(2) = null,
    pa_threaded_mainloop_get_retval: ma_proc align(2) = null,
    pa_threaded_mainloop_get_api: ma_proc align(2) = null,
    pa_threaded_mainloop_in_thread: ma_proc align(2) = null,
    pa_threaded_mainloop_set_name: ma_proc align(2) = null,
    pa_context_new: ma_proc align(2) = null,
    pa_context_unref: ma_proc align(2) = null,
    pa_context_connect: ma_proc align(2) = null,
    pa_context_disconnect: ma_proc align(2) = null,
    pa_context_set_state_callback: ma_proc align(2) = null,
    pa_context_get_state: ma_proc align(2) = null,
    pa_context_get_sink_info_list: ma_proc align(2) = null,
    pa_context_get_source_info_list: ma_proc align(2) = null,
    pa_context_get_sink_info_by_name: ma_proc align(2) = null,
    pa_context_get_source_info_by_name: ma_proc align(2) = null,
    pa_operation_unref: ma_proc align(2) = null,
    pa_operation_get_state: ma_proc align(2) = null,
    pa_channel_map_init_extend: ma_proc align(2) = null,
    pa_channel_map_valid: ma_proc align(2) = null,
    pa_channel_map_compatible: ma_proc align(2) = null,
    pa_stream_new: ma_proc align(2) = null,
    pa_stream_unref: ma_proc align(2) = null,
    pa_stream_connect_playback: ma_proc align(2) = null,
    pa_stream_connect_record: ma_proc align(2) = null,
    pa_stream_disconnect: ma_proc align(2) = null,
    pa_stream_get_state: ma_proc align(2) = null,
    pa_stream_get_sample_spec: ma_proc align(2) = null,
    pa_stream_get_channel_map: ma_proc align(2) = null,
    pa_stream_get_buffer_attr: ma_proc align(2) = null,
    pa_stream_set_buffer_attr: ma_proc align(2) = null,
    pa_stream_get_device_name: ma_proc align(2) = null,
    pa_stream_set_write_callback: ma_proc align(2) = null,
    pa_stream_set_read_callback: ma_proc align(2) = null,
    pa_stream_set_suspended_callback: ma_proc align(2) = null,
    pa_stream_set_moved_callback: ma_proc align(2) = null,
    pa_stream_is_suspended: ma_proc align(2) = null,
    pa_stream_flush: ma_proc align(2) = null,
    pa_stream_drain: ma_proc align(2) = null,
    pa_stream_is_corked: ma_proc align(2) = null,
    pa_stream_cork: ma_proc align(2) = null,
    pa_stream_trigger: ma_proc align(2) = null,
    pa_stream_begin_write: ma_proc align(2) = null,
    pa_stream_write: ma_proc align(2) = null,
    pa_stream_peek: ma_proc align(2) = null,
    pa_stream_drop: ma_proc align(2) = null,
    pa_stream_writable_size: ma_proc align(2) = null,
    pa_stream_readable_size: ma_proc align(2) = null,
    pMainLoop: ma_ptr align(2) = null,
    pPulseContext: ma_ptr align(2) = null,
    pApplicationName: [*c]u8 align(2) = null,
    pServerName: [*c]u8 align(2) = null,
};
const struct_unnamed_50 = extern struct {
    jackSO: ma_handle align(2) = null,
    jack_client_open: ma_proc align(2) = null,
    jack_client_close: ma_proc align(2) = null,
    jack_client_name_size: ma_proc align(2) = null,
    jack_set_process_callback: ma_proc align(2) = null,
    jack_set_buffer_size_callback: ma_proc align(2) = null,
    jack_on_shutdown: ma_proc align(2) = null,
    jack_get_sample_rate: ma_proc align(2) = null,
    jack_get_buffer_size: ma_proc align(2) = null,
    jack_get_ports: ma_proc align(2) = null,
    jack_activate: ma_proc align(2) = null,
    jack_deactivate: ma_proc align(2) = null,
    jack_connect: ma_proc align(2) = null,
    jack_port_register: ma_proc align(2) = null,
    jack_port_name: ma_proc align(2) = null,
    jack_port_get_buffer: ma_proc align(2) = null,
    jack_free: ma_proc align(2) = null,
    pClientName: [*c]u8 align(2) = null,
    tryStartServer: ma_bool32 align(2) = 0,
};
const struct_unnamed_51 = extern struct {
    _unused: c_int align(2) = 0,
};
const union_unnamed_48 = extern union {
    pulse: struct_unnamed_49,
    jack: struct_unnamed_50,
    null_backend: struct_unnamed_51,
};
const struct_unnamed_53 = extern struct {
    _unused: c_int align(2) = 0,
};
const union_unnamed_52 = extern union {
    posix: struct_unnamed_53 align(2),
    _unused: c_int align(2),
};
pub const struct_ma_context = extern struct {
    callbacks: ma_backend_callbacks align(2) = @import("std").mem.zeroes(ma_backend_callbacks),
    backend: ma_backend align(2) = @import("std").mem.zeroes(ma_backend),
    pLog: [*c]ma_log align(2) = null,
    log: ma_log = @import("std").mem.zeroes(ma_log),
    threadPriority: ma_thread_priority align(2) = @import("std").mem.zeroes(ma_thread_priority),
    threadStackSize: usize align(2) = 0,
    pUserData: ?*anyopaque align(2) = null,
    allocationCallbacks: ma_allocation_callbacks = @import("std").mem.zeroes(ma_allocation_callbacks),
    deviceEnumLock: ma_mutex align(2) = @import("std").mem.zeroes(ma_mutex),
    deviceInfoLock: ma_mutex align(2) = @import("std").mem.zeroes(ma_mutex),
    deviceInfoCapacity: ma_uint32 align(2) = 0,
    playbackDeviceInfoCount: ma_uint32 align(2) = 0,
    captureDeviceInfoCount: ma_uint32 align(2) = 0,
    pDeviceInfos: [*c]ma_device_info align(2) = null,
    unnamed_0: union_unnamed_48 = @import("std").mem.zeroes(union_unnamed_48),
    unnamed_1: union_unnamed_52 = @import("std").mem.zeroes(union_unnamed_52),
    pub const ma_context_uninit = __root.ma_context_uninit;
    pub const ma_context_get_log = __root.ma_context_get_log;
    pub const ma_context_enumerate_devices = __root.ma_context_enumerate_devices;
    pub const ma_context_get_devices = __root.ma_context_get_devices;
    pub const ma_context_get_device_info = __root.ma_context_get_device_info;
    pub const ma_context_is_loopback_supported = __root.ma_context_is_loopback_supported;
    pub const ma_device_init = __root.ma_device_init;
    pub const uninit = __root.ma_context_uninit;
    pub const get_log = __root.ma_context_get_log;
    pub const enumerate_devices = __root.ma_context_enumerate_devices;
    pub const get_devices = __root.ma_context_get_devices;
    pub const get_device_info = __root.ma_context_get_device_info;
    pub const is_loopback_supported = __root.ma_context_is_loopback_supported;
    pub const init = __root.ma_device_init;
};
pub const MA_CHANNEL_NONE: c_int = 0;
pub const MA_CHANNEL_MONO: c_int = 1;
pub const MA_CHANNEL_FRONT_LEFT: c_int = 2;
pub const MA_CHANNEL_FRONT_RIGHT: c_int = 3;
pub const MA_CHANNEL_FRONT_CENTER: c_int = 4;
pub const MA_CHANNEL_LFE: c_int = 5;
pub const MA_CHANNEL_BACK_LEFT: c_int = 6;
pub const MA_CHANNEL_BACK_RIGHT: c_int = 7;
pub const MA_CHANNEL_FRONT_LEFT_CENTER: c_int = 8;
pub const MA_CHANNEL_FRONT_RIGHT_CENTER: c_int = 9;
pub const MA_CHANNEL_BACK_CENTER: c_int = 10;
pub const MA_CHANNEL_SIDE_LEFT: c_int = 11;
pub const MA_CHANNEL_SIDE_RIGHT: c_int = 12;
pub const MA_CHANNEL_TOP_CENTER: c_int = 13;
pub const MA_CHANNEL_TOP_FRONT_LEFT: c_int = 14;
pub const MA_CHANNEL_TOP_FRONT_CENTER: c_int = 15;
pub const MA_CHANNEL_TOP_FRONT_RIGHT: c_int = 16;
pub const MA_CHANNEL_TOP_BACK_LEFT: c_int = 17;
pub const MA_CHANNEL_TOP_BACK_CENTER: c_int = 18;
pub const MA_CHANNEL_TOP_BACK_RIGHT: c_int = 19;
pub const MA_CHANNEL_AUX_0: c_int = 20;
pub const MA_CHANNEL_AUX_1: c_int = 21;
pub const MA_CHANNEL_AUX_2: c_int = 22;
pub const MA_CHANNEL_AUX_3: c_int = 23;
pub const MA_CHANNEL_AUX_4: c_int = 24;
pub const MA_CHANNEL_AUX_5: c_int = 25;
pub const MA_CHANNEL_AUX_6: c_int = 26;
pub const MA_CHANNEL_AUX_7: c_int = 27;
pub const MA_CHANNEL_AUX_8: c_int = 28;
pub const MA_CHANNEL_AUX_9: c_int = 29;
pub const MA_CHANNEL_AUX_10: c_int = 30;
pub const MA_CHANNEL_AUX_11: c_int = 31;
pub const MA_CHANNEL_AUX_12: c_int = 32;
pub const MA_CHANNEL_AUX_13: c_int = 33;
pub const MA_CHANNEL_AUX_14: c_int = 34;
pub const MA_CHANNEL_AUX_15: c_int = 35;
pub const MA_CHANNEL_AUX_16: c_int = 36;
pub const MA_CHANNEL_AUX_17: c_int = 37;
pub const MA_CHANNEL_AUX_18: c_int = 38;
pub const MA_CHANNEL_AUX_19: c_int = 39;
pub const MA_CHANNEL_AUX_20: c_int = 40;
pub const MA_CHANNEL_AUX_21: c_int = 41;
pub const MA_CHANNEL_AUX_22: c_int = 42;
pub const MA_CHANNEL_AUX_23: c_int = 43;
pub const MA_CHANNEL_AUX_24: c_int = 44;
pub const MA_CHANNEL_AUX_25: c_int = 45;
pub const MA_CHANNEL_AUX_26: c_int = 46;
pub const MA_CHANNEL_AUX_27: c_int = 47;
pub const MA_CHANNEL_AUX_28: c_int = 48;
pub const MA_CHANNEL_AUX_29: c_int = 49;
pub const MA_CHANNEL_AUX_30: c_int = 50;
pub const MA_CHANNEL_AUX_31: c_int = 51;
pub const MA_CHANNEL_LEFT: c_int = 2;
pub const MA_CHANNEL_RIGHT: c_int = 3;
pub const MA_CHANNEL_POSITION_COUNT: c_int = 52;
pub const _ma_channel_position = c_uint;
pub const MA_SUCCESS: c_int = 0;
pub const MA_ERROR: c_int = -1;
pub const MA_INVALID_ARGS: c_int = -2;
pub const MA_INVALID_OPERATION: c_int = -3;
pub const MA_OUT_OF_MEMORY: c_int = -4;
pub const MA_OUT_OF_RANGE: c_int = -5;
pub const MA_ACCESS_DENIED: c_int = -6;
pub const MA_DOES_NOT_EXIST: c_int = -7;
pub const MA_ALREADY_EXISTS: c_int = -8;
pub const MA_TOO_MANY_OPEN_FILES: c_int = -9;
pub const MA_INVALID_FILE: c_int = -10;
pub const MA_TOO_BIG: c_int = -11;
pub const MA_PATH_TOO_LONG: c_int = -12;
pub const MA_NAME_TOO_LONG: c_int = -13;
pub const MA_NOT_DIRECTORY: c_int = -14;
pub const MA_IS_DIRECTORY: c_int = -15;
pub const MA_DIRECTORY_NOT_EMPTY: c_int = -16;
pub const MA_AT_END: c_int = -17;
pub const MA_NO_SPACE: c_int = -18;
pub const MA_BUSY: c_int = -19;
pub const MA_IO_ERROR: c_int = -20;
pub const MA_INTERRUPT: c_int = -21;
pub const MA_UNAVAILABLE: c_int = -22;
pub const MA_ALREADY_IN_USE: c_int = -23;
pub const MA_BAD_ADDRESS: c_int = -24;
pub const MA_BAD_SEEK: c_int = -25;
pub const MA_BAD_PIPE: c_int = -26;
pub const MA_DEADLOCK: c_int = -27;
pub const MA_TOO_MANY_LINKS: c_int = -28;
pub const MA_NOT_IMPLEMENTED: c_int = -29;
pub const MA_NO_MESSAGE: c_int = -30;
pub const MA_BAD_MESSAGE: c_int = -31;
pub const MA_NO_DATA_AVAILABLE: c_int = -32;
pub const MA_INVALID_DATA: c_int = -33;
pub const MA_TIMEOUT: c_int = -34;
pub const MA_NO_NETWORK: c_int = -35;
pub const MA_NOT_UNIQUE: c_int = -36;
pub const MA_NOT_SOCKET: c_int = -37;
pub const MA_NO_ADDRESS: c_int = -38;
pub const MA_BAD_PROTOCOL: c_int = -39;
pub const MA_PROTOCOL_UNAVAILABLE: c_int = -40;
pub const MA_PROTOCOL_NOT_SUPPORTED: c_int = -41;
pub const MA_PROTOCOL_FAMILY_NOT_SUPPORTED: c_int = -42;
pub const MA_ADDRESS_FAMILY_NOT_SUPPORTED: c_int = -43;
pub const MA_SOCKET_NOT_SUPPORTED: c_int = -44;
pub const MA_CONNECTION_RESET: c_int = -45;
pub const MA_ALREADY_CONNECTED: c_int = -46;
pub const MA_NOT_CONNECTED: c_int = -47;
pub const MA_CONNECTION_REFUSED: c_int = -48;
pub const MA_NO_HOST: c_int = -49;
pub const MA_IN_PROGRESS: c_int = -50;
pub const MA_CANCELLED: c_int = -51;
pub const MA_MEMORY_ALREADY_MAPPED: c_int = -52;
pub const MA_CRC_MISMATCH: c_int = -100;
pub const MA_FORMAT_NOT_SUPPORTED: c_int = -200;
pub const MA_DEVICE_TYPE_NOT_SUPPORTED: c_int = -201;
pub const MA_SHARE_MODE_NOT_SUPPORTED: c_int = -202;
pub const MA_NO_BACKEND: c_int = -203;
pub const MA_NO_DEVICE: c_int = -204;
pub const MA_API_NOT_FOUND: c_int = -205;
pub const MA_INVALID_DEVICE_CONFIG: c_int = -206;
pub const MA_LOOP: c_int = -207;
pub const MA_BACKEND_NOT_ENABLED: c_int = -208;
pub const MA_DEVICE_NOT_INITIALIZED: c_int = -300;
pub const MA_DEVICE_ALREADY_INITIALIZED: c_int = -301;
pub const MA_DEVICE_NOT_STARTED: c_int = -302;
pub const MA_DEVICE_NOT_STOPPED: c_int = -303;
pub const MA_FAILED_TO_INIT_BACKEND: c_int = -400;
pub const MA_FAILED_TO_OPEN_BACKEND_DEVICE: c_int = -401;
pub const MA_FAILED_TO_START_BACKEND_DEVICE: c_int = -402;
pub const MA_FAILED_TO_STOP_BACKEND_DEVICE: c_int = -403;
pub const ma_result = c_int;
pub const ma_stream_format_pcm: c_int = 0;
pub const ma_stream_format = c_uint;
pub const ma_stream_layout_interleaved: c_int = 0;
pub const ma_stream_layout_deinterleaved: c_int = 1;
pub const ma_stream_layout = c_uint;
pub const ma_dither_mode_none: c_int = 0;
pub const ma_dither_mode_rectangle: c_int = 1;
pub const ma_dither_mode_triangle: c_int = 2;
pub const ma_dither_mode = c_uint;
pub const ma_format_unknown: c_int = 0;
pub const ma_format_u8: c_int = 1;
pub const ma_format_s16: c_int = 2;
pub const ma_format_s24: c_int = 3;
pub const ma_format_s32: c_int = 4;
pub const ma_format_f32: c_int = 5;
pub const ma_format_count: c_int = 6;
pub const ma_format = c_uint;
pub const ma_standard_sample_rate_48000: c_int = 48000;
pub const ma_standard_sample_rate_44100: c_int = 44100;
pub const ma_standard_sample_rate_32000: c_int = 32000;
pub const ma_standard_sample_rate_24000: c_int = 24000;
pub const ma_standard_sample_rate_22050: c_int = 22050;
pub const ma_standard_sample_rate_88200: c_int = 88200;
pub const ma_standard_sample_rate_96000: c_int = 96000;
pub const ma_standard_sample_rate_176400: c_int = 176400;
pub const ma_standard_sample_rate_192000: c_int = 192000;
pub const ma_standard_sample_rate_16000: c_int = 16000;
pub const ma_standard_sample_rate_11025: c_int = 11025;
pub const ma_standard_sample_rate_8000: c_int = 8000;
pub const ma_standard_sample_rate_352800: c_int = 352800;
pub const ma_standard_sample_rate_384000: c_int = 384000;
pub const ma_standard_sample_rate_min: c_int = 8000;
pub const ma_standard_sample_rate_max: c_int = 384000;
pub const ma_standard_sample_rate_count: c_int = 14;
pub const ma_standard_sample_rate = c_uint;
pub const ma_channel_mix_mode_rectangular: c_int = 0;
pub const ma_channel_mix_mode_simple: c_int = 1;
pub const ma_channel_mix_mode_custom_weights: c_int = 2;
pub const ma_channel_mix_mode_default: c_int = 0;
pub const ma_channel_mix_mode = c_uint;
pub const ma_standard_channel_map_microsoft: c_int = 0;
pub const ma_standard_channel_map_alsa: c_int = 1;
pub const ma_standard_channel_map_rfc3551: c_int = 2;
pub const ma_standard_channel_map_flac: c_int = 3;
pub const ma_standard_channel_map_vorbis: c_int = 4;
pub const ma_standard_channel_map_sound4: c_int = 5;
pub const ma_standard_channel_map_sndio: c_int = 6;
pub const ma_standard_channel_map_webaudio: c_int = 3;
pub const ma_standard_channel_map_default: c_int = 0;
pub const ma_standard_channel_map = c_uint;
pub const ma_performance_profile_low_latency: c_int = 0;
pub const ma_performance_profile_conservative: c_int = 1;
pub const ma_performance_profile = c_uint;
pub const ma_allocation_callbacks = extern struct {
    pUserData: ?*anyopaque align(2) = null,
    onMalloc: ?*const fn (sz: usize, pUserData: ?*anyopaque) callconv(.c) ?*anyopaque align(2) = null,
    onRealloc: ?*const fn (p: ?*anyopaque, sz: usize, pUserData: ?*anyopaque) callconv(.c) ?*anyopaque align(2) = null,
    onFree: ?*const fn (p: ?*anyopaque, pUserData: ?*anyopaque) callconv(.c) void align(2) = null,
    pub const ma_log_init = __root.ma_log_init;
    pub const init = __root.ma_log_init;
};
pub const ma_lcg = extern struct {
    state: ma_int32 align(2) = 0,
};
pub const ma_atomic_uint32 = extern struct {
    value: ma_uint32 align(2) = 0,
};
pub const ma_atomic_int32 = extern struct {
    value: ma_int32 align(2) = 0,
};
pub const ma_atomic_uint64 = extern struct {
    value: ma_uint64 align(2) = 0,
};
pub const ma_atomic_float = extern struct {
    value: ma_float align(2) = 0,
};
pub const ma_atomic_bool32 = extern struct {
    value: ma_bool32 align(2) = 0,
};
pub const ma_spinlock = ma_uint32;
pub const ma_thread_priority_idle: c_int = -5;
pub const ma_thread_priority_lowest: c_int = -4;
pub const ma_thread_priority_low: c_int = -3;
pub const ma_thread_priority_normal: c_int = -2;
pub const ma_thread_priority_high: c_int = -1;
pub const ma_thread_priority_highest: c_int = 0;
pub const ma_thread_priority_realtime: c_int = 1;
pub const ma_thread_priority_default: c_int = 0;
pub const ma_thread_priority = c_int;
pub const ma_event = extern struct {
    value: ma_uint32 align(2) = 0,
    lock: ma_pthread_mutex_t align(2) = @import("std").mem.zeroes(ma_pthread_mutex_t),
    cond: ma_pthread_cond_t align(2) = @import("std").mem.zeroes(ma_pthread_cond_t),
    pub const ma_event_init = __root.ma_event_init;
    pub const ma_event_uninit = __root.ma_event_uninit;
    pub const ma_event_wait = __root.ma_event_wait;
    pub const ma_event_signal = __root.ma_event_signal;
    pub const init = __root.ma_event_init;
    pub const uninit = __root.ma_event_uninit;
    pub const wait = __root.ma_event_wait;
    pub const signal = __root.ma_event_signal;
};
pub const ma_semaphore = extern struct {
    value: c_int align(2) = 0,
    lock: ma_pthread_mutex_t align(2) = @import("std").mem.zeroes(ma_pthread_mutex_t),
    cond: ma_pthread_cond_t align(2) = @import("std").mem.zeroes(ma_pthread_cond_t),
    pub const ma_semaphore_uninit = __root.ma_semaphore_uninit;
    pub const ma_semaphore_wait = __root.ma_semaphore_wait;
    pub const ma_semaphore_release = __root.ma_semaphore_release;
    pub const uninit = __root.ma_semaphore_uninit;
    pub const wait = __root.ma_semaphore_wait;
    pub const release = __root.ma_semaphore_release;
};
pub extern fn ma_version(pMajor: [*c]ma_uint32, pMinor: [*c]ma_uint32, pRevision: [*c]ma_uint32) void;
pub extern fn ma_version_string() [*c]const u8;
pub const va_list = __NTO_va_list;
pub const ma_log_callback_proc = ?*const fn (pUserData: ?*anyopaque, level: ma_uint32, pMessage: [*c]const u8) callconv(.c) void;
pub const ma_log_callback = extern struct {
    onLog: ma_log_callback_proc align(2) = null,
    pUserData: ?*anyopaque align(2) = null,
};
pub extern fn ma_log_callback_init(onLog: ma_log_callback_proc, pUserData: ?*anyopaque) ma_log_callback;
pub const ma_log = extern struct {
    callbacks: [4]ma_log_callback align(2) = @import("std").mem.zeroes([4]ma_log_callback),
    callbackCount: ma_uint32 align(2) = 0,
    allocationCallbacks: ma_allocation_callbacks = @import("std").mem.zeroes(ma_allocation_callbacks),
    lock: ma_mutex align(2) = @import("std").mem.zeroes(ma_mutex),
    pub const ma_log_uninit = __root.ma_log_uninit;
    pub const ma_log_register_callback = __root.ma_log_register_callback;
    pub const ma_log_unregister_callback = __root.ma_log_unregister_callback;
    pub const ma_log_post = __root.ma_log_post;
    pub const ma_log_postv = __root.ma_log_postv;
    pub const ma_log_postf = __root.ma_log_postf;
    pub const uninit = __root.ma_log_uninit;
    pub const register_callback = __root.ma_log_register_callback;
    pub const unregister_callback = __root.ma_log_unregister_callback;
    pub const post = __root.ma_log_post;
    pub const postv = __root.ma_log_postv;
    pub const postf = __root.ma_log_postf;
};
pub extern fn ma_log_init(pAllocationCallbacks: [*c]const ma_allocation_callbacks, pLog: [*c]ma_log) ma_result;
pub extern fn ma_log_uninit(pLog: [*c]ma_log) void;
pub extern fn ma_log_register_callback(pLog: [*c]ma_log, callback: ma_log_callback) ma_result;
pub extern fn ma_log_unregister_callback(pLog: [*c]ma_log, callback: ma_log_callback) ma_result;
pub extern fn ma_log_post(pLog: [*c]ma_log, level: ma_uint32, pMessage: [*c]const u8) ma_result;
pub extern fn ma_log_postv(pLog: [*c]ma_log, level: ma_uint32, pFormat: [*c]const u8, args: va_list) ma_result;
pub extern fn ma_log_postf(pLog: [*c]ma_log, level: ma_uint32, pFormat: [*c]const u8, ...) ma_result;
pub const ma_biquad_coefficient = extern union {
    f32: f32 align(2),
    s32: ma_int32 align(2),
};
pub const ma_biquad_config = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    b0: f64 align(2) = 0,
    b1: f64 align(2) = 0,
    b2: f64 align(2) = 0,
    a0: f64 align(2) = 0,
    a1: f64 align(2) = 0,
    a2: f64 align(2) = 0,
    pub const ma_biquad_get_heap_size = __root.ma_biquad_get_heap_size;
    pub const ma_biquad_init_preallocated = __root.ma_biquad_init_preallocated;
    pub const ma_biquad_init = __root.ma_biquad_init;
    pub const ma_biquad_reinit = __root.ma_biquad_reinit;
    pub const ma_biquad_node_reinit = __root.ma_biquad_node_reinit;
    pub const size = __root.ma_biquad_get_heap_size;
    pub const preallocated = __root.ma_biquad_init_preallocated;
    pub const init = __root.ma_biquad_init;
    pub const reinit = __root.ma_biquad_reinit;
};
pub extern fn ma_biquad_config_init(format: ma_format, channels: ma_uint32, b0: f64, b1: f64, b2: f64, a0: f64, a1: f64, a2: f64) ma_biquad_config;
pub const ma_biquad = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    b0: ma_biquad_coefficient = @import("std").mem.zeroes(ma_biquad_coefficient),
    b1: ma_biquad_coefficient = @import("std").mem.zeroes(ma_biquad_coefficient),
    b2: ma_biquad_coefficient = @import("std").mem.zeroes(ma_biquad_coefficient),
    a1: ma_biquad_coefficient = @import("std").mem.zeroes(ma_biquad_coefficient),
    a2: ma_biquad_coefficient = @import("std").mem.zeroes(ma_biquad_coefficient),
    pR1: [*c]ma_biquad_coefficient align(2) = null,
    pR2: [*c]ma_biquad_coefficient align(2) = null,
    _pHeap: ?*anyopaque align(2) = null,
    _ownsHeap: ma_bool32 align(2) = 0,
    pub const ma_biquad_uninit = __root.ma_biquad_uninit;
    pub const ma_biquad_clear_cache = __root.ma_biquad_clear_cache;
    pub const ma_biquad_process_pcm_frames = __root.ma_biquad_process_pcm_frames;
    pub const ma_biquad_get_latency = __root.ma_biquad_get_latency;
    pub const uninit = __root.ma_biquad_uninit;
    pub const clear_cache = __root.ma_biquad_clear_cache;
    pub const process_pcm_frames = __root.ma_biquad_process_pcm_frames;
    pub const get_latency = __root.ma_biquad_get_latency;
};
pub extern fn ma_biquad_get_heap_size(pConfig: [*c]const ma_biquad_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_biquad_init_preallocated(pConfig: [*c]const ma_biquad_config, pHeap: ?*anyopaque, pBQ: [*c]ma_biquad) ma_result;
pub extern fn ma_biquad_init(pConfig: [*c]const ma_biquad_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pBQ: [*c]ma_biquad) ma_result;
pub extern fn ma_biquad_uninit(pBQ: [*c]ma_biquad, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_biquad_reinit(pConfig: [*c]const ma_biquad_config, pBQ: [*c]ma_biquad) ma_result;
pub extern fn ma_biquad_clear_cache(pBQ: [*c]ma_biquad) ma_result;
pub extern fn ma_biquad_process_pcm_frames(pBQ: [*c]ma_biquad, pFramesOut: ?*anyopaque, pFramesIn: ?*const anyopaque, frameCount: ma_uint64) ma_result;
pub extern fn ma_biquad_get_latency(pBQ: [*c]const ma_biquad) ma_uint32;
pub const ma_lpf1_config = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    cutoffFrequency: f64 align(2) = 0,
    q: f64 align(2) = 0,
    pub const ma_lpf1_get_heap_size = __root.ma_lpf1_get_heap_size;
    pub const ma_lpf1_init_preallocated = __root.ma_lpf1_init_preallocated;
    pub const ma_lpf1_init = __root.ma_lpf1_init;
    pub const ma_lpf1_reinit = __root.ma_lpf1_reinit;
    pub const ma_lpf2_get_heap_size = __root.ma_lpf2_get_heap_size;
    pub const ma_lpf2_init_preallocated = __root.ma_lpf2_init_preallocated;
    pub const ma_lpf2_init = __root.ma_lpf2_init;
    pub const ma_lpf2_reinit = __root.ma_lpf2_reinit;
    pub const size = __root.ma_lpf1_get_heap_size;
    pub const preallocated = __root.ma_lpf1_init_preallocated;
    pub const init = __root.ma_lpf1_init;
    pub const reinit = __root.ma_lpf1_reinit;
};
pub const ma_lpf2_config = ma_lpf1_config;
pub extern fn ma_lpf1_config_init(format: ma_format, channels: ma_uint32, sampleRate: ma_uint32, cutoffFrequency: f64) ma_lpf1_config;
pub extern fn ma_lpf2_config_init(format: ma_format, channels: ma_uint32, sampleRate: ma_uint32, cutoffFrequency: f64, q: f64) ma_lpf2_config;
pub const ma_lpf1 = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    a: ma_biquad_coefficient = @import("std").mem.zeroes(ma_biquad_coefficient),
    pR1: [*c]ma_biquad_coefficient align(2) = null,
    _pHeap: ?*anyopaque align(2) = null,
    _ownsHeap: ma_bool32 align(2) = 0,
    pub const ma_lpf1_uninit = __root.ma_lpf1_uninit;
    pub const ma_lpf1_clear_cache = __root.ma_lpf1_clear_cache;
    pub const ma_lpf1_process_pcm_frames = __root.ma_lpf1_process_pcm_frames;
    pub const ma_lpf1_get_latency = __root.ma_lpf1_get_latency;
    pub const uninit = __root.ma_lpf1_uninit;
    pub const clear_cache = __root.ma_lpf1_clear_cache;
    pub const process_pcm_frames = __root.ma_lpf1_process_pcm_frames;
    pub const get_latency = __root.ma_lpf1_get_latency;
};
pub extern fn ma_lpf1_get_heap_size(pConfig: [*c]const ma_lpf1_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_lpf1_init_preallocated(pConfig: [*c]const ma_lpf1_config, pHeap: ?*anyopaque, pLPF: [*c]ma_lpf1) ma_result;
pub extern fn ma_lpf1_init(pConfig: [*c]const ma_lpf1_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pLPF: [*c]ma_lpf1) ma_result;
pub extern fn ma_lpf1_uninit(pLPF: [*c]ma_lpf1, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_lpf1_reinit(pConfig: [*c]const ma_lpf1_config, pLPF: [*c]ma_lpf1) ma_result;
pub extern fn ma_lpf1_clear_cache(pLPF: [*c]ma_lpf1) ma_result;
pub extern fn ma_lpf1_process_pcm_frames(pLPF: [*c]ma_lpf1, pFramesOut: ?*anyopaque, pFramesIn: ?*const anyopaque, frameCount: ma_uint64) ma_result;
pub extern fn ma_lpf1_get_latency(pLPF: [*c]const ma_lpf1) ma_uint32;
pub const ma_lpf2 = extern struct {
    bq: ma_biquad = @import("std").mem.zeroes(ma_biquad),
    pub const ma_lpf2_uninit = __root.ma_lpf2_uninit;
    pub const ma_lpf2_clear_cache = __root.ma_lpf2_clear_cache;
    pub const ma_lpf2_process_pcm_frames = __root.ma_lpf2_process_pcm_frames;
    pub const ma_lpf2_get_latency = __root.ma_lpf2_get_latency;
    pub const uninit = __root.ma_lpf2_uninit;
    pub const clear_cache = __root.ma_lpf2_clear_cache;
    pub const process_pcm_frames = __root.ma_lpf2_process_pcm_frames;
    pub const get_latency = __root.ma_lpf2_get_latency;
};
pub extern fn ma_lpf2_get_heap_size(pConfig: [*c]const ma_lpf2_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_lpf2_init_preallocated(pConfig: [*c]const ma_lpf2_config, pHeap: ?*anyopaque, pHPF: [*c]ma_lpf2) ma_result;
pub extern fn ma_lpf2_init(pConfig: [*c]const ma_lpf2_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pLPF: [*c]ma_lpf2) ma_result;
pub extern fn ma_lpf2_uninit(pLPF: [*c]ma_lpf2, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_lpf2_reinit(pConfig: [*c]const ma_lpf2_config, pLPF: [*c]ma_lpf2) ma_result;
pub extern fn ma_lpf2_clear_cache(pLPF: [*c]ma_lpf2) ma_result;
pub extern fn ma_lpf2_process_pcm_frames(pLPF: [*c]ma_lpf2, pFramesOut: ?*anyopaque, pFramesIn: ?*const anyopaque, frameCount: ma_uint64) ma_result;
pub extern fn ma_lpf2_get_latency(pLPF: [*c]const ma_lpf2) ma_uint32;
pub const ma_lpf_config = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    cutoffFrequency: f64 align(2) = 0,
    order: ma_uint32 align(2) = 0,
    pub const ma_lpf_get_heap_size = __root.ma_lpf_get_heap_size;
    pub const ma_lpf_init_preallocated = __root.ma_lpf_init_preallocated;
    pub const ma_lpf_init = __root.ma_lpf_init;
    pub const ma_lpf_reinit = __root.ma_lpf_reinit;
    pub const ma_lpf_node_reinit = __root.ma_lpf_node_reinit;
    pub const size = __root.ma_lpf_get_heap_size;
    pub const preallocated = __root.ma_lpf_init_preallocated;
    pub const init = __root.ma_lpf_init;
    pub const reinit = __root.ma_lpf_reinit;
};
pub extern fn ma_lpf_config_init(format: ma_format, channels: ma_uint32, sampleRate: ma_uint32, cutoffFrequency: f64, order: ma_uint32) ma_lpf_config;
pub const ma_lpf = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    lpf1Count: ma_uint32 align(2) = 0,
    lpf2Count: ma_uint32 align(2) = 0,
    pLPF1: [*c]ma_lpf1 align(2) = null,
    pLPF2: [*c]ma_lpf2 align(2) = null,
    _pHeap: ?*anyopaque align(2) = null,
    _ownsHeap: ma_bool32 align(2) = 0,
    pub const ma_lpf_uninit = __root.ma_lpf_uninit;
    pub const ma_lpf_clear_cache = __root.ma_lpf_clear_cache;
    pub const ma_lpf_process_pcm_frames = __root.ma_lpf_process_pcm_frames;
    pub const ma_lpf_get_latency = __root.ma_lpf_get_latency;
    pub const uninit = __root.ma_lpf_uninit;
    pub const clear_cache = __root.ma_lpf_clear_cache;
    pub const process_pcm_frames = __root.ma_lpf_process_pcm_frames;
    pub const get_latency = __root.ma_lpf_get_latency;
};
pub extern fn ma_lpf_get_heap_size(pConfig: [*c]const ma_lpf_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_lpf_init_preallocated(pConfig: [*c]const ma_lpf_config, pHeap: ?*anyopaque, pLPF: [*c]ma_lpf) ma_result;
pub extern fn ma_lpf_init(pConfig: [*c]const ma_lpf_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pLPF: [*c]ma_lpf) ma_result;
pub extern fn ma_lpf_uninit(pLPF: [*c]ma_lpf, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_lpf_reinit(pConfig: [*c]const ma_lpf_config, pLPF: [*c]ma_lpf) ma_result;
pub extern fn ma_lpf_clear_cache(pLPF: [*c]ma_lpf) ma_result;
pub extern fn ma_lpf_process_pcm_frames(pLPF: [*c]ma_lpf, pFramesOut: ?*anyopaque, pFramesIn: ?*const anyopaque, frameCount: ma_uint64) ma_result;
pub extern fn ma_lpf_get_latency(pLPF: [*c]const ma_lpf) ma_uint32;
pub const ma_hpf1_config = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    cutoffFrequency: f64 align(2) = 0,
    q: f64 align(2) = 0,
    pub const ma_hpf1_get_heap_size = __root.ma_hpf1_get_heap_size;
    pub const ma_hpf1_init_preallocated = __root.ma_hpf1_init_preallocated;
    pub const ma_hpf1_init = __root.ma_hpf1_init;
    pub const ma_hpf1_reinit = __root.ma_hpf1_reinit;
    pub const ma_hpf2_get_heap_size = __root.ma_hpf2_get_heap_size;
    pub const ma_hpf2_init_preallocated = __root.ma_hpf2_init_preallocated;
    pub const ma_hpf2_init = __root.ma_hpf2_init;
    pub const ma_hpf2_reinit = __root.ma_hpf2_reinit;
    pub const size = __root.ma_hpf1_get_heap_size;
    pub const preallocated = __root.ma_hpf1_init_preallocated;
    pub const init = __root.ma_hpf1_init;
    pub const reinit = __root.ma_hpf1_reinit;
};
pub const ma_hpf2_config = ma_hpf1_config;
pub extern fn ma_hpf1_config_init(format: ma_format, channels: ma_uint32, sampleRate: ma_uint32, cutoffFrequency: f64) ma_hpf1_config;
pub extern fn ma_hpf2_config_init(format: ma_format, channels: ma_uint32, sampleRate: ma_uint32, cutoffFrequency: f64, q: f64) ma_hpf2_config;
pub const ma_hpf1 = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    a: ma_biquad_coefficient = @import("std").mem.zeroes(ma_biquad_coefficient),
    pR1: [*c]ma_biquad_coefficient align(2) = null,
    _pHeap: ?*anyopaque align(2) = null,
    _ownsHeap: ma_bool32 align(2) = 0,
    pub const ma_hpf1_uninit = __root.ma_hpf1_uninit;
    pub const ma_hpf1_process_pcm_frames = __root.ma_hpf1_process_pcm_frames;
    pub const ma_hpf1_get_latency = __root.ma_hpf1_get_latency;
    pub const uninit = __root.ma_hpf1_uninit;
    pub const process_pcm_frames = __root.ma_hpf1_process_pcm_frames;
    pub const get_latency = __root.ma_hpf1_get_latency;
};
pub extern fn ma_hpf1_get_heap_size(pConfig: [*c]const ma_hpf1_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_hpf1_init_preallocated(pConfig: [*c]const ma_hpf1_config, pHeap: ?*anyopaque, pLPF: [*c]ma_hpf1) ma_result;
pub extern fn ma_hpf1_init(pConfig: [*c]const ma_hpf1_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pHPF: [*c]ma_hpf1) ma_result;
pub extern fn ma_hpf1_uninit(pHPF: [*c]ma_hpf1, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_hpf1_reinit(pConfig: [*c]const ma_hpf1_config, pHPF: [*c]ma_hpf1) ma_result;
pub extern fn ma_hpf1_process_pcm_frames(pHPF: [*c]ma_hpf1, pFramesOut: ?*anyopaque, pFramesIn: ?*const anyopaque, frameCount: ma_uint64) ma_result;
pub extern fn ma_hpf1_get_latency(pHPF: [*c]const ma_hpf1) ma_uint32;
pub const ma_hpf2 = extern struct {
    bq: ma_biquad = @import("std").mem.zeroes(ma_biquad),
    pub const ma_hpf2_uninit = __root.ma_hpf2_uninit;
    pub const ma_hpf2_process_pcm_frames = __root.ma_hpf2_process_pcm_frames;
    pub const ma_hpf2_get_latency = __root.ma_hpf2_get_latency;
    pub const uninit = __root.ma_hpf2_uninit;
    pub const process_pcm_frames = __root.ma_hpf2_process_pcm_frames;
    pub const get_latency = __root.ma_hpf2_get_latency;
};
pub extern fn ma_hpf2_get_heap_size(pConfig: [*c]const ma_hpf2_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_hpf2_init_preallocated(pConfig: [*c]const ma_hpf2_config, pHeap: ?*anyopaque, pHPF: [*c]ma_hpf2) ma_result;
pub extern fn ma_hpf2_init(pConfig: [*c]const ma_hpf2_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pHPF: [*c]ma_hpf2) ma_result;
pub extern fn ma_hpf2_uninit(pHPF: [*c]ma_hpf2, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_hpf2_reinit(pConfig: [*c]const ma_hpf2_config, pHPF: [*c]ma_hpf2) ma_result;
pub extern fn ma_hpf2_process_pcm_frames(pHPF: [*c]ma_hpf2, pFramesOut: ?*anyopaque, pFramesIn: ?*const anyopaque, frameCount: ma_uint64) ma_result;
pub extern fn ma_hpf2_get_latency(pHPF: [*c]const ma_hpf2) ma_uint32;
pub const ma_hpf_config = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    cutoffFrequency: f64 align(2) = 0,
    order: ma_uint32 align(2) = 0,
    pub const ma_hpf_get_heap_size = __root.ma_hpf_get_heap_size;
    pub const ma_hpf_init_preallocated = __root.ma_hpf_init_preallocated;
    pub const ma_hpf_init = __root.ma_hpf_init;
    pub const ma_hpf_reinit = __root.ma_hpf_reinit;
    pub const ma_hpf_node_reinit = __root.ma_hpf_node_reinit;
    pub const size = __root.ma_hpf_get_heap_size;
    pub const preallocated = __root.ma_hpf_init_preallocated;
    pub const init = __root.ma_hpf_init;
    pub const reinit = __root.ma_hpf_reinit;
};
pub extern fn ma_hpf_config_init(format: ma_format, channels: ma_uint32, sampleRate: ma_uint32, cutoffFrequency: f64, order: ma_uint32) ma_hpf_config;
pub const ma_hpf = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    hpf1Count: ma_uint32 align(2) = 0,
    hpf2Count: ma_uint32 align(2) = 0,
    pHPF1: [*c]ma_hpf1 align(2) = null,
    pHPF2: [*c]ma_hpf2 align(2) = null,
    _pHeap: ?*anyopaque align(2) = null,
    _ownsHeap: ma_bool32 align(2) = 0,
    pub const ma_hpf_uninit = __root.ma_hpf_uninit;
    pub const ma_hpf_process_pcm_frames = __root.ma_hpf_process_pcm_frames;
    pub const ma_hpf_get_latency = __root.ma_hpf_get_latency;
    pub const uninit = __root.ma_hpf_uninit;
    pub const process_pcm_frames = __root.ma_hpf_process_pcm_frames;
    pub const get_latency = __root.ma_hpf_get_latency;
};
pub extern fn ma_hpf_get_heap_size(pConfig: [*c]const ma_hpf_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_hpf_init_preallocated(pConfig: [*c]const ma_hpf_config, pHeap: ?*anyopaque, pLPF: [*c]ma_hpf) ma_result;
pub extern fn ma_hpf_init(pConfig: [*c]const ma_hpf_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pHPF: [*c]ma_hpf) ma_result;
pub extern fn ma_hpf_uninit(pHPF: [*c]ma_hpf, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_hpf_reinit(pConfig: [*c]const ma_hpf_config, pHPF: [*c]ma_hpf) ma_result;
pub extern fn ma_hpf_process_pcm_frames(pHPF: [*c]ma_hpf, pFramesOut: ?*anyopaque, pFramesIn: ?*const anyopaque, frameCount: ma_uint64) ma_result;
pub extern fn ma_hpf_get_latency(pHPF: [*c]const ma_hpf) ma_uint32;
pub const ma_bpf2_config = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    cutoffFrequency: f64 align(2) = 0,
    q: f64 align(2) = 0,
    pub const ma_bpf2_get_heap_size = __root.ma_bpf2_get_heap_size;
    pub const ma_bpf2_init_preallocated = __root.ma_bpf2_init_preallocated;
    pub const ma_bpf2_init = __root.ma_bpf2_init;
    pub const ma_bpf2_reinit = __root.ma_bpf2_reinit;
    pub const size = __root.ma_bpf2_get_heap_size;
    pub const preallocated = __root.ma_bpf2_init_preallocated;
    pub const init = __root.ma_bpf2_init;
    pub const reinit = __root.ma_bpf2_reinit;
};
pub extern fn ma_bpf2_config_init(format: ma_format, channels: ma_uint32, sampleRate: ma_uint32, cutoffFrequency: f64, q: f64) ma_bpf2_config;
pub const ma_bpf2 = extern struct {
    bq: ma_biquad = @import("std").mem.zeroes(ma_biquad),
    pub const ma_bpf2_uninit = __root.ma_bpf2_uninit;
    pub const ma_bpf2_process_pcm_frames = __root.ma_bpf2_process_pcm_frames;
    pub const ma_bpf2_get_latency = __root.ma_bpf2_get_latency;
    pub const uninit = __root.ma_bpf2_uninit;
    pub const process_pcm_frames = __root.ma_bpf2_process_pcm_frames;
    pub const get_latency = __root.ma_bpf2_get_latency;
};
pub extern fn ma_bpf2_get_heap_size(pConfig: [*c]const ma_bpf2_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_bpf2_init_preallocated(pConfig: [*c]const ma_bpf2_config, pHeap: ?*anyopaque, pBPF: [*c]ma_bpf2) ma_result;
pub extern fn ma_bpf2_init(pConfig: [*c]const ma_bpf2_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pBPF: [*c]ma_bpf2) ma_result;
pub extern fn ma_bpf2_uninit(pBPF: [*c]ma_bpf2, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_bpf2_reinit(pConfig: [*c]const ma_bpf2_config, pBPF: [*c]ma_bpf2) ma_result;
pub extern fn ma_bpf2_process_pcm_frames(pBPF: [*c]ma_bpf2, pFramesOut: ?*anyopaque, pFramesIn: ?*const anyopaque, frameCount: ma_uint64) ma_result;
pub extern fn ma_bpf2_get_latency(pBPF: [*c]const ma_bpf2) ma_uint32;
pub const ma_bpf_config = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    cutoffFrequency: f64 align(2) = 0,
    order: ma_uint32 align(2) = 0,
    pub const ma_bpf_get_heap_size = __root.ma_bpf_get_heap_size;
    pub const ma_bpf_init_preallocated = __root.ma_bpf_init_preallocated;
    pub const ma_bpf_init = __root.ma_bpf_init;
    pub const ma_bpf_reinit = __root.ma_bpf_reinit;
    pub const ma_bpf_node_reinit = __root.ma_bpf_node_reinit;
    pub const size = __root.ma_bpf_get_heap_size;
    pub const preallocated = __root.ma_bpf_init_preallocated;
    pub const init = __root.ma_bpf_init;
    pub const reinit = __root.ma_bpf_reinit;
};
pub extern fn ma_bpf_config_init(format: ma_format, channels: ma_uint32, sampleRate: ma_uint32, cutoffFrequency: f64, order: ma_uint32) ma_bpf_config;
pub const ma_bpf = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    bpf2Count: ma_uint32 align(2) = 0,
    pBPF2: [*c]ma_bpf2 align(2) = null,
    _pHeap: ?*anyopaque align(2) = null,
    _ownsHeap: ma_bool32 align(2) = 0,
    pub const ma_bpf_uninit = __root.ma_bpf_uninit;
    pub const ma_bpf_process_pcm_frames = __root.ma_bpf_process_pcm_frames;
    pub const ma_bpf_get_latency = __root.ma_bpf_get_latency;
    pub const uninit = __root.ma_bpf_uninit;
    pub const process_pcm_frames = __root.ma_bpf_process_pcm_frames;
    pub const get_latency = __root.ma_bpf_get_latency;
};
pub extern fn ma_bpf_get_heap_size(pConfig: [*c]const ma_bpf_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_bpf_init_preallocated(pConfig: [*c]const ma_bpf_config, pHeap: ?*anyopaque, pBPF: [*c]ma_bpf) ma_result;
pub extern fn ma_bpf_init(pConfig: [*c]const ma_bpf_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pBPF: [*c]ma_bpf) ma_result;
pub extern fn ma_bpf_uninit(pBPF: [*c]ma_bpf, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_bpf_reinit(pConfig: [*c]const ma_bpf_config, pBPF: [*c]ma_bpf) ma_result;
pub extern fn ma_bpf_process_pcm_frames(pBPF: [*c]ma_bpf, pFramesOut: ?*anyopaque, pFramesIn: ?*const anyopaque, frameCount: ma_uint64) ma_result;
pub extern fn ma_bpf_get_latency(pBPF: [*c]const ma_bpf) ma_uint32;
pub const ma_notch2_config = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    q: f64 align(2) = 0,
    frequency: f64 align(2) = 0,
    pub const ma_notch2_get_heap_size = __root.ma_notch2_get_heap_size;
    pub const ma_notch2_init_preallocated = __root.ma_notch2_init_preallocated;
    pub const ma_notch2_init = __root.ma_notch2_init;
    pub const ma_notch2_reinit = __root.ma_notch2_reinit;
    pub const ma_notch_node_reinit = __root.ma_notch_node_reinit;
    pub const size = __root.ma_notch2_get_heap_size;
    pub const preallocated = __root.ma_notch2_init_preallocated;
    pub const init = __root.ma_notch2_init;
    pub const reinit = __root.ma_notch2_reinit;
};
pub const ma_notch_config = ma_notch2_config;
pub extern fn ma_notch2_config_init(format: ma_format, channels: ma_uint32, sampleRate: ma_uint32, q: f64, frequency: f64) ma_notch2_config;
pub const ma_notch2 = extern struct {
    bq: ma_biquad = @import("std").mem.zeroes(ma_biquad),
    pub const ma_notch2_uninit = __root.ma_notch2_uninit;
    pub const ma_notch2_process_pcm_frames = __root.ma_notch2_process_pcm_frames;
    pub const ma_notch2_get_latency = __root.ma_notch2_get_latency;
    pub const uninit = __root.ma_notch2_uninit;
    pub const process_pcm_frames = __root.ma_notch2_process_pcm_frames;
    pub const get_latency = __root.ma_notch2_get_latency;
};
pub extern fn ma_notch2_get_heap_size(pConfig: [*c]const ma_notch2_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_notch2_init_preallocated(pConfig: [*c]const ma_notch2_config, pHeap: ?*anyopaque, pFilter: [*c]ma_notch2) ma_result;
pub extern fn ma_notch2_init(pConfig: [*c]const ma_notch2_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pFilter: [*c]ma_notch2) ma_result;
pub extern fn ma_notch2_uninit(pFilter: [*c]ma_notch2, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_notch2_reinit(pConfig: [*c]const ma_notch2_config, pFilter: [*c]ma_notch2) ma_result;
pub extern fn ma_notch2_process_pcm_frames(pFilter: [*c]ma_notch2, pFramesOut: ?*anyopaque, pFramesIn: ?*const anyopaque, frameCount: ma_uint64) ma_result;
pub extern fn ma_notch2_get_latency(pFilter: [*c]const ma_notch2) ma_uint32;
pub const ma_peak2_config = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    gainDB: f64 align(2) = 0,
    q: f64 align(2) = 0,
    frequency: f64 align(2) = 0,
    pub const ma_peak2_get_heap_size = __root.ma_peak2_get_heap_size;
    pub const ma_peak2_init_preallocated = __root.ma_peak2_init_preallocated;
    pub const ma_peak2_init = __root.ma_peak2_init;
    pub const ma_peak2_reinit = __root.ma_peak2_reinit;
    pub const ma_peak_node_reinit = __root.ma_peak_node_reinit;
    pub const size = __root.ma_peak2_get_heap_size;
    pub const preallocated = __root.ma_peak2_init_preallocated;
    pub const init = __root.ma_peak2_init;
    pub const reinit = __root.ma_peak2_reinit;
};
pub const ma_peak_config = ma_peak2_config;
pub extern fn ma_peak2_config_init(format: ma_format, channels: ma_uint32, sampleRate: ma_uint32, gainDB: f64, q: f64, frequency: f64) ma_peak2_config;
pub const ma_peak2 = extern struct {
    bq: ma_biquad = @import("std").mem.zeroes(ma_biquad),
    pub const ma_peak2_uninit = __root.ma_peak2_uninit;
    pub const ma_peak2_process_pcm_frames = __root.ma_peak2_process_pcm_frames;
    pub const ma_peak2_get_latency = __root.ma_peak2_get_latency;
    pub const uninit = __root.ma_peak2_uninit;
    pub const process_pcm_frames = __root.ma_peak2_process_pcm_frames;
    pub const get_latency = __root.ma_peak2_get_latency;
};
pub extern fn ma_peak2_get_heap_size(pConfig: [*c]const ma_peak2_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_peak2_init_preallocated(pConfig: [*c]const ma_peak2_config, pHeap: ?*anyopaque, pFilter: [*c]ma_peak2) ma_result;
pub extern fn ma_peak2_init(pConfig: [*c]const ma_peak2_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pFilter: [*c]ma_peak2) ma_result;
pub extern fn ma_peak2_uninit(pFilter: [*c]ma_peak2, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_peak2_reinit(pConfig: [*c]const ma_peak2_config, pFilter: [*c]ma_peak2) ma_result;
pub extern fn ma_peak2_process_pcm_frames(pFilter: [*c]ma_peak2, pFramesOut: ?*anyopaque, pFramesIn: ?*const anyopaque, frameCount: ma_uint64) ma_result;
pub extern fn ma_peak2_get_latency(pFilter: [*c]const ma_peak2) ma_uint32;
pub const ma_loshelf2_config = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    gainDB: f64 align(2) = 0,
    shelfSlope: f64 align(2) = 0,
    frequency: f64 align(2) = 0,
    pub const ma_loshelf2_get_heap_size = __root.ma_loshelf2_get_heap_size;
    pub const ma_loshelf2_init_preallocated = __root.ma_loshelf2_init_preallocated;
    pub const ma_loshelf2_init = __root.ma_loshelf2_init;
    pub const ma_loshelf2_reinit = __root.ma_loshelf2_reinit;
    pub const ma_loshelf_node_reinit = __root.ma_loshelf_node_reinit;
    pub const size = __root.ma_loshelf2_get_heap_size;
    pub const preallocated = __root.ma_loshelf2_init_preallocated;
    pub const init = __root.ma_loshelf2_init;
    pub const reinit = __root.ma_loshelf2_reinit;
};
pub const ma_loshelf_config = ma_loshelf2_config;
pub extern fn ma_loshelf2_config_init(format: ma_format, channels: ma_uint32, sampleRate: ma_uint32, gainDB: f64, shelfSlope: f64, frequency: f64) ma_loshelf2_config;
pub const ma_loshelf2 = extern struct {
    bq: ma_biquad = @import("std").mem.zeroes(ma_biquad),
    pub const ma_loshelf2_uninit = __root.ma_loshelf2_uninit;
    pub const ma_loshelf2_process_pcm_frames = __root.ma_loshelf2_process_pcm_frames;
    pub const ma_loshelf2_get_latency = __root.ma_loshelf2_get_latency;
    pub const uninit = __root.ma_loshelf2_uninit;
    pub const process_pcm_frames = __root.ma_loshelf2_process_pcm_frames;
    pub const get_latency = __root.ma_loshelf2_get_latency;
};
pub extern fn ma_loshelf2_get_heap_size(pConfig: [*c]const ma_loshelf2_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_loshelf2_init_preallocated(pConfig: [*c]const ma_loshelf2_config, pHeap: ?*anyopaque, pFilter: [*c]ma_loshelf2) ma_result;
pub extern fn ma_loshelf2_init(pConfig: [*c]const ma_loshelf2_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pFilter: [*c]ma_loshelf2) ma_result;
pub extern fn ma_loshelf2_uninit(pFilter: [*c]ma_loshelf2, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_loshelf2_reinit(pConfig: [*c]const ma_loshelf2_config, pFilter: [*c]ma_loshelf2) ma_result;
pub extern fn ma_loshelf2_process_pcm_frames(pFilter: [*c]ma_loshelf2, pFramesOut: ?*anyopaque, pFramesIn: ?*const anyopaque, frameCount: ma_uint64) ma_result;
pub extern fn ma_loshelf2_get_latency(pFilter: [*c]const ma_loshelf2) ma_uint32;
pub const ma_hishelf2_config = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    gainDB: f64 align(2) = 0,
    shelfSlope: f64 align(2) = 0,
    frequency: f64 align(2) = 0,
    pub const ma_hishelf2_get_heap_size = __root.ma_hishelf2_get_heap_size;
    pub const ma_hishelf2_init_preallocated = __root.ma_hishelf2_init_preallocated;
    pub const ma_hishelf2_init = __root.ma_hishelf2_init;
    pub const ma_hishelf2_reinit = __root.ma_hishelf2_reinit;
    pub const ma_hishelf_node_reinit = __root.ma_hishelf_node_reinit;
    pub const size = __root.ma_hishelf2_get_heap_size;
    pub const preallocated = __root.ma_hishelf2_init_preallocated;
    pub const init = __root.ma_hishelf2_init;
    pub const reinit = __root.ma_hishelf2_reinit;
};
pub const ma_hishelf_config = ma_hishelf2_config;
pub extern fn ma_hishelf2_config_init(format: ma_format, channels: ma_uint32, sampleRate: ma_uint32, gainDB: f64, shelfSlope: f64, frequency: f64) ma_hishelf2_config;
pub const ma_hishelf2 = extern struct {
    bq: ma_biquad = @import("std").mem.zeroes(ma_biquad),
    pub const ma_hishelf2_uninit = __root.ma_hishelf2_uninit;
    pub const ma_hishelf2_process_pcm_frames = __root.ma_hishelf2_process_pcm_frames;
    pub const ma_hishelf2_get_latency = __root.ma_hishelf2_get_latency;
    pub const uninit = __root.ma_hishelf2_uninit;
    pub const process_pcm_frames = __root.ma_hishelf2_process_pcm_frames;
    pub const get_latency = __root.ma_hishelf2_get_latency;
};
pub extern fn ma_hishelf2_get_heap_size(pConfig: [*c]const ma_hishelf2_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_hishelf2_init_preallocated(pConfig: [*c]const ma_hishelf2_config, pHeap: ?*anyopaque, pFilter: [*c]ma_hishelf2) ma_result;
pub extern fn ma_hishelf2_init(pConfig: [*c]const ma_hishelf2_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pFilter: [*c]ma_hishelf2) ma_result;
pub extern fn ma_hishelf2_uninit(pFilter: [*c]ma_hishelf2, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_hishelf2_reinit(pConfig: [*c]const ma_hishelf2_config, pFilter: [*c]ma_hishelf2) ma_result;
pub extern fn ma_hishelf2_process_pcm_frames(pFilter: [*c]ma_hishelf2, pFramesOut: ?*anyopaque, pFramesIn: ?*const anyopaque, frameCount: ma_uint64) ma_result;
pub extern fn ma_hishelf2_get_latency(pFilter: [*c]const ma_hishelf2) ma_uint32;
pub const ma_delay_config = extern struct {
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    delayInFrames: ma_uint32 align(2) = 0,
    delayStart: ma_bool32 align(2) = 0,
    wet: f32 align(2) = 0,
    dry: f32 align(2) = 0,
    decay: f32 align(2) = 0,
    pub const ma_delay_init = __root.ma_delay_init;
    pub const init = __root.ma_delay_init;
};
pub extern fn ma_delay_config_init(channels: ma_uint32, sampleRate: ma_uint32, delayInFrames: ma_uint32, decay: f32) ma_delay_config;
pub const ma_delay = extern struct {
    config: ma_delay_config align(2) = @import("std").mem.zeroes(ma_delay_config),
    cursor: ma_uint32 align(2) = 0,
    bufferSizeInFrames: ma_uint32 align(2) = 0,
    pBuffer: [*c]f32 align(2) = null,
    pub const ma_delay_uninit = __root.ma_delay_uninit;
    pub const ma_delay_process_pcm_frames = __root.ma_delay_process_pcm_frames;
    pub const ma_delay_set_wet = __root.ma_delay_set_wet;
    pub const ma_delay_get_wet = __root.ma_delay_get_wet;
    pub const ma_delay_set_dry = __root.ma_delay_set_dry;
    pub const ma_delay_get_dry = __root.ma_delay_get_dry;
    pub const ma_delay_set_decay = __root.ma_delay_set_decay;
    pub const ma_delay_get_decay = __root.ma_delay_get_decay;
    pub const uninit = __root.ma_delay_uninit;
    pub const process_pcm_frames = __root.ma_delay_process_pcm_frames;
    pub const set_wet = __root.ma_delay_set_wet;
    pub const get_wet = __root.ma_delay_get_wet;
    pub const set_dry = __root.ma_delay_set_dry;
    pub const get_dry = __root.ma_delay_get_dry;
    pub const set_decay = __root.ma_delay_set_decay;
    pub const get_decay = __root.ma_delay_get_decay;
};
pub extern fn ma_delay_init(pConfig: [*c]const ma_delay_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pDelay: [*c]ma_delay) ma_result;
pub extern fn ma_delay_uninit(pDelay: [*c]ma_delay, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_delay_process_pcm_frames(pDelay: [*c]ma_delay, pFramesOut: ?*anyopaque, pFramesIn: ?*const anyopaque, frameCount: ma_uint32) ma_result;
pub extern fn ma_delay_set_wet(pDelay: [*c]ma_delay, value: f32) void;
pub extern fn ma_delay_get_wet(pDelay: [*c]const ma_delay) f32;
pub extern fn ma_delay_set_dry(pDelay: [*c]ma_delay, value: f32) void;
pub extern fn ma_delay_get_dry(pDelay: [*c]const ma_delay) f32;
pub extern fn ma_delay_set_decay(pDelay: [*c]ma_delay, value: f32) void;
pub extern fn ma_delay_get_decay(pDelay: [*c]const ma_delay) f32;
pub const ma_gainer_config = extern struct {
    channels: ma_uint32 align(2) = 0,
    smoothTimeInFrames: ma_uint32 align(2) = 0,
    pub const ma_gainer_get_heap_size = __root.ma_gainer_get_heap_size;
    pub const ma_gainer_init_preallocated = __root.ma_gainer_init_preallocated;
    pub const ma_gainer_init = __root.ma_gainer_init;
    pub const size = __root.ma_gainer_get_heap_size;
    pub const preallocated = __root.ma_gainer_init_preallocated;
    pub const init = __root.ma_gainer_init;
};
pub extern fn ma_gainer_config_init(channels: ma_uint32, smoothTimeInFrames: ma_uint32) ma_gainer_config;
pub const ma_gainer = extern struct {
    config: ma_gainer_config align(2) = @import("std").mem.zeroes(ma_gainer_config),
    t: ma_uint32 align(2) = 0,
    masterVolume: f32 align(2) = 0,
    pOldGains: [*c]f32 align(2) = null,
    pNewGains: [*c]f32 align(2) = null,
    _pHeap: ?*anyopaque align(2) = null,
    _ownsHeap: ma_bool32 align(2) = 0,
    pub const ma_gainer_uninit = __root.ma_gainer_uninit;
    pub const ma_gainer_process_pcm_frames = __root.ma_gainer_process_pcm_frames;
    pub const ma_gainer_set_gain = __root.ma_gainer_set_gain;
    pub const ma_gainer_set_gains = __root.ma_gainer_set_gains;
    pub const ma_gainer_set_master_volume = __root.ma_gainer_set_master_volume;
    pub const ma_gainer_get_master_volume = __root.ma_gainer_get_master_volume;
    pub const uninit = __root.ma_gainer_uninit;
    pub const process_pcm_frames = __root.ma_gainer_process_pcm_frames;
    pub const set_gain = __root.ma_gainer_set_gain;
    pub const set_gains = __root.ma_gainer_set_gains;
    pub const set_master_volume = __root.ma_gainer_set_master_volume;
    pub const get_master_volume = __root.ma_gainer_get_master_volume;
};
pub extern fn ma_gainer_get_heap_size(pConfig: [*c]const ma_gainer_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_gainer_init_preallocated(pConfig: [*c]const ma_gainer_config, pHeap: ?*anyopaque, pGainer: [*c]ma_gainer) ma_result;
pub extern fn ma_gainer_init(pConfig: [*c]const ma_gainer_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pGainer: [*c]ma_gainer) ma_result;
pub extern fn ma_gainer_uninit(pGainer: [*c]ma_gainer, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_gainer_process_pcm_frames(pGainer: [*c]ma_gainer, pFramesOut: ?*anyopaque, pFramesIn: ?*const anyopaque, frameCount: ma_uint64) ma_result;
pub extern fn ma_gainer_set_gain(pGainer: [*c]ma_gainer, newGain: f32) ma_result;
pub extern fn ma_gainer_set_gains(pGainer: [*c]ma_gainer, pNewGains: [*c]f32) ma_result;
pub extern fn ma_gainer_set_master_volume(pGainer: [*c]ma_gainer, volume: f32) ma_result;
pub extern fn ma_gainer_get_master_volume(pGainer: [*c]const ma_gainer, pVolume: [*c]f32) ma_result;
pub const ma_pan_mode_balance: c_int = 0;
pub const ma_pan_mode_pan: c_int = 1;
pub const ma_pan_mode = c_uint;
pub const ma_panner_config = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    mode: ma_pan_mode align(2) = @import("std").mem.zeroes(ma_pan_mode),
    pan: f32 align(2) = 0,
    pub const ma_panner_init = __root.ma_panner_init;
    pub const init = __root.ma_panner_init;
};
pub extern fn ma_panner_config_init(format: ma_format, channels: ma_uint32) ma_panner_config;
pub const ma_panner = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    mode: ma_pan_mode align(2) = @import("std").mem.zeroes(ma_pan_mode),
    pan: f32 align(2) = 0,
    pub const ma_panner_process_pcm_frames = __root.ma_panner_process_pcm_frames;
    pub const ma_panner_set_mode = __root.ma_panner_set_mode;
    pub const ma_panner_get_mode = __root.ma_panner_get_mode;
    pub const ma_panner_set_pan = __root.ma_panner_set_pan;
    pub const ma_panner_get_pan = __root.ma_panner_get_pan;
    pub const process_pcm_frames = __root.ma_panner_process_pcm_frames;
    pub const set_mode = __root.ma_panner_set_mode;
    pub const get_mode = __root.ma_panner_get_mode;
    pub const set_pan = __root.ma_panner_set_pan;
    pub const get_pan = __root.ma_panner_get_pan;
};
pub extern fn ma_panner_init(pConfig: [*c]const ma_panner_config, pPanner: [*c]ma_panner) ma_result;
pub extern fn ma_panner_process_pcm_frames(pPanner: [*c]ma_panner, pFramesOut: ?*anyopaque, pFramesIn: ?*const anyopaque, frameCount: ma_uint64) ma_result;
pub extern fn ma_panner_set_mode(pPanner: [*c]ma_panner, mode: ma_pan_mode) void;
pub extern fn ma_panner_get_mode(pPanner: [*c]const ma_panner) ma_pan_mode;
pub extern fn ma_panner_set_pan(pPanner: [*c]ma_panner, pan: f32) void;
pub extern fn ma_panner_get_pan(pPanner: [*c]const ma_panner) f32;
pub const ma_fader_config = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    pub const ma_fader_init = __root.ma_fader_init;
    pub const init = __root.ma_fader_init;
};
pub extern fn ma_fader_config_init(format: ma_format, channels: ma_uint32, sampleRate: ma_uint32) ma_fader_config;
pub const ma_fader = extern struct {
    config: ma_fader_config align(2) = @import("std").mem.zeroes(ma_fader_config),
    volumeBeg: f32 align(2) = 0,
    volumeEnd: f32 align(2) = 0,
    lengthInFrames: ma_uint64 align(2) = 0,
    cursorInFrames: ma_int64 align(2) = 0,
    pub const ma_fader_process_pcm_frames = __root.ma_fader_process_pcm_frames;
    pub const ma_fader_get_data_format = __root.ma_fader_get_data_format;
    pub const ma_fader_set_fade = __root.ma_fader_set_fade;
    pub const ma_fader_set_fade_ex = __root.ma_fader_set_fade_ex;
    pub const ma_fader_get_current_volume = __root.ma_fader_get_current_volume;
    pub const process_pcm_frames = __root.ma_fader_process_pcm_frames;
    pub const get_data_format = __root.ma_fader_get_data_format;
    pub const set_fade = __root.ma_fader_set_fade;
    pub const set_fade_ex = __root.ma_fader_set_fade_ex;
    pub const get_current_volume = __root.ma_fader_get_current_volume;
};
pub extern fn ma_fader_init(pConfig: [*c]const ma_fader_config, pFader: [*c]ma_fader) ma_result;
pub extern fn ma_fader_process_pcm_frames(pFader: [*c]ma_fader, pFramesOut: ?*anyopaque, pFramesIn: ?*const anyopaque, frameCount: ma_uint64) ma_result;
pub extern fn ma_fader_get_data_format(pFader: [*c]const ma_fader, pFormat: [*c]ma_format, pChannels: [*c]ma_uint32, pSampleRate: [*c]ma_uint32) void;
pub extern fn ma_fader_set_fade(pFader: [*c]ma_fader, volumeBeg: f32, volumeEnd: f32, lengthInFrames: ma_uint64) void;
pub extern fn ma_fader_set_fade_ex(pFader: [*c]ma_fader, volumeBeg: f32, volumeEnd: f32, lengthInFrames: ma_uint64, startOffsetInFrames: ma_int64) void;
pub extern fn ma_fader_get_current_volume(pFader: [*c]const ma_fader) f32;
pub const ma_vec3f = extern struct {
    x: f32 align(2) = 0,
    y: f32 align(2) = 0,
    z: f32 align(2) = 0,
};
pub const ma_atomic_vec3f = extern struct {
    v: ma_vec3f align(2) = @import("std").mem.zeroes(ma_vec3f),
    lock: ma_spinlock align(2) = 0,
};
pub const ma_attenuation_model_none: c_int = 0;
pub const ma_attenuation_model_inverse: c_int = 1;
pub const ma_attenuation_model_linear: c_int = 2;
pub const ma_attenuation_model_exponential: c_int = 3;
pub const ma_attenuation_model = c_uint;
pub const ma_positioning_absolute: c_int = 0;
pub const ma_positioning_relative: c_int = 1;
pub const ma_positioning = c_uint;
pub const ma_handedness_right: c_int = 0;
pub const ma_handedness_left: c_int = 1;
pub const ma_handedness = c_uint;
pub const ma_spatializer_listener_config = extern struct {
    channelsOut: ma_uint32 align(2) = 0,
    pChannelMapOut: [*c]ma_channel align(2) = null,
    handedness: ma_handedness align(2) = @import("std").mem.zeroes(ma_handedness),
    coneInnerAngleInRadians: f32 align(2) = 0,
    coneOuterAngleInRadians: f32 align(2) = 0,
    coneOuterGain: f32 align(2) = 0,
    speedOfSound: f32 align(2) = 0,
    worldUp: ma_vec3f = @import("std").mem.zeroes(ma_vec3f),
    pub const ma_spatializer_listener_get_heap_size = __root.ma_spatializer_listener_get_heap_size;
    pub const ma_spatializer_listener_init_preallocated = __root.ma_spatializer_listener_init_preallocated;
    pub const ma_spatializer_listener_init = __root.ma_spatializer_listener_init;
    pub const size = __root.ma_spatializer_listener_get_heap_size;
    pub const preallocated = __root.ma_spatializer_listener_init_preallocated;
    pub const init = __root.ma_spatializer_listener_init;
};
pub extern fn ma_spatializer_listener_config_init(channelsOut: ma_uint32) ma_spatializer_listener_config;
pub const ma_spatializer_listener = extern struct {
    config: ma_spatializer_listener_config align(2) = @import("std").mem.zeroes(ma_spatializer_listener_config),
    position: ma_atomic_vec3f = @import("std").mem.zeroes(ma_atomic_vec3f),
    direction: ma_atomic_vec3f = @import("std").mem.zeroes(ma_atomic_vec3f),
    velocity: ma_atomic_vec3f = @import("std").mem.zeroes(ma_atomic_vec3f),
    isEnabled: ma_bool32 align(2) = 0,
    _ownsHeap: ma_bool32 align(2) = 0,
    _pHeap: ?*anyopaque align(2) = null,
    pub const ma_spatializer_listener_uninit = __root.ma_spatializer_listener_uninit;
    pub const ma_spatializer_listener_get_channel_map = __root.ma_spatializer_listener_get_channel_map;
    pub const ma_spatializer_listener_set_cone = __root.ma_spatializer_listener_set_cone;
    pub const ma_spatializer_listener_get_cone = __root.ma_spatializer_listener_get_cone;
    pub const ma_spatializer_listener_set_position = __root.ma_spatializer_listener_set_position;
    pub const ma_spatializer_listener_get_position = __root.ma_spatializer_listener_get_position;
    pub const ma_spatializer_listener_set_direction = __root.ma_spatializer_listener_set_direction;
    pub const ma_spatializer_listener_get_direction = __root.ma_spatializer_listener_get_direction;
    pub const ma_spatializer_listener_set_velocity = __root.ma_spatializer_listener_set_velocity;
    pub const ma_spatializer_listener_get_velocity = __root.ma_spatializer_listener_get_velocity;
    pub const ma_spatializer_listener_set_speed_of_sound = __root.ma_spatializer_listener_set_speed_of_sound;
    pub const ma_spatializer_listener_get_speed_of_sound = __root.ma_spatializer_listener_get_speed_of_sound;
    pub const ma_spatializer_listener_set_world_up = __root.ma_spatializer_listener_set_world_up;
    pub const ma_spatializer_listener_get_world_up = __root.ma_spatializer_listener_get_world_up;
    pub const ma_spatializer_listener_set_enabled = __root.ma_spatializer_listener_set_enabled;
    pub const ma_spatializer_listener_is_enabled = __root.ma_spatializer_listener_is_enabled;
    pub const uninit = __root.ma_spatializer_listener_uninit;
    pub const get_channel_map = __root.ma_spatializer_listener_get_channel_map;
    pub const set_cone = __root.ma_spatializer_listener_set_cone;
    pub const get_cone = __root.ma_spatializer_listener_get_cone;
    pub const set_position = __root.ma_spatializer_listener_set_position;
    pub const get_position = __root.ma_spatializer_listener_get_position;
    pub const set_direction = __root.ma_spatializer_listener_set_direction;
    pub const get_direction = __root.ma_spatializer_listener_get_direction;
    pub const set_velocity = __root.ma_spatializer_listener_set_velocity;
    pub const get_velocity = __root.ma_spatializer_listener_get_velocity;
    pub const set_speed_of_sound = __root.ma_spatializer_listener_set_speed_of_sound;
    pub const get_speed_of_sound = __root.ma_spatializer_listener_get_speed_of_sound;
    pub const set_world_up = __root.ma_spatializer_listener_set_world_up;
    pub const get_world_up = __root.ma_spatializer_listener_get_world_up;
    pub const set_enabled = __root.ma_spatializer_listener_set_enabled;
    pub const is_enabled = __root.ma_spatializer_listener_is_enabled;
};
pub extern fn ma_spatializer_listener_get_heap_size(pConfig: [*c]const ma_spatializer_listener_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_spatializer_listener_init_preallocated(pConfig: [*c]const ma_spatializer_listener_config, pHeap: ?*anyopaque, pListener: [*c]ma_spatializer_listener) ma_result;
pub extern fn ma_spatializer_listener_init(pConfig: [*c]const ma_spatializer_listener_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pListener: [*c]ma_spatializer_listener) ma_result;
pub extern fn ma_spatializer_listener_uninit(pListener: [*c]ma_spatializer_listener, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_spatializer_listener_get_channel_map(pListener: [*c]ma_spatializer_listener) [*c]ma_channel;
pub extern fn ma_spatializer_listener_set_cone(pListener: [*c]ma_spatializer_listener, innerAngleInRadians: f32, outerAngleInRadians: f32, outerGain: f32) void;
pub extern fn ma_spatializer_listener_get_cone(pListener: [*c]const ma_spatializer_listener, pInnerAngleInRadians: [*c]f32, pOuterAngleInRadians: [*c]f32, pOuterGain: [*c]f32) void;
pub extern fn ma_spatializer_listener_set_position(pListener: [*c]ma_spatializer_listener, x: f32, y: f32, z: f32) void;
pub extern fn ma_spatializer_listener_get_position(pListener: [*c]const ma_spatializer_listener) ma_vec3f;
pub extern fn ma_spatializer_listener_set_direction(pListener: [*c]ma_spatializer_listener, x: f32, y: f32, z: f32) void;
pub extern fn ma_spatializer_listener_get_direction(pListener: [*c]const ma_spatializer_listener) ma_vec3f;
pub extern fn ma_spatializer_listener_set_velocity(pListener: [*c]ma_spatializer_listener, x: f32, y: f32, z: f32) void;
pub extern fn ma_spatializer_listener_get_velocity(pListener: [*c]const ma_spatializer_listener) ma_vec3f;
pub extern fn ma_spatializer_listener_set_speed_of_sound(pListener: [*c]ma_spatializer_listener, speedOfSound: f32) void;
pub extern fn ma_spatializer_listener_get_speed_of_sound(pListener: [*c]const ma_spatializer_listener) f32;
pub extern fn ma_spatializer_listener_set_world_up(pListener: [*c]ma_spatializer_listener, x: f32, y: f32, z: f32) void;
pub extern fn ma_spatializer_listener_get_world_up(pListener: [*c]const ma_spatializer_listener) ma_vec3f;
pub extern fn ma_spatializer_listener_set_enabled(pListener: [*c]ma_spatializer_listener, isEnabled: ma_bool32) void;
pub extern fn ma_spatializer_listener_is_enabled(pListener: [*c]const ma_spatializer_listener) ma_bool32;
pub const ma_spatializer_config = extern struct {
    channelsIn: ma_uint32 align(2) = 0,
    channelsOut: ma_uint32 align(2) = 0,
    pChannelMapIn: [*c]ma_channel align(2) = null,
    attenuationModel: ma_attenuation_model align(2) = @import("std").mem.zeroes(ma_attenuation_model),
    positioning: ma_positioning align(2) = @import("std").mem.zeroes(ma_positioning),
    handedness: ma_handedness align(2) = @import("std").mem.zeroes(ma_handedness),
    minGain: f32 align(2) = 0,
    maxGain: f32 align(2) = 0,
    minDistance: f32 align(2) = 0,
    maxDistance: f32 align(2) = 0,
    rolloff: f32 align(2) = 0,
    coneInnerAngleInRadians: f32 align(2) = 0,
    coneOuterAngleInRadians: f32 align(2) = 0,
    coneOuterGain: f32 align(2) = 0,
    dopplerFactor: f32 align(2) = 0,
    directionalAttenuationFactor: f32 align(2) = 0,
    minSpatializationChannelGain: f32 align(2) = 0,
    gainSmoothTimeInFrames: ma_uint32 align(2) = 0,
    pub const ma_spatializer_get_heap_size = __root.ma_spatializer_get_heap_size;
    pub const ma_spatializer_init_preallocated = __root.ma_spatializer_init_preallocated;
    pub const ma_spatializer_init = __root.ma_spatializer_init;
    pub const size = __root.ma_spatializer_get_heap_size;
    pub const preallocated = __root.ma_spatializer_init_preallocated;
    pub const init = __root.ma_spatializer_init;
};
pub extern fn ma_spatializer_config_init(channelsIn: ma_uint32, channelsOut: ma_uint32) ma_spatializer_config;
pub const ma_spatializer = extern struct {
    channelsIn: ma_uint32 align(2) = 0,
    channelsOut: ma_uint32 align(2) = 0,
    pChannelMapIn: [*c]ma_channel align(2) = null,
    attenuationModel: ma_attenuation_model align(2) = @import("std").mem.zeroes(ma_attenuation_model),
    positioning: ma_positioning align(2) = @import("std").mem.zeroes(ma_positioning),
    handedness: ma_handedness align(2) = @import("std").mem.zeroes(ma_handedness),
    minGain: f32 align(2) = 0,
    maxGain: f32 align(2) = 0,
    minDistance: f32 align(2) = 0,
    maxDistance: f32 align(2) = 0,
    rolloff: f32 align(2) = 0,
    coneInnerAngleInRadians: f32 align(2) = 0,
    coneOuterAngleInRadians: f32 align(2) = 0,
    coneOuterGain: f32 align(2) = 0,
    dopplerFactor: f32 align(2) = 0,
    directionalAttenuationFactor: f32 align(2) = 0,
    gainSmoothTimeInFrames: ma_uint32 align(2) = 0,
    position: ma_atomic_vec3f = @import("std").mem.zeroes(ma_atomic_vec3f),
    direction: ma_atomic_vec3f = @import("std").mem.zeroes(ma_atomic_vec3f),
    velocity: ma_atomic_vec3f = @import("std").mem.zeroes(ma_atomic_vec3f),
    dopplerPitch: f32 align(2) = 0,
    minSpatializationChannelGain: f32 align(2) = 0,
    gainer: ma_gainer = @import("std").mem.zeroes(ma_gainer),
    pNewChannelGainsOut: [*c]f32 align(2) = null,
    _pHeap: ?*anyopaque align(2) = null,
    _ownsHeap: ma_bool32 align(2) = 0,
    pub const ma_spatializer_uninit = __root.ma_spatializer_uninit;
    pub const ma_spatializer_process_pcm_frames = __root.ma_spatializer_process_pcm_frames;
    pub const ma_spatializer_set_master_volume = __root.ma_spatializer_set_master_volume;
    pub const ma_spatializer_get_master_volume = __root.ma_spatializer_get_master_volume;
    pub const ma_spatializer_get_input_channels = __root.ma_spatializer_get_input_channels;
    pub const ma_spatializer_get_output_channels = __root.ma_spatializer_get_output_channels;
    pub const ma_spatializer_set_attenuation_model = __root.ma_spatializer_set_attenuation_model;
    pub const ma_spatializer_get_attenuation_model = __root.ma_spatializer_get_attenuation_model;
    pub const ma_spatializer_set_positioning = __root.ma_spatializer_set_positioning;
    pub const ma_spatializer_get_positioning = __root.ma_spatializer_get_positioning;
    pub const ma_spatializer_set_rolloff = __root.ma_spatializer_set_rolloff;
    pub const ma_spatializer_get_rolloff = __root.ma_spatializer_get_rolloff;
    pub const ma_spatializer_set_min_gain = __root.ma_spatializer_set_min_gain;
    pub const ma_spatializer_get_min_gain = __root.ma_spatializer_get_min_gain;
    pub const ma_spatializer_set_max_gain = __root.ma_spatializer_set_max_gain;
    pub const ma_spatializer_get_max_gain = __root.ma_spatializer_get_max_gain;
    pub const ma_spatializer_set_min_distance = __root.ma_spatializer_set_min_distance;
    pub const ma_spatializer_get_min_distance = __root.ma_spatializer_get_min_distance;
    pub const ma_spatializer_set_max_distance = __root.ma_spatializer_set_max_distance;
    pub const ma_spatializer_get_max_distance = __root.ma_spatializer_get_max_distance;
    pub const ma_spatializer_set_cone = __root.ma_spatializer_set_cone;
    pub const ma_spatializer_get_cone = __root.ma_spatializer_get_cone;
    pub const ma_spatializer_set_doppler_factor = __root.ma_spatializer_set_doppler_factor;
    pub const ma_spatializer_get_doppler_factor = __root.ma_spatializer_get_doppler_factor;
    pub const ma_spatializer_set_directional_attenuation_factor = __root.ma_spatializer_set_directional_attenuation_factor;
    pub const ma_spatializer_get_directional_attenuation_factor = __root.ma_spatializer_get_directional_attenuation_factor;
    pub const ma_spatializer_set_position = __root.ma_spatializer_set_position;
    pub const ma_spatializer_get_position = __root.ma_spatializer_get_position;
    pub const ma_spatializer_set_direction = __root.ma_spatializer_set_direction;
    pub const ma_spatializer_get_direction = __root.ma_spatializer_get_direction;
    pub const ma_spatializer_set_velocity = __root.ma_spatializer_set_velocity;
    pub const ma_spatializer_get_velocity = __root.ma_spatializer_get_velocity;
    pub const ma_spatializer_get_relative_position_and_direction = __root.ma_spatializer_get_relative_position_and_direction;
    pub const uninit = __root.ma_spatializer_uninit;
    pub const process_pcm_frames = __root.ma_spatializer_process_pcm_frames;
    pub const set_master_volume = __root.ma_spatializer_set_master_volume;
    pub const get_master_volume = __root.ma_spatializer_get_master_volume;
    pub const get_input_channels = __root.ma_spatializer_get_input_channels;
    pub const get_output_channels = __root.ma_spatializer_get_output_channels;
    pub const set_attenuation_model = __root.ma_spatializer_set_attenuation_model;
    pub const get_attenuation_model = __root.ma_spatializer_get_attenuation_model;
    pub const set_positioning = __root.ma_spatializer_set_positioning;
    pub const get_positioning = __root.ma_spatializer_get_positioning;
    pub const set_rolloff = __root.ma_spatializer_set_rolloff;
    pub const get_rolloff = __root.ma_spatializer_get_rolloff;
    pub const set_min_gain = __root.ma_spatializer_set_min_gain;
    pub const get_min_gain = __root.ma_spatializer_get_min_gain;
    pub const set_max_gain = __root.ma_spatializer_set_max_gain;
    pub const get_max_gain = __root.ma_spatializer_get_max_gain;
    pub const set_min_distance = __root.ma_spatializer_set_min_distance;
    pub const get_min_distance = __root.ma_spatializer_get_min_distance;
    pub const set_max_distance = __root.ma_spatializer_set_max_distance;
    pub const get_max_distance = __root.ma_spatializer_get_max_distance;
    pub const set_cone = __root.ma_spatializer_set_cone;
    pub const get_cone = __root.ma_spatializer_get_cone;
    pub const set_doppler_factor = __root.ma_spatializer_set_doppler_factor;
    pub const get_doppler_factor = __root.ma_spatializer_get_doppler_factor;
    pub const set_directional_attenuation_factor = __root.ma_spatializer_set_directional_attenuation_factor;
    pub const get_directional_attenuation_factor = __root.ma_spatializer_get_directional_attenuation_factor;
    pub const set_position = __root.ma_spatializer_set_position;
    pub const get_position = __root.ma_spatializer_get_position;
    pub const set_direction = __root.ma_spatializer_set_direction;
    pub const get_direction = __root.ma_spatializer_get_direction;
    pub const set_velocity = __root.ma_spatializer_set_velocity;
    pub const get_velocity = __root.ma_spatializer_get_velocity;
    pub const get_relative_position_and_direction = __root.ma_spatializer_get_relative_position_and_direction;
};
pub extern fn ma_spatializer_get_heap_size(pConfig: [*c]const ma_spatializer_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_spatializer_init_preallocated(pConfig: [*c]const ma_spatializer_config, pHeap: ?*anyopaque, pSpatializer: [*c]ma_spatializer) ma_result;
pub extern fn ma_spatializer_init(pConfig: [*c]const ma_spatializer_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pSpatializer: [*c]ma_spatializer) ma_result;
pub extern fn ma_spatializer_uninit(pSpatializer: [*c]ma_spatializer, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_spatializer_process_pcm_frames(pSpatializer: [*c]ma_spatializer, pListener: [*c]ma_spatializer_listener, pFramesOut: ?*anyopaque, pFramesIn: ?*const anyopaque, frameCount: ma_uint64) ma_result;
pub extern fn ma_spatializer_set_master_volume(pSpatializer: [*c]ma_spatializer, volume: f32) ma_result;
pub extern fn ma_spatializer_get_master_volume(pSpatializer: [*c]const ma_spatializer, pVolume: [*c]f32) ma_result;
pub extern fn ma_spatializer_get_input_channels(pSpatializer: [*c]const ma_spatializer) ma_uint32;
pub extern fn ma_spatializer_get_output_channels(pSpatializer: [*c]const ma_spatializer) ma_uint32;
pub extern fn ma_spatializer_set_attenuation_model(pSpatializer: [*c]ma_spatializer, attenuationModel: ma_attenuation_model) void;
pub extern fn ma_spatializer_get_attenuation_model(pSpatializer: [*c]const ma_spatializer) ma_attenuation_model;
pub extern fn ma_spatializer_set_positioning(pSpatializer: [*c]ma_spatializer, positioning: ma_positioning) void;
pub extern fn ma_spatializer_get_positioning(pSpatializer: [*c]const ma_spatializer) ma_positioning;
pub extern fn ma_spatializer_set_rolloff(pSpatializer: [*c]ma_spatializer, rolloff: f32) void;
pub extern fn ma_spatializer_get_rolloff(pSpatializer: [*c]const ma_spatializer) f32;
pub extern fn ma_spatializer_set_min_gain(pSpatializer: [*c]ma_spatializer, minGain: f32) void;
pub extern fn ma_spatializer_get_min_gain(pSpatializer: [*c]const ma_spatializer) f32;
pub extern fn ma_spatializer_set_max_gain(pSpatializer: [*c]ma_spatializer, maxGain: f32) void;
pub extern fn ma_spatializer_get_max_gain(pSpatializer: [*c]const ma_spatializer) f32;
pub extern fn ma_spatializer_set_min_distance(pSpatializer: [*c]ma_spatializer, minDistance: f32) void;
pub extern fn ma_spatializer_get_min_distance(pSpatializer: [*c]const ma_spatializer) f32;
pub extern fn ma_spatializer_set_max_distance(pSpatializer: [*c]ma_spatializer, maxDistance: f32) void;
pub extern fn ma_spatializer_get_max_distance(pSpatializer: [*c]const ma_spatializer) f32;
pub extern fn ma_spatializer_set_cone(pSpatializer: [*c]ma_spatializer, innerAngleInRadians: f32, outerAngleInRadians: f32, outerGain: f32) void;
pub extern fn ma_spatializer_get_cone(pSpatializer: [*c]const ma_spatializer, pInnerAngleInRadians: [*c]f32, pOuterAngleInRadians: [*c]f32, pOuterGain: [*c]f32) void;
pub extern fn ma_spatializer_set_doppler_factor(pSpatializer: [*c]ma_spatializer, dopplerFactor: f32) void;
pub extern fn ma_spatializer_get_doppler_factor(pSpatializer: [*c]const ma_spatializer) f32;
pub extern fn ma_spatializer_set_directional_attenuation_factor(pSpatializer: [*c]ma_spatializer, directionalAttenuationFactor: f32) void;
pub extern fn ma_spatializer_get_directional_attenuation_factor(pSpatializer: [*c]const ma_spatializer) f32;
pub extern fn ma_spatializer_set_position(pSpatializer: [*c]ma_spatializer, x: f32, y: f32, z: f32) void;
pub extern fn ma_spatializer_get_position(pSpatializer: [*c]const ma_spatializer) ma_vec3f;
pub extern fn ma_spatializer_set_direction(pSpatializer: [*c]ma_spatializer, x: f32, y: f32, z: f32) void;
pub extern fn ma_spatializer_get_direction(pSpatializer: [*c]const ma_spatializer) ma_vec3f;
pub extern fn ma_spatializer_set_velocity(pSpatializer: [*c]ma_spatializer, x: f32, y: f32, z: f32) void;
pub extern fn ma_spatializer_get_velocity(pSpatializer: [*c]const ma_spatializer) ma_vec3f;
pub extern fn ma_spatializer_get_relative_position_and_direction(pSpatializer: [*c]const ma_spatializer, pListener: [*c]const ma_spatializer_listener, pRelativePos: [*c]ma_vec3f, pRelativeDir: [*c]ma_vec3f) void;
pub const ma_linear_resampler_config = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRateIn: ma_uint32 align(2) = 0,
    sampleRateOut: ma_uint32 align(2) = 0,
    lpfOrder: ma_uint32 align(2) = 0,
    lpfNyquistFactor: f64 align(2) = 0,
    pub const ma_linear_resampler_get_heap_size = __root.ma_linear_resampler_get_heap_size;
    pub const ma_linear_resampler_init_preallocated = __root.ma_linear_resampler_init_preallocated;
    pub const ma_linear_resampler_init = __root.ma_linear_resampler_init;
    pub const size = __root.ma_linear_resampler_get_heap_size;
    pub const preallocated = __root.ma_linear_resampler_init_preallocated;
    pub const init = __root.ma_linear_resampler_init;
};
pub extern fn ma_linear_resampler_config_init(format: ma_format, channels: ma_uint32, sampleRateIn: ma_uint32, sampleRateOut: ma_uint32) ma_linear_resampler_config;
const union_unnamed_54 = extern union {
    f32: [*c]f32 align(2),
    s16: [*c]ma_int16 align(2),
};
const union_unnamed_55 = extern union {
    f32: [*c]f32 align(2),
    s16: [*c]ma_int16 align(2),
};
pub const ma_linear_resampler = extern struct {
    config: ma_linear_resampler_config align(2) = @import("std").mem.zeroes(ma_linear_resampler_config),
    inAdvanceInt: ma_uint32 align(2) = 0,
    inAdvanceFrac: ma_uint32 align(2) = 0,
    inTimeInt: ma_uint32 align(2) = 0,
    inTimeFrac: ma_uint32 align(2) = 0,
    x0: union_unnamed_54 = @import("std").mem.zeroes(union_unnamed_54),
    x1: union_unnamed_55 = @import("std").mem.zeroes(union_unnamed_55),
    lpf: ma_lpf = @import("std").mem.zeroes(ma_lpf),
    _pHeap: ?*anyopaque align(2) = null,
    _ownsHeap: ma_bool32 align(2) = 0,
    pub const ma_linear_resampler_uninit = __root.ma_linear_resampler_uninit;
    pub const ma_linear_resampler_process_pcm_frames = __root.ma_linear_resampler_process_pcm_frames;
    pub const ma_linear_resampler_set_rate = __root.ma_linear_resampler_set_rate;
    pub const ma_linear_resampler_set_rate_ratio = __root.ma_linear_resampler_set_rate_ratio;
    pub const ma_linear_resampler_get_input_latency = __root.ma_linear_resampler_get_input_latency;
    pub const ma_linear_resampler_get_output_latency = __root.ma_linear_resampler_get_output_latency;
    pub const ma_linear_resampler_get_required_input_frame_count = __root.ma_linear_resampler_get_required_input_frame_count;
    pub const ma_linear_resampler_get_expected_output_frame_count = __root.ma_linear_resampler_get_expected_output_frame_count;
    pub const ma_linear_resampler_reset = __root.ma_linear_resampler_reset;
    pub const uninit = __root.ma_linear_resampler_uninit;
    pub const process_pcm_frames = __root.ma_linear_resampler_process_pcm_frames;
    pub const set_rate = __root.ma_linear_resampler_set_rate;
    pub const set_rate_ratio = __root.ma_linear_resampler_set_rate_ratio;
    pub const get_input_latency = __root.ma_linear_resampler_get_input_latency;
    pub const get_output_latency = __root.ma_linear_resampler_get_output_latency;
    pub const get_required_input_frame_count = __root.ma_linear_resampler_get_required_input_frame_count;
    pub const get_expected_output_frame_count = __root.ma_linear_resampler_get_expected_output_frame_count;
    pub const reset = __root.ma_linear_resampler_reset;
};
pub extern fn ma_linear_resampler_get_heap_size(pConfig: [*c]const ma_linear_resampler_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_linear_resampler_init_preallocated(pConfig: [*c]const ma_linear_resampler_config, pHeap: ?*anyopaque, pResampler: [*c]ma_linear_resampler) ma_result;
pub extern fn ma_linear_resampler_init(pConfig: [*c]const ma_linear_resampler_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pResampler: [*c]ma_linear_resampler) ma_result;
pub extern fn ma_linear_resampler_uninit(pResampler: [*c]ma_linear_resampler, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_linear_resampler_process_pcm_frames(pResampler: [*c]ma_linear_resampler, pFramesIn: ?*const anyopaque, pFrameCountIn: [*c]ma_uint64, pFramesOut: ?*anyopaque, pFrameCountOut: [*c]ma_uint64) ma_result;
pub extern fn ma_linear_resampler_set_rate(pResampler: [*c]ma_linear_resampler, sampleRateIn: ma_uint32, sampleRateOut: ma_uint32) ma_result;
pub extern fn ma_linear_resampler_set_rate_ratio(pResampler: [*c]ma_linear_resampler, ratioInOut: f32) ma_result;
pub extern fn ma_linear_resampler_get_input_latency(pResampler: [*c]const ma_linear_resampler) ma_uint64;
pub extern fn ma_linear_resampler_get_output_latency(pResampler: [*c]const ma_linear_resampler) ma_uint64;
pub extern fn ma_linear_resampler_get_required_input_frame_count(pResampler: [*c]const ma_linear_resampler, outputFrameCount: ma_uint64, pInputFrameCount: [*c]ma_uint64) ma_result;
pub extern fn ma_linear_resampler_get_expected_output_frame_count(pResampler: [*c]const ma_linear_resampler, inputFrameCount: ma_uint64, pOutputFrameCount: [*c]ma_uint64) ma_result;
pub extern fn ma_linear_resampler_reset(pResampler: [*c]ma_linear_resampler) ma_result;
pub const ma_resampling_backend = anyopaque;
pub const ma_resampling_backend_vtable = extern struct {
    onGetHeapSize: ?*const fn (pUserData: ?*anyopaque, pConfig: [*c]const ma_resampler_config, pHeapSizeInBytes: [*c]usize) callconv(.c) ma_result align(2) = null,
    onInit: ?*const fn (pUserData: ?*anyopaque, pConfig: [*c]const ma_resampler_config, pHeap: ?*anyopaque, ppBackend: [*c]?*ma_resampling_backend) callconv(.c) ma_result align(2) = null,
    onUninit: ?*const fn (pUserData: ?*anyopaque, pBackend: ?*ma_resampling_backend, pAllocationCallbacks: [*c]const ma_allocation_callbacks) callconv(.c) void align(2) = null,
    onProcess: ?*const fn (pUserData: ?*anyopaque, pBackend: ?*ma_resampling_backend, pFramesIn: ?*const anyopaque, pFrameCountIn: [*c]ma_uint64, pFramesOut: ?*anyopaque, pFrameCountOut: [*c]ma_uint64) callconv(.c) ma_result align(2) = null,
    onSetRate: ?*const fn (pUserData: ?*anyopaque, pBackend: ?*ma_resampling_backend, sampleRateIn: ma_uint32, sampleRateOut: ma_uint32) callconv(.c) ma_result align(2) = null,
    onGetInputLatency: ?*const fn (pUserData: ?*anyopaque, pBackend: ?*const ma_resampling_backend) callconv(.c) ma_uint64 align(2) = null,
    onGetOutputLatency: ?*const fn (pUserData: ?*anyopaque, pBackend: ?*const ma_resampling_backend) callconv(.c) ma_uint64 align(2) = null,
    onGetRequiredInputFrameCount: ?*const fn (pUserData: ?*anyopaque, pBackend: ?*const ma_resampling_backend, outputFrameCount: ma_uint64, pInputFrameCount: [*c]ma_uint64) callconv(.c) ma_result align(2) = null,
    onGetExpectedOutputFrameCount: ?*const fn (pUserData: ?*anyopaque, pBackend: ?*const ma_resampling_backend, inputFrameCount: ma_uint64, pOutputFrameCount: [*c]ma_uint64) callconv(.c) ma_result align(2) = null,
    onReset: ?*const fn (pUserData: ?*anyopaque, pBackend: ?*ma_resampling_backend) callconv(.c) ma_result align(2) = null,
};
pub const ma_resample_algorithm_linear: c_int = 0;
pub const ma_resample_algorithm_custom: c_int = 1;
pub const ma_resample_algorithm = c_uint;
pub extern fn ma_resampler_config_init(format: ma_format, channels: ma_uint32, sampleRateIn: ma_uint32, sampleRateOut: ma_uint32, algorithm: ma_resample_algorithm) ma_resampler_config;
const union_unnamed_56 = extern union {
    linear: ma_linear_resampler,
};
pub const ma_resampler = extern struct {
    pBackend: ?*ma_resampling_backend align(2) = null,
    pBackendVTable: [*c]ma_resampling_backend_vtable align(2) = null,
    pBackendUserData: ?*anyopaque align(2) = null,
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRateIn: ma_uint32 align(2) = 0,
    sampleRateOut: ma_uint32 align(2) = 0,
    state: union_unnamed_56 = @import("std").mem.zeroes(union_unnamed_56),
    _pHeap: ?*anyopaque align(2) = null,
    _ownsHeap: ma_bool32 align(2) = 0,
    pub const ma_resampler_uninit = __root.ma_resampler_uninit;
    pub const ma_resampler_process_pcm_frames = __root.ma_resampler_process_pcm_frames;
    pub const ma_resampler_set_rate = __root.ma_resampler_set_rate;
    pub const ma_resampler_set_rate_ratio = __root.ma_resampler_set_rate_ratio;
    pub const ma_resampler_get_input_latency = __root.ma_resampler_get_input_latency;
    pub const ma_resampler_get_output_latency = __root.ma_resampler_get_output_latency;
    pub const ma_resampler_get_required_input_frame_count = __root.ma_resampler_get_required_input_frame_count;
    pub const ma_resampler_get_expected_output_frame_count = __root.ma_resampler_get_expected_output_frame_count;
    pub const ma_resampler_reset = __root.ma_resampler_reset;
    pub const uninit = __root.ma_resampler_uninit;
    pub const process_pcm_frames = __root.ma_resampler_process_pcm_frames;
    pub const set_rate = __root.ma_resampler_set_rate;
    pub const set_rate_ratio = __root.ma_resampler_set_rate_ratio;
    pub const get_input_latency = __root.ma_resampler_get_input_latency;
    pub const get_output_latency = __root.ma_resampler_get_output_latency;
    pub const get_required_input_frame_count = __root.ma_resampler_get_required_input_frame_count;
    pub const get_expected_output_frame_count = __root.ma_resampler_get_expected_output_frame_count;
    pub const reset = __root.ma_resampler_reset;
};
pub extern fn ma_resampler_get_heap_size(pConfig: [*c]const ma_resampler_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_resampler_init_preallocated(pConfig: [*c]const ma_resampler_config, pHeap: ?*anyopaque, pResampler: [*c]ma_resampler) ma_result;
pub extern fn ma_resampler_init(pConfig: [*c]const ma_resampler_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pResampler: [*c]ma_resampler) ma_result;
pub extern fn ma_resampler_uninit(pResampler: [*c]ma_resampler, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_resampler_process_pcm_frames(pResampler: [*c]ma_resampler, pFramesIn: ?*const anyopaque, pFrameCountIn: [*c]ma_uint64, pFramesOut: ?*anyopaque, pFrameCountOut: [*c]ma_uint64) ma_result;
pub extern fn ma_resampler_set_rate(pResampler: [*c]ma_resampler, sampleRateIn: ma_uint32, sampleRateOut: ma_uint32) ma_result;
pub extern fn ma_resampler_set_rate_ratio(pResampler: [*c]ma_resampler, ratio: f32) ma_result;
pub extern fn ma_resampler_get_input_latency(pResampler: [*c]const ma_resampler) ma_uint64;
pub extern fn ma_resampler_get_output_latency(pResampler: [*c]const ma_resampler) ma_uint64;
pub extern fn ma_resampler_get_required_input_frame_count(pResampler: [*c]const ma_resampler, outputFrameCount: ma_uint64, pInputFrameCount: [*c]ma_uint64) ma_result;
pub extern fn ma_resampler_get_expected_output_frame_count(pResampler: [*c]const ma_resampler, inputFrameCount: ma_uint64, pOutputFrameCount: [*c]ma_uint64) ma_result;
pub extern fn ma_resampler_reset(pResampler: [*c]ma_resampler) ma_result;
pub const ma_channel_conversion_path_unknown: c_int = 0;
pub const ma_channel_conversion_path_passthrough: c_int = 1;
pub const ma_channel_conversion_path_mono_out: c_int = 2;
pub const ma_channel_conversion_path_mono_in: c_int = 3;
pub const ma_channel_conversion_path_shuffle: c_int = 4;
pub const ma_channel_conversion_path_weights: c_int = 5;
pub const ma_channel_conversion_path = c_uint;
pub const ma_mono_expansion_mode_duplicate: c_int = 0;
pub const ma_mono_expansion_mode_average: c_int = 1;
pub const ma_mono_expansion_mode_stereo_only: c_int = 2;
pub const ma_mono_expansion_mode_default: c_int = 0;
pub const ma_mono_expansion_mode = c_uint;
pub const ma_channel_converter_config = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channelsIn: ma_uint32 align(2) = 0,
    channelsOut: ma_uint32 align(2) = 0,
    pChannelMapIn: [*c]const ma_channel align(2) = null,
    pChannelMapOut: [*c]const ma_channel align(2) = null,
    mixingMode: ma_channel_mix_mode align(2) = @import("std").mem.zeroes(ma_channel_mix_mode),
    calculateLFEFromSpatialChannels: ma_bool32 align(2) = 0,
    ppWeights: [*c][*c]f32 align(2) = null,
    pub const ma_channel_converter_get_heap_size = __root.ma_channel_converter_get_heap_size;
    pub const ma_channel_converter_init_preallocated = __root.ma_channel_converter_init_preallocated;
    pub const ma_channel_converter_init = __root.ma_channel_converter_init;
    pub const size = __root.ma_channel_converter_get_heap_size;
    pub const preallocated = __root.ma_channel_converter_init_preallocated;
    pub const init = __root.ma_channel_converter_init;
};
pub extern fn ma_channel_converter_config_init(format: ma_format, channelsIn: ma_uint32, pChannelMapIn: [*c]const ma_channel, channelsOut: ma_uint32, pChannelMapOut: [*c]const ma_channel, mixingMode: ma_channel_mix_mode) ma_channel_converter_config;
const union_unnamed_57 = extern union {
    f32: [*c][*c]f32 align(2),
    s16: [*c][*c]ma_int32 align(2),
};
pub const ma_channel_converter = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channelsIn: ma_uint32 align(2) = 0,
    channelsOut: ma_uint32 align(2) = 0,
    mixingMode: ma_channel_mix_mode align(2) = @import("std").mem.zeroes(ma_channel_mix_mode),
    conversionPath: ma_channel_conversion_path align(2) = @import("std").mem.zeroes(ma_channel_conversion_path),
    pChannelMapIn: [*c]ma_channel align(2) = null,
    pChannelMapOut: [*c]ma_channel align(2) = null,
    pShuffleTable: [*c]ma_uint8 align(2) = null,
    weights: union_unnamed_57 = @import("std").mem.zeroes(union_unnamed_57),
    _pHeap: ?*anyopaque align(2) = null,
    _ownsHeap: ma_bool32 align(2) = 0,
    pub const ma_channel_converter_uninit = __root.ma_channel_converter_uninit;
    pub const ma_channel_converter_process_pcm_frames = __root.ma_channel_converter_process_pcm_frames;
    pub const ma_channel_converter_get_input_channel_map = __root.ma_channel_converter_get_input_channel_map;
    pub const ma_channel_converter_get_output_channel_map = __root.ma_channel_converter_get_output_channel_map;
    pub const uninit = __root.ma_channel_converter_uninit;
    pub const process_pcm_frames = __root.ma_channel_converter_process_pcm_frames;
    pub const get_input_channel_map = __root.ma_channel_converter_get_input_channel_map;
    pub const get_output_channel_map = __root.ma_channel_converter_get_output_channel_map;
};
pub extern fn ma_channel_converter_get_heap_size(pConfig: [*c]const ma_channel_converter_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_channel_converter_init_preallocated(pConfig: [*c]const ma_channel_converter_config, pHeap: ?*anyopaque, pConverter: [*c]ma_channel_converter) ma_result;
pub extern fn ma_channel_converter_init(pConfig: [*c]const ma_channel_converter_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pConverter: [*c]ma_channel_converter) ma_result;
pub extern fn ma_channel_converter_uninit(pConverter: [*c]ma_channel_converter, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_channel_converter_process_pcm_frames(pConverter: [*c]ma_channel_converter, pFramesOut: ?*anyopaque, pFramesIn: ?*const anyopaque, frameCount: ma_uint64) ma_result;
pub extern fn ma_channel_converter_get_input_channel_map(pConverter: [*c]const ma_channel_converter, pChannelMap: [*c]ma_channel, channelMapCap: usize) ma_result;
pub extern fn ma_channel_converter_get_output_channel_map(pConverter: [*c]const ma_channel_converter, pChannelMap: [*c]ma_channel, channelMapCap: usize) ma_result;
pub const ma_data_converter_config = extern struct {
    formatIn: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    formatOut: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channelsIn: ma_uint32 align(2) = 0,
    channelsOut: ma_uint32 align(2) = 0,
    sampleRateIn: ma_uint32 align(2) = 0,
    sampleRateOut: ma_uint32 align(2) = 0,
    pChannelMapIn: [*c]ma_channel align(2) = null,
    pChannelMapOut: [*c]ma_channel align(2) = null,
    ditherMode: ma_dither_mode align(2) = @import("std").mem.zeroes(ma_dither_mode),
    channelMixMode: ma_channel_mix_mode align(2) = @import("std").mem.zeroes(ma_channel_mix_mode),
    calculateLFEFromSpatialChannels: ma_bool32 align(2) = 0,
    ppChannelWeights: [*c][*c]f32 align(2) = null,
    allowDynamicSampleRate: ma_bool32 align(2) = 0,
    resampling: ma_resampler_config = @import("std").mem.zeroes(ma_resampler_config),
    pub const ma_data_converter_get_heap_size = __root.ma_data_converter_get_heap_size;
    pub const ma_data_converter_init_preallocated = __root.ma_data_converter_init_preallocated;
    pub const ma_data_converter_init = __root.ma_data_converter_init;
    pub const size = __root.ma_data_converter_get_heap_size;
    pub const preallocated = __root.ma_data_converter_init_preallocated;
    pub const init = __root.ma_data_converter_init;
};
pub extern fn ma_data_converter_config_init_default() ma_data_converter_config;
pub extern fn ma_data_converter_config_init(formatIn: ma_format, formatOut: ma_format, channelsIn: ma_uint32, channelsOut: ma_uint32, sampleRateIn: ma_uint32, sampleRateOut: ma_uint32) ma_data_converter_config;
pub const ma_data_converter_execution_path_passthrough: c_int = 0;
pub const ma_data_converter_execution_path_format_only: c_int = 1;
pub const ma_data_converter_execution_path_channels_only: c_int = 2;
pub const ma_data_converter_execution_path_resample_only: c_int = 3;
pub const ma_data_converter_execution_path_resample_first: c_int = 4;
pub const ma_data_converter_execution_path_channels_first: c_int = 5;
pub const ma_data_converter_execution_path = c_uint;
pub const ma_data_converter = extern struct {
    formatIn: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    formatOut: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channelsIn: ma_uint32 align(2) = 0,
    channelsOut: ma_uint32 align(2) = 0,
    sampleRateIn: ma_uint32 align(2) = 0,
    sampleRateOut: ma_uint32 align(2) = 0,
    ditherMode: ma_dither_mode align(2) = @import("std").mem.zeroes(ma_dither_mode),
    executionPath: ma_data_converter_execution_path align(2) = @import("std").mem.zeroes(ma_data_converter_execution_path),
    channelConverter: ma_channel_converter = @import("std").mem.zeroes(ma_channel_converter),
    resampler: ma_resampler = @import("std").mem.zeroes(ma_resampler),
    hasPreFormatConversion: ma_bool8 = 0,
    hasPostFormatConversion: ma_bool8 = 0,
    hasChannelConverter: ma_bool8 = 0,
    hasResampler: ma_bool8 = 0,
    isPassthrough: ma_bool8 = 0,
    _ownsHeap: ma_bool8 = 0,
    _pHeap: ?*anyopaque align(2) = null,
    pub const ma_data_converter_uninit = __root.ma_data_converter_uninit;
    pub const ma_data_converter_process_pcm_frames = __root.ma_data_converter_process_pcm_frames;
    pub const ma_data_converter_set_rate = __root.ma_data_converter_set_rate;
    pub const ma_data_converter_set_rate_ratio = __root.ma_data_converter_set_rate_ratio;
    pub const ma_data_converter_get_input_latency = __root.ma_data_converter_get_input_latency;
    pub const ma_data_converter_get_output_latency = __root.ma_data_converter_get_output_latency;
    pub const ma_data_converter_get_required_input_frame_count = __root.ma_data_converter_get_required_input_frame_count;
    pub const ma_data_converter_get_expected_output_frame_count = __root.ma_data_converter_get_expected_output_frame_count;
    pub const ma_data_converter_get_input_channel_map = __root.ma_data_converter_get_input_channel_map;
    pub const ma_data_converter_get_output_channel_map = __root.ma_data_converter_get_output_channel_map;
    pub const ma_data_converter_reset = __root.ma_data_converter_reset;
    pub const uninit = __root.ma_data_converter_uninit;
    pub const process_pcm_frames = __root.ma_data_converter_process_pcm_frames;
    pub const set_rate = __root.ma_data_converter_set_rate;
    pub const set_rate_ratio = __root.ma_data_converter_set_rate_ratio;
    pub const get_input_latency = __root.ma_data_converter_get_input_latency;
    pub const get_output_latency = __root.ma_data_converter_get_output_latency;
    pub const get_required_input_frame_count = __root.ma_data_converter_get_required_input_frame_count;
    pub const get_expected_output_frame_count = __root.ma_data_converter_get_expected_output_frame_count;
    pub const get_input_channel_map = __root.ma_data_converter_get_input_channel_map;
    pub const get_output_channel_map = __root.ma_data_converter_get_output_channel_map;
    pub const reset = __root.ma_data_converter_reset;
};
pub extern fn ma_data_converter_get_heap_size(pConfig: [*c]const ma_data_converter_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_data_converter_init_preallocated(pConfig: [*c]const ma_data_converter_config, pHeap: ?*anyopaque, pConverter: [*c]ma_data_converter) ma_result;
pub extern fn ma_data_converter_init(pConfig: [*c]const ma_data_converter_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pConverter: [*c]ma_data_converter) ma_result;
pub extern fn ma_data_converter_uninit(pConverter: [*c]ma_data_converter, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_data_converter_process_pcm_frames(pConverter: [*c]ma_data_converter, pFramesIn: ?*const anyopaque, pFrameCountIn: [*c]ma_uint64, pFramesOut: ?*anyopaque, pFrameCountOut: [*c]ma_uint64) ma_result;
pub extern fn ma_data_converter_set_rate(pConverter: [*c]ma_data_converter, sampleRateIn: ma_uint32, sampleRateOut: ma_uint32) ma_result;
pub extern fn ma_data_converter_set_rate_ratio(pConverter: [*c]ma_data_converter, ratioInOut: f32) ma_result;
pub extern fn ma_data_converter_get_input_latency(pConverter: [*c]const ma_data_converter) ma_uint64;
pub extern fn ma_data_converter_get_output_latency(pConverter: [*c]const ma_data_converter) ma_uint64;
pub extern fn ma_data_converter_get_required_input_frame_count(pConverter: [*c]const ma_data_converter, outputFrameCount: ma_uint64, pInputFrameCount: [*c]ma_uint64) ma_result;
pub extern fn ma_data_converter_get_expected_output_frame_count(pConverter: [*c]const ma_data_converter, inputFrameCount: ma_uint64, pOutputFrameCount: [*c]ma_uint64) ma_result;
pub extern fn ma_data_converter_get_input_channel_map(pConverter: [*c]const ma_data_converter, pChannelMap: [*c]ma_channel, channelMapCap: usize) ma_result;
pub extern fn ma_data_converter_get_output_channel_map(pConverter: [*c]const ma_data_converter, pChannelMap: [*c]ma_channel, channelMapCap: usize) ma_result;
pub extern fn ma_data_converter_reset(pConverter: [*c]ma_data_converter) ma_result;
pub extern fn ma_pcm_u8_to_s16(pOut: ?*anyopaque, pIn: ?*const anyopaque, count: ma_uint64, ditherMode: ma_dither_mode) void;
pub extern fn ma_pcm_u8_to_s24(pOut: ?*anyopaque, pIn: ?*const anyopaque, count: ma_uint64, ditherMode: ma_dither_mode) void;
pub extern fn ma_pcm_u8_to_s32(pOut: ?*anyopaque, pIn: ?*const anyopaque, count: ma_uint64, ditherMode: ma_dither_mode) void;
pub extern fn ma_pcm_u8_to_f32(pOut: ?*anyopaque, pIn: ?*const anyopaque, count: ma_uint64, ditherMode: ma_dither_mode) void;
pub extern fn ma_pcm_s16_to_u8(pOut: ?*anyopaque, pIn: ?*const anyopaque, count: ma_uint64, ditherMode: ma_dither_mode) void;
pub extern fn ma_pcm_s16_to_s24(pOut: ?*anyopaque, pIn: ?*const anyopaque, count: ma_uint64, ditherMode: ma_dither_mode) void;
pub extern fn ma_pcm_s16_to_s32(pOut: ?*anyopaque, pIn: ?*const anyopaque, count: ma_uint64, ditherMode: ma_dither_mode) void;
pub extern fn ma_pcm_s16_to_f32(pOut: ?*anyopaque, pIn: ?*const anyopaque, count: ma_uint64, ditherMode: ma_dither_mode) void;
pub extern fn ma_pcm_s24_to_u8(pOut: ?*anyopaque, pIn: ?*const anyopaque, count: ma_uint64, ditherMode: ma_dither_mode) void;
pub extern fn ma_pcm_s24_to_s16(pOut: ?*anyopaque, pIn: ?*const anyopaque, count: ma_uint64, ditherMode: ma_dither_mode) void;
pub extern fn ma_pcm_s24_to_s32(pOut: ?*anyopaque, pIn: ?*const anyopaque, count: ma_uint64, ditherMode: ma_dither_mode) void;
pub extern fn ma_pcm_s24_to_f32(pOut: ?*anyopaque, pIn: ?*const anyopaque, count: ma_uint64, ditherMode: ma_dither_mode) void;
pub extern fn ma_pcm_s32_to_u8(pOut: ?*anyopaque, pIn: ?*const anyopaque, count: ma_uint64, ditherMode: ma_dither_mode) void;
pub extern fn ma_pcm_s32_to_s16(pOut: ?*anyopaque, pIn: ?*const anyopaque, count: ma_uint64, ditherMode: ma_dither_mode) void;
pub extern fn ma_pcm_s32_to_s24(pOut: ?*anyopaque, pIn: ?*const anyopaque, count: ma_uint64, ditherMode: ma_dither_mode) void;
pub extern fn ma_pcm_s32_to_f32(pOut: ?*anyopaque, pIn: ?*const anyopaque, count: ma_uint64, ditherMode: ma_dither_mode) void;
pub extern fn ma_pcm_f32_to_u8(pOut: ?*anyopaque, pIn: ?*const anyopaque, count: ma_uint64, ditherMode: ma_dither_mode) void;
pub extern fn ma_pcm_f32_to_s16(pOut: ?*anyopaque, pIn: ?*const anyopaque, count: ma_uint64, ditherMode: ma_dither_mode) void;
pub extern fn ma_pcm_f32_to_s24(pOut: ?*anyopaque, pIn: ?*const anyopaque, count: ma_uint64, ditherMode: ma_dither_mode) void;
pub extern fn ma_pcm_f32_to_s32(pOut: ?*anyopaque, pIn: ?*const anyopaque, count: ma_uint64, ditherMode: ma_dither_mode) void;
pub extern fn ma_pcm_convert(pOut: ?*anyopaque, formatOut: ma_format, pIn: ?*const anyopaque, formatIn: ma_format, sampleCount: ma_uint64, ditherMode: ma_dither_mode) void;
pub extern fn ma_convert_pcm_frames_format(pOut: ?*anyopaque, formatOut: ma_format, pIn: ?*const anyopaque, formatIn: ma_format, frameCount: ma_uint64, channels: ma_uint32, ditherMode: ma_dither_mode) void;
pub extern fn ma_deinterleave_pcm_frames(format: ma_format, channels: ma_uint32, frameCount: ma_uint64, pInterleavedPCMFrames: ?*const anyopaque, ppDeinterleavedPCMFrames: [*c]?*anyopaque) void;
pub extern fn ma_interleave_pcm_frames(format: ma_format, channels: ma_uint32, frameCount: ma_uint64, ppDeinterleavedPCMFrames: [*c]?*const anyopaque, pInterleavedPCMFrames: ?*anyopaque) void;
pub extern fn ma_channel_map_get_channel(pChannelMap: [*c]const ma_channel, channelCount: ma_uint32, channelIndex: ma_uint32) ma_channel;
pub extern fn ma_channel_map_init_blank(pChannelMap: [*c]ma_channel, channels: ma_uint32) void;
pub extern fn ma_channel_map_init_standard(standardChannelMap: ma_standard_channel_map, pChannelMap: [*c]ma_channel, channelMapCap: usize, channels: ma_uint32) void;
pub extern fn ma_channel_map_copy(pOut: [*c]ma_channel, pIn: [*c]const ma_channel, channels: ma_uint32) void;
pub extern fn ma_channel_map_copy_or_default(pOut: [*c]ma_channel, channelMapCapOut: usize, pIn: [*c]const ma_channel, channels: ma_uint32) void;
pub extern fn ma_channel_map_is_valid(pChannelMap: [*c]const ma_channel, channels: ma_uint32) ma_bool32;
pub extern fn ma_channel_map_is_equal(pChannelMapA: [*c]const ma_channel, pChannelMapB: [*c]const ma_channel, channels: ma_uint32) ma_bool32;
pub extern fn ma_channel_map_is_blank(pChannelMap: [*c]const ma_channel, channels: ma_uint32) ma_bool32;
pub extern fn ma_channel_map_contains_channel_position(channels: ma_uint32, pChannelMap: [*c]const ma_channel, channelPosition: ma_channel) ma_bool32;
pub extern fn ma_channel_map_find_channel_position(channels: ma_uint32, pChannelMap: [*c]const ma_channel, channelPosition: ma_channel, pChannelIndex: [*c]ma_uint32) ma_bool32;
pub extern fn ma_channel_map_to_string(pChannelMap: [*c]const ma_channel, channels: ma_uint32, pBufferOut: [*c]u8, bufferCap: usize) usize;
pub extern fn ma_channel_position_to_string(channel: ma_channel) [*c]const u8;
pub extern fn ma_convert_frames(pOut: ?*anyopaque, frameCountOut: ma_uint64, formatOut: ma_format, channelsOut: ma_uint32, sampleRateOut: ma_uint32, pIn: ?*const anyopaque, frameCountIn: ma_uint64, formatIn: ma_format, channelsIn: ma_uint32, sampleRateIn: ma_uint32) ma_uint64;
pub extern fn ma_convert_frames_ex(pOut: ?*anyopaque, frameCountOut: ma_uint64, pIn: ?*const anyopaque, frameCountIn: ma_uint64, pConfig: [*c]const ma_data_converter_config) ma_uint64;
pub const ma_data_source = anyopaque;
pub const ma_data_source_vtable = extern struct {
    onRead: ?*const fn (pDataSource: ?*ma_data_source, pFramesOut: ?*anyopaque, frameCount: ma_uint64, pFramesRead: [*c]ma_uint64) callconv(.c) ma_result align(2) = null,
    onSeek: ?*const fn (pDataSource: ?*ma_data_source, frameIndex: ma_uint64) callconv(.c) ma_result align(2) = null,
    onGetDataFormat: ?*const fn (pDataSource: ?*ma_data_source, pFormat: [*c]ma_format, pChannels: [*c]ma_uint32, pSampleRate: [*c]ma_uint32, pChannelMap: [*c]ma_channel, channelMapCap: usize) callconv(.c) ma_result align(2) = null,
    onGetCursor: ?*const fn (pDataSource: ?*ma_data_source, pCursor: [*c]ma_uint64) callconv(.c) ma_result align(2) = null,
    onGetLength: ?*const fn (pDataSource: ?*ma_data_source, pLength: [*c]ma_uint64) callconv(.c) ma_result align(2) = null,
    onSetLooping: ?*const fn (pDataSource: ?*ma_data_source, isLooping: ma_bool32) callconv(.c) ma_result align(2) = null,
    flags: ma_uint32 align(2) = 0,
};
pub const ma_data_source_get_next_proc = ?*const fn (pDataSource: ?*ma_data_source) callconv(.c) ?*ma_data_source;
pub const ma_data_source_config = extern struct {
    vtable: [*c]const ma_data_source_vtable align(2) = null,
    pub const ma_data_source_init = __root.ma_data_source_init;
    pub const init = __root.ma_data_source_init;
};
pub extern fn ma_data_source_config_init() ma_data_source_config;
pub const ma_data_source_base = extern struct {
    vtable: [*c]const ma_data_source_vtable align(2) = null,
    rangeBegInFrames: ma_uint64 align(2) = 0,
    rangeEndInFrames: ma_uint64 align(2) = 0,
    loopBegInFrames: ma_uint64 align(2) = 0,
    loopEndInFrames: ma_uint64 align(2) = 0,
    pCurrent: ?*ma_data_source align(2) = null,
    pNext: ?*ma_data_source align(2) = null,
    onGetNext: ma_data_source_get_next_proc align(2) = null,
    isLooping: ma_bool32 align(2) = 0,
};
pub extern fn ma_data_source_init(pConfig: [*c]const ma_data_source_config, pDataSource: ?*ma_data_source) ma_result;
pub extern fn ma_data_source_uninit(pDataSource: ?*ma_data_source) void;
pub extern fn ma_data_source_read_pcm_frames(pDataSource: ?*ma_data_source, pFramesOut: ?*anyopaque, frameCount: ma_uint64, pFramesRead: [*c]ma_uint64) ma_result;
pub extern fn ma_data_source_seek_pcm_frames(pDataSource: ?*ma_data_source, frameCount: ma_uint64, pFramesSeeked: [*c]ma_uint64) ma_result;
pub extern fn ma_data_source_seek_to_pcm_frame(pDataSource: ?*ma_data_source, frameIndex: ma_uint64) ma_result;
pub extern fn ma_data_source_seek_seconds(pDataSource: ?*ma_data_source, secondCount: f32, pSecondsSeeked: [*c]f32) ma_result;
pub extern fn ma_data_source_seek_to_second(pDataSource: ?*ma_data_source, seekPointInSeconds: f32) ma_result;
pub extern fn ma_data_source_get_data_format(pDataSource: ?*ma_data_source, pFormat: [*c]ma_format, pChannels: [*c]ma_uint32, pSampleRate: [*c]ma_uint32, pChannelMap: [*c]ma_channel, channelMapCap: usize) ma_result;
pub extern fn ma_data_source_get_cursor_in_pcm_frames(pDataSource: ?*ma_data_source, pCursor: [*c]ma_uint64) ma_result;
pub extern fn ma_data_source_get_length_in_pcm_frames(pDataSource: ?*ma_data_source, pLength: [*c]ma_uint64) ma_result;
pub extern fn ma_data_source_get_cursor_in_seconds(pDataSource: ?*ma_data_source, pCursor: [*c]f32) ma_result;
pub extern fn ma_data_source_get_length_in_seconds(pDataSource: ?*ma_data_source, pLength: [*c]f32) ma_result;
pub extern fn ma_data_source_set_looping(pDataSource: ?*ma_data_source, isLooping: ma_bool32) ma_result;
pub extern fn ma_data_source_is_looping(pDataSource: ?*const ma_data_source) ma_bool32;
pub extern fn ma_data_source_set_range_in_pcm_frames(pDataSource: ?*ma_data_source, rangeBegInFrames: ma_uint64, rangeEndInFrames: ma_uint64) ma_result;
pub extern fn ma_data_source_get_range_in_pcm_frames(pDataSource: ?*const ma_data_source, pRangeBegInFrames: [*c]ma_uint64, pRangeEndInFrames: [*c]ma_uint64) void;
pub extern fn ma_data_source_set_loop_point_in_pcm_frames(pDataSource: ?*ma_data_source, loopBegInFrames: ma_uint64, loopEndInFrames: ma_uint64) ma_result;
pub extern fn ma_data_source_get_loop_point_in_pcm_frames(pDataSource: ?*const ma_data_source, pLoopBegInFrames: [*c]ma_uint64, pLoopEndInFrames: [*c]ma_uint64) void;
pub extern fn ma_data_source_set_current(pDataSource: ?*ma_data_source, pCurrentDataSource: ?*ma_data_source) ma_result;
pub extern fn ma_data_source_get_current(pDataSource: ?*const ma_data_source) ?*ma_data_source;
pub extern fn ma_data_source_set_next(pDataSource: ?*ma_data_source, pNextDataSource: ?*ma_data_source) ma_result;
pub extern fn ma_data_source_get_next(pDataSource: ?*const ma_data_source) ?*ma_data_source;
pub extern fn ma_data_source_set_next_callback(pDataSource: ?*ma_data_source, onGetNext: ma_data_source_get_next_proc) ma_result;
pub extern fn ma_data_source_get_next_callback(pDataSource: ?*const ma_data_source) ma_data_source_get_next_proc;
pub const ma_audio_buffer_ref = extern struct {
    ds: ma_data_source_base align(2) = @import("std").mem.zeroes(ma_data_source_base),
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    cursor: ma_uint64 align(2) = 0,
    sizeInFrames: ma_uint64 align(2) = 0,
    pData: ?*const anyopaque align(2) = null,
    pub const ma_audio_buffer_ref_uninit = __root.ma_audio_buffer_ref_uninit;
    pub const ma_audio_buffer_ref_set_data = __root.ma_audio_buffer_ref_set_data;
    pub const ma_audio_buffer_ref_read_pcm_frames = __root.ma_audio_buffer_ref_read_pcm_frames;
    pub const ma_audio_buffer_ref_seek_to_pcm_frame = __root.ma_audio_buffer_ref_seek_to_pcm_frame;
    pub const ma_audio_buffer_ref_map = __root.ma_audio_buffer_ref_map;
    pub const ma_audio_buffer_ref_unmap = __root.ma_audio_buffer_ref_unmap;
    pub const ma_audio_buffer_ref_at_end = __root.ma_audio_buffer_ref_at_end;
    pub const ma_audio_buffer_ref_get_cursor_in_pcm_frames = __root.ma_audio_buffer_ref_get_cursor_in_pcm_frames;
    pub const ma_audio_buffer_ref_get_length_in_pcm_frames = __root.ma_audio_buffer_ref_get_length_in_pcm_frames;
    pub const ma_audio_buffer_ref_get_available_frames = __root.ma_audio_buffer_ref_get_available_frames;
    pub const uninit = __root.ma_audio_buffer_ref_uninit;
    pub const set_data = __root.ma_audio_buffer_ref_set_data;
    pub const read_pcm_frames = __root.ma_audio_buffer_ref_read_pcm_frames;
    pub const seek_to_pcm_frame = __root.ma_audio_buffer_ref_seek_to_pcm_frame;
    pub const map = __root.ma_audio_buffer_ref_map;
    pub const unmap = __root.ma_audio_buffer_ref_unmap;
    pub const at_end = __root.ma_audio_buffer_ref_at_end;
    pub const get_cursor_in_pcm_frames = __root.ma_audio_buffer_ref_get_cursor_in_pcm_frames;
    pub const get_length_in_pcm_frames = __root.ma_audio_buffer_ref_get_length_in_pcm_frames;
    pub const get_available_frames = __root.ma_audio_buffer_ref_get_available_frames;
};
pub extern fn ma_audio_buffer_ref_init(format: ma_format, channels: ma_uint32, pData: ?*const anyopaque, sizeInFrames: ma_uint64, pAudioBufferRef: [*c]ma_audio_buffer_ref) ma_result;
pub extern fn ma_audio_buffer_ref_uninit(pAudioBufferRef: [*c]ma_audio_buffer_ref) void;
pub extern fn ma_audio_buffer_ref_set_data(pAudioBufferRef: [*c]ma_audio_buffer_ref, pData: ?*const anyopaque, sizeInFrames: ma_uint64) ma_result;
pub extern fn ma_audio_buffer_ref_read_pcm_frames(pAudioBufferRef: [*c]ma_audio_buffer_ref, pFramesOut: ?*anyopaque, frameCount: ma_uint64, loop: ma_bool32) ma_uint64;
pub extern fn ma_audio_buffer_ref_seek_to_pcm_frame(pAudioBufferRef: [*c]ma_audio_buffer_ref, frameIndex: ma_uint64) ma_result;
pub extern fn ma_audio_buffer_ref_map(pAudioBufferRef: [*c]ma_audio_buffer_ref, ppFramesOut: [*c]?*anyopaque, pFrameCount: [*c]ma_uint64) ma_result;
pub extern fn ma_audio_buffer_ref_unmap(pAudioBufferRef: [*c]ma_audio_buffer_ref, frameCount: ma_uint64) ma_result;
pub extern fn ma_audio_buffer_ref_at_end(pAudioBufferRef: [*c]const ma_audio_buffer_ref) ma_bool32;
pub extern fn ma_audio_buffer_ref_get_cursor_in_pcm_frames(pAudioBufferRef: [*c]const ma_audio_buffer_ref, pCursor: [*c]ma_uint64) ma_result;
pub extern fn ma_audio_buffer_ref_get_length_in_pcm_frames(pAudioBufferRef: [*c]const ma_audio_buffer_ref, pLength: [*c]ma_uint64) ma_result;
pub extern fn ma_audio_buffer_ref_get_available_frames(pAudioBufferRef: [*c]const ma_audio_buffer_ref, pAvailableFrames: [*c]ma_uint64) ma_result;
pub const ma_audio_buffer_config = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    sizeInFrames: ma_uint64 align(2) = 0,
    pData: ?*const anyopaque align(2) = null,
    allocationCallbacks: ma_allocation_callbacks = @import("std").mem.zeroes(ma_allocation_callbacks),
    pub const ma_audio_buffer_init = __root.ma_audio_buffer_init;
    pub const ma_audio_buffer_init_copy = __root.ma_audio_buffer_init_copy;
    pub const ma_audio_buffer_alloc_and_init = __root.ma_audio_buffer_alloc_and_init;
    pub const init = __root.ma_audio_buffer_init;
    pub const copy = __root.ma_audio_buffer_init_copy;
};
pub extern fn ma_audio_buffer_config_init(format: ma_format, channels: ma_uint32, sizeInFrames: ma_uint64, pData: ?*const anyopaque, pAllocationCallbacks: [*c]const ma_allocation_callbacks) ma_audio_buffer_config;
pub const ma_audio_buffer = extern struct {
    ref: ma_audio_buffer_ref align(2) = @import("std").mem.zeroes(ma_audio_buffer_ref),
    allocationCallbacks: ma_allocation_callbacks = @import("std").mem.zeroes(ma_allocation_callbacks),
    ownsData: ma_bool32 align(2) = 0,
    _pExtraData: [1]ma_uint8 = @import("std").mem.zeroes([1]ma_uint8),
    pub const ma_audio_buffer_uninit = __root.ma_audio_buffer_uninit;
    pub const ma_audio_buffer_uninit_and_free = __root.ma_audio_buffer_uninit_and_free;
    pub const ma_audio_buffer_read_pcm_frames = __root.ma_audio_buffer_read_pcm_frames;
    pub const ma_audio_buffer_seek_to_pcm_frame = __root.ma_audio_buffer_seek_to_pcm_frame;
    pub const ma_audio_buffer_map = __root.ma_audio_buffer_map;
    pub const ma_audio_buffer_unmap = __root.ma_audio_buffer_unmap;
    pub const ma_audio_buffer_at_end = __root.ma_audio_buffer_at_end;
    pub const ma_audio_buffer_get_cursor_in_pcm_frames = __root.ma_audio_buffer_get_cursor_in_pcm_frames;
    pub const ma_audio_buffer_get_length_in_pcm_frames = __root.ma_audio_buffer_get_length_in_pcm_frames;
    pub const ma_audio_buffer_get_available_frames = __root.ma_audio_buffer_get_available_frames;
    pub const uninit = __root.ma_audio_buffer_uninit;
    pub const uninit_and_free = __root.ma_audio_buffer_uninit_and_free;
    pub const read_pcm_frames = __root.ma_audio_buffer_read_pcm_frames;
    pub const seek_to_pcm_frame = __root.ma_audio_buffer_seek_to_pcm_frame;
    pub const map = __root.ma_audio_buffer_map;
    pub const unmap = __root.ma_audio_buffer_unmap;
    pub const at_end = __root.ma_audio_buffer_at_end;
    pub const get_cursor_in_pcm_frames = __root.ma_audio_buffer_get_cursor_in_pcm_frames;
    pub const get_length_in_pcm_frames = __root.ma_audio_buffer_get_length_in_pcm_frames;
    pub const get_available_frames = __root.ma_audio_buffer_get_available_frames;
};
pub extern fn ma_audio_buffer_init(pConfig: [*c]const ma_audio_buffer_config, pAudioBuffer: [*c]ma_audio_buffer) ma_result;
pub extern fn ma_audio_buffer_init_copy(pConfig: [*c]const ma_audio_buffer_config, pAudioBuffer: [*c]ma_audio_buffer) ma_result;
pub extern fn ma_audio_buffer_alloc_and_init(pConfig: [*c]const ma_audio_buffer_config, ppAudioBuffer: [*c][*c]ma_audio_buffer) ma_result;
pub extern fn ma_audio_buffer_uninit(pAudioBuffer: [*c]ma_audio_buffer) void;
pub extern fn ma_audio_buffer_uninit_and_free(pAudioBuffer: [*c]ma_audio_buffer) void;
pub extern fn ma_audio_buffer_read_pcm_frames(pAudioBuffer: [*c]ma_audio_buffer, pFramesOut: ?*anyopaque, frameCount: ma_uint64, loop: ma_bool32) ma_uint64;
pub extern fn ma_audio_buffer_seek_to_pcm_frame(pAudioBuffer: [*c]ma_audio_buffer, frameIndex: ma_uint64) ma_result;
pub extern fn ma_audio_buffer_map(pAudioBuffer: [*c]ma_audio_buffer, ppFramesOut: [*c]?*anyopaque, pFrameCount: [*c]ma_uint64) ma_result;
pub extern fn ma_audio_buffer_unmap(pAudioBuffer: [*c]ma_audio_buffer, frameCount: ma_uint64) ma_result;
pub extern fn ma_audio_buffer_at_end(pAudioBuffer: [*c]const ma_audio_buffer) ma_bool32;
pub extern fn ma_audio_buffer_get_cursor_in_pcm_frames(pAudioBuffer: [*c]const ma_audio_buffer, pCursor: [*c]ma_uint64) ma_result;
pub extern fn ma_audio_buffer_get_length_in_pcm_frames(pAudioBuffer: [*c]const ma_audio_buffer, pLength: [*c]ma_uint64) ma_result;
pub extern fn ma_audio_buffer_get_available_frames(pAudioBuffer: [*c]const ma_audio_buffer, pAvailableFrames: [*c]ma_uint64) ma_result;
pub const ma_paged_audio_buffer_page = struct_ma_paged_audio_buffer_page;
pub const struct_ma_paged_audio_buffer_page = extern struct {
    pNext: [*c]ma_paged_audio_buffer_page align(2) = null,
    sizeInFrames: ma_uint64 align(2) = 0,
    pAudioData: [1]ma_uint8 = @import("std").mem.zeroes([1]ma_uint8),
};
pub const ma_paged_audio_buffer_data = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    head: ma_paged_audio_buffer_page = @import("std").mem.zeroes(ma_paged_audio_buffer_page),
    pTail: [*c]ma_paged_audio_buffer_page align(2) = null,
    pub const ma_paged_audio_buffer_data_uninit = __root.ma_paged_audio_buffer_data_uninit;
    pub const ma_paged_audio_buffer_data_get_head = __root.ma_paged_audio_buffer_data_get_head;
    pub const ma_paged_audio_buffer_data_get_tail = __root.ma_paged_audio_buffer_data_get_tail;
    pub const ma_paged_audio_buffer_data_get_length_in_pcm_frames = __root.ma_paged_audio_buffer_data_get_length_in_pcm_frames;
    pub const ma_paged_audio_buffer_data_allocate_page = __root.ma_paged_audio_buffer_data_allocate_page;
    pub const ma_paged_audio_buffer_data_free_page = __root.ma_paged_audio_buffer_data_free_page;
    pub const ma_paged_audio_buffer_data_append_page = __root.ma_paged_audio_buffer_data_append_page;
    pub const ma_paged_audio_buffer_data_allocate_and_append_page = __root.ma_paged_audio_buffer_data_allocate_and_append_page;
    pub const ma_paged_audio_buffer_config_init = __root.ma_paged_audio_buffer_config_init;
    pub const uninit = __root.ma_paged_audio_buffer_data_uninit;
    pub const get_head = __root.ma_paged_audio_buffer_data_get_head;
    pub const get_tail = __root.ma_paged_audio_buffer_data_get_tail;
    pub const get_length_in_pcm_frames = __root.ma_paged_audio_buffer_data_get_length_in_pcm_frames;
    pub const allocate_page = __root.ma_paged_audio_buffer_data_allocate_page;
    pub const free_page = __root.ma_paged_audio_buffer_data_free_page;
    pub const append_page = __root.ma_paged_audio_buffer_data_append_page;
    pub const allocate_and_append_page = __root.ma_paged_audio_buffer_data_allocate_and_append_page;
    pub const init = __root.ma_paged_audio_buffer_config_init;
};
pub extern fn ma_paged_audio_buffer_data_init(format: ma_format, channels: ma_uint32, pData: [*c]ma_paged_audio_buffer_data) ma_result;
pub extern fn ma_paged_audio_buffer_data_uninit(pData: [*c]ma_paged_audio_buffer_data, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_paged_audio_buffer_data_get_head(pData: [*c]ma_paged_audio_buffer_data) [*c]ma_paged_audio_buffer_page;
pub extern fn ma_paged_audio_buffer_data_get_tail(pData: [*c]ma_paged_audio_buffer_data) [*c]ma_paged_audio_buffer_page;
pub extern fn ma_paged_audio_buffer_data_get_length_in_pcm_frames(pData: [*c]ma_paged_audio_buffer_data, pLength: [*c]ma_uint64) ma_result;
pub extern fn ma_paged_audio_buffer_data_allocate_page(pData: [*c]ma_paged_audio_buffer_data, pageSizeInFrames: ma_uint64, pInitialData: ?*const anyopaque, pAllocationCallbacks: [*c]const ma_allocation_callbacks, ppPage: [*c][*c]ma_paged_audio_buffer_page) ma_result;
pub extern fn ma_paged_audio_buffer_data_free_page(pData: [*c]ma_paged_audio_buffer_data, pPage: [*c]ma_paged_audio_buffer_page, pAllocationCallbacks: [*c]const ma_allocation_callbacks) ma_result;
pub extern fn ma_paged_audio_buffer_data_append_page(pData: [*c]ma_paged_audio_buffer_data, pPage: [*c]ma_paged_audio_buffer_page) ma_result;
pub extern fn ma_paged_audio_buffer_data_allocate_and_append_page(pData: [*c]ma_paged_audio_buffer_data, pageSizeInFrames: ma_uint32, pInitialData: ?*const anyopaque, pAllocationCallbacks: [*c]const ma_allocation_callbacks) ma_result;
pub const ma_paged_audio_buffer_config = extern struct {
    pData: [*c]ma_paged_audio_buffer_data align(2) = null,
    pub const ma_paged_audio_buffer_init = __root.ma_paged_audio_buffer_init;
    pub const init = __root.ma_paged_audio_buffer_init;
};
pub extern fn ma_paged_audio_buffer_config_init(pData: [*c]ma_paged_audio_buffer_data) ma_paged_audio_buffer_config;
pub const ma_paged_audio_buffer = extern struct {
    ds: ma_data_source_base align(2) = @import("std").mem.zeroes(ma_data_source_base),
    pData: [*c]ma_paged_audio_buffer_data align(2) = null,
    pCurrent: [*c]ma_paged_audio_buffer_page align(2) = null,
    relativeCursor: ma_uint64 align(2) = 0,
    absoluteCursor: ma_uint64 align(2) = 0,
    pub const ma_paged_audio_buffer_uninit = __root.ma_paged_audio_buffer_uninit;
    pub const ma_paged_audio_buffer_read_pcm_frames = __root.ma_paged_audio_buffer_read_pcm_frames;
    pub const ma_paged_audio_buffer_seek_to_pcm_frame = __root.ma_paged_audio_buffer_seek_to_pcm_frame;
    pub const ma_paged_audio_buffer_get_cursor_in_pcm_frames = __root.ma_paged_audio_buffer_get_cursor_in_pcm_frames;
    pub const ma_paged_audio_buffer_get_length_in_pcm_frames = __root.ma_paged_audio_buffer_get_length_in_pcm_frames;
    pub const uninit = __root.ma_paged_audio_buffer_uninit;
    pub const read_pcm_frames = __root.ma_paged_audio_buffer_read_pcm_frames;
    pub const seek_to_pcm_frame = __root.ma_paged_audio_buffer_seek_to_pcm_frame;
    pub const get_cursor_in_pcm_frames = __root.ma_paged_audio_buffer_get_cursor_in_pcm_frames;
    pub const get_length_in_pcm_frames = __root.ma_paged_audio_buffer_get_length_in_pcm_frames;
};
pub extern fn ma_paged_audio_buffer_init(pConfig: [*c]const ma_paged_audio_buffer_config, pPagedAudioBuffer: [*c]ma_paged_audio_buffer) ma_result;
pub extern fn ma_paged_audio_buffer_uninit(pPagedAudioBuffer: [*c]ma_paged_audio_buffer) void;
pub extern fn ma_paged_audio_buffer_read_pcm_frames(pPagedAudioBuffer: [*c]ma_paged_audio_buffer, pFramesOut: ?*anyopaque, frameCount: ma_uint64, pFramesRead: [*c]ma_uint64) ma_result;
pub extern fn ma_paged_audio_buffer_seek_to_pcm_frame(pPagedAudioBuffer: [*c]ma_paged_audio_buffer, frameIndex: ma_uint64) ma_result;
pub extern fn ma_paged_audio_buffer_get_cursor_in_pcm_frames(pPagedAudioBuffer: [*c]ma_paged_audio_buffer, pCursor: [*c]ma_uint64) ma_result;
pub extern fn ma_paged_audio_buffer_get_length_in_pcm_frames(pPagedAudioBuffer: [*c]ma_paged_audio_buffer, pLength: [*c]ma_uint64) ma_result;
pub const ma_rb = extern struct {
    pBuffer: ?*anyopaque align(2) = null,
    subbufferSizeInBytes: ma_uint32 align(2) = 0,
    subbufferCount: ma_uint32 align(2) = 0,
    subbufferStrideInBytes: ma_uint32 align(2) = 0,
    encodedReadOffset: ma_uint32 align(2) = 0,
    encodedWriteOffset: ma_uint32 align(2) = 0,
    ownsBuffer: ma_bool8 = 0,
    clearOnWriteAcquire: ma_bool8 = 0,
    allocationCallbacks: ma_allocation_callbacks = @import("std").mem.zeroes(ma_allocation_callbacks),
    pub const ma_rb_uninit = __root.ma_rb_uninit;
    pub const ma_rb_reset = __root.ma_rb_reset;
    pub const ma_rb_acquire_read = __root.ma_rb_acquire_read;
    pub const ma_rb_commit_read = __root.ma_rb_commit_read;
    pub const ma_rb_acquire_write = __root.ma_rb_acquire_write;
    pub const ma_rb_commit_write = __root.ma_rb_commit_write;
    pub const ma_rb_seek_read = __root.ma_rb_seek_read;
    pub const ma_rb_seek_write = __root.ma_rb_seek_write;
    pub const ma_rb_pointer_distance = __root.ma_rb_pointer_distance;
    pub const ma_rb_available_read = __root.ma_rb_available_read;
    pub const ma_rb_available_write = __root.ma_rb_available_write;
    pub const ma_rb_get_subbuffer_size = __root.ma_rb_get_subbuffer_size;
    pub const ma_rb_get_subbuffer_stride = __root.ma_rb_get_subbuffer_stride;
    pub const ma_rb_get_subbuffer_offset = __root.ma_rb_get_subbuffer_offset;
    pub const ma_rb_get_subbuffer_ptr = __root.ma_rb_get_subbuffer_ptr;
    pub const uninit = __root.ma_rb_uninit;
    pub const reset = __root.ma_rb_reset;
    pub const acquire_read = __root.ma_rb_acquire_read;
    pub const commit_read = __root.ma_rb_commit_read;
    pub const acquire_write = __root.ma_rb_acquire_write;
    pub const commit_write = __root.ma_rb_commit_write;
    pub const seek_read = __root.ma_rb_seek_read;
    pub const seek_write = __root.ma_rb_seek_write;
    pub const pointer_distance = __root.ma_rb_pointer_distance;
    pub const available_read = __root.ma_rb_available_read;
    pub const available_write = __root.ma_rb_available_write;
    pub const get_subbuffer_size = __root.ma_rb_get_subbuffer_size;
    pub const get_subbuffer_stride = __root.ma_rb_get_subbuffer_stride;
    pub const get_subbuffer_offset = __root.ma_rb_get_subbuffer_offset;
    pub const get_subbuffer_ptr = __root.ma_rb_get_subbuffer_ptr;
};
pub extern fn ma_rb_init_ex(subbufferSizeInBytes: usize, subbufferCount: usize, subbufferStrideInBytes: usize, pOptionalPreallocatedBuffer: ?*anyopaque, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pRB: [*c]ma_rb) ma_result;
pub extern fn ma_rb_init(bufferSizeInBytes: usize, pOptionalPreallocatedBuffer: ?*anyopaque, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pRB: [*c]ma_rb) ma_result;
pub extern fn ma_rb_uninit(pRB: [*c]ma_rb) void;
pub extern fn ma_rb_reset(pRB: [*c]ma_rb) void;
pub extern fn ma_rb_acquire_read(pRB: [*c]ma_rb, pSizeInBytes: [*c]usize, ppBufferOut: [*c]?*anyopaque) ma_result;
pub extern fn ma_rb_commit_read(pRB: [*c]ma_rb, sizeInBytes: usize) ma_result;
pub extern fn ma_rb_acquire_write(pRB: [*c]ma_rb, pSizeInBytes: [*c]usize, ppBufferOut: [*c]?*anyopaque) ma_result;
pub extern fn ma_rb_commit_write(pRB: [*c]ma_rb, sizeInBytes: usize) ma_result;
pub extern fn ma_rb_seek_read(pRB: [*c]ma_rb, offsetInBytes: usize) ma_result;
pub extern fn ma_rb_seek_write(pRB: [*c]ma_rb, offsetInBytes: usize) ma_result;
pub extern fn ma_rb_pointer_distance(pRB: [*c]ma_rb) ma_int32;
pub extern fn ma_rb_available_read(pRB: [*c]ma_rb) ma_uint32;
pub extern fn ma_rb_available_write(pRB: [*c]ma_rb) ma_uint32;
pub extern fn ma_rb_get_subbuffer_size(pRB: [*c]ma_rb) usize;
pub extern fn ma_rb_get_subbuffer_stride(pRB: [*c]ma_rb) usize;
pub extern fn ma_rb_get_subbuffer_offset(pRB: [*c]ma_rb, subbufferIndex: usize) usize;
pub extern fn ma_rb_get_subbuffer_ptr(pRB: [*c]ma_rb, subbufferIndex: usize, pBuffer: ?*anyopaque) ?*anyopaque;
pub const ma_pcm_rb = extern struct {
    ds: ma_data_source_base align(2) = @import("std").mem.zeroes(ma_data_source_base),
    rb: ma_rb = @import("std").mem.zeroes(ma_rb),
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    pub const ma_pcm_rb_uninit = __root.ma_pcm_rb_uninit;
    pub const ma_pcm_rb_reset = __root.ma_pcm_rb_reset;
    pub const ma_pcm_rb_acquire_read = __root.ma_pcm_rb_acquire_read;
    pub const ma_pcm_rb_commit_read = __root.ma_pcm_rb_commit_read;
    pub const ma_pcm_rb_acquire_write = __root.ma_pcm_rb_acquire_write;
    pub const ma_pcm_rb_commit_write = __root.ma_pcm_rb_commit_write;
    pub const ma_pcm_rb_seek_read = __root.ma_pcm_rb_seek_read;
    pub const ma_pcm_rb_seek_write = __root.ma_pcm_rb_seek_write;
    pub const ma_pcm_rb_pointer_distance = __root.ma_pcm_rb_pointer_distance;
    pub const ma_pcm_rb_available_read = __root.ma_pcm_rb_available_read;
    pub const ma_pcm_rb_available_write = __root.ma_pcm_rb_available_write;
    pub const ma_pcm_rb_get_subbuffer_size = __root.ma_pcm_rb_get_subbuffer_size;
    pub const ma_pcm_rb_get_subbuffer_stride = __root.ma_pcm_rb_get_subbuffer_stride;
    pub const ma_pcm_rb_get_subbuffer_offset = __root.ma_pcm_rb_get_subbuffer_offset;
    pub const ma_pcm_rb_get_subbuffer_ptr = __root.ma_pcm_rb_get_subbuffer_ptr;
    pub const ma_pcm_rb_get_format = __root.ma_pcm_rb_get_format;
    pub const ma_pcm_rb_get_channels = __root.ma_pcm_rb_get_channels;
    pub const ma_pcm_rb_get_sample_rate = __root.ma_pcm_rb_get_sample_rate;
    pub const ma_pcm_rb_set_sample_rate = __root.ma_pcm_rb_set_sample_rate;
    pub const uninit = __root.ma_pcm_rb_uninit;
    pub const reset = __root.ma_pcm_rb_reset;
    pub const acquire_read = __root.ma_pcm_rb_acquire_read;
    pub const commit_read = __root.ma_pcm_rb_commit_read;
    pub const acquire_write = __root.ma_pcm_rb_acquire_write;
    pub const commit_write = __root.ma_pcm_rb_commit_write;
    pub const seek_read = __root.ma_pcm_rb_seek_read;
    pub const seek_write = __root.ma_pcm_rb_seek_write;
    pub const pointer_distance = __root.ma_pcm_rb_pointer_distance;
    pub const available_read = __root.ma_pcm_rb_available_read;
    pub const available_write = __root.ma_pcm_rb_available_write;
    pub const get_subbuffer_size = __root.ma_pcm_rb_get_subbuffer_size;
    pub const get_subbuffer_stride = __root.ma_pcm_rb_get_subbuffer_stride;
    pub const get_subbuffer_offset = __root.ma_pcm_rb_get_subbuffer_offset;
    pub const get_subbuffer_ptr = __root.ma_pcm_rb_get_subbuffer_ptr;
    pub const get_format = __root.ma_pcm_rb_get_format;
    pub const get_channels = __root.ma_pcm_rb_get_channels;
    pub const get_sample_rate = __root.ma_pcm_rb_get_sample_rate;
    pub const set_sample_rate = __root.ma_pcm_rb_set_sample_rate;
};
pub extern fn ma_pcm_rb_init_ex(format: ma_format, channels: ma_uint32, subbufferSizeInFrames: ma_uint32, subbufferCount: ma_uint32, subbufferStrideInFrames: ma_uint32, pOptionalPreallocatedBuffer: ?*anyopaque, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pRB: [*c]ma_pcm_rb) ma_result;
pub extern fn ma_pcm_rb_init(format: ma_format, channels: ma_uint32, bufferSizeInFrames: ma_uint32, pOptionalPreallocatedBuffer: ?*anyopaque, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pRB: [*c]ma_pcm_rb) ma_result;
pub extern fn ma_pcm_rb_uninit(pRB: [*c]ma_pcm_rb) void;
pub extern fn ma_pcm_rb_reset(pRB: [*c]ma_pcm_rb) void;
pub extern fn ma_pcm_rb_acquire_read(pRB: [*c]ma_pcm_rb, pSizeInFrames: [*c]ma_uint32, ppBufferOut: [*c]?*anyopaque) ma_result;
pub extern fn ma_pcm_rb_commit_read(pRB: [*c]ma_pcm_rb, sizeInFrames: ma_uint32) ma_result;
pub extern fn ma_pcm_rb_acquire_write(pRB: [*c]ma_pcm_rb, pSizeInFrames: [*c]ma_uint32, ppBufferOut: [*c]?*anyopaque) ma_result;
pub extern fn ma_pcm_rb_commit_write(pRB: [*c]ma_pcm_rb, sizeInFrames: ma_uint32) ma_result;
pub extern fn ma_pcm_rb_seek_read(pRB: [*c]ma_pcm_rb, offsetInFrames: ma_uint32) ma_result;
pub extern fn ma_pcm_rb_seek_write(pRB: [*c]ma_pcm_rb, offsetInFrames: ma_uint32) ma_result;
pub extern fn ma_pcm_rb_pointer_distance(pRB: [*c]ma_pcm_rb) ma_int32;
pub extern fn ma_pcm_rb_available_read(pRB: [*c]ma_pcm_rb) ma_uint32;
pub extern fn ma_pcm_rb_available_write(pRB: [*c]ma_pcm_rb) ma_uint32;
pub extern fn ma_pcm_rb_get_subbuffer_size(pRB: [*c]ma_pcm_rb) ma_uint32;
pub extern fn ma_pcm_rb_get_subbuffer_stride(pRB: [*c]ma_pcm_rb) ma_uint32;
pub extern fn ma_pcm_rb_get_subbuffer_offset(pRB: [*c]ma_pcm_rb, subbufferIndex: ma_uint32) ma_uint32;
pub extern fn ma_pcm_rb_get_subbuffer_ptr(pRB: [*c]ma_pcm_rb, subbufferIndex: ma_uint32, pBuffer: ?*anyopaque) ?*anyopaque;
pub extern fn ma_pcm_rb_get_format(pRB: [*c]const ma_pcm_rb) ma_format;
pub extern fn ma_pcm_rb_get_channels(pRB: [*c]const ma_pcm_rb) ma_uint32;
pub extern fn ma_pcm_rb_get_sample_rate(pRB: [*c]const ma_pcm_rb) ma_uint32;
pub extern fn ma_pcm_rb_set_sample_rate(pRB: [*c]ma_pcm_rb, sampleRate: ma_uint32) void;
pub const ma_duplex_rb = extern struct {
    rb: ma_pcm_rb = @import("std").mem.zeroes(ma_pcm_rb),
    pub const ma_duplex_rb_uninit = __root.ma_duplex_rb_uninit;
    pub const uninit = __root.ma_duplex_rb_uninit;
};
pub extern fn ma_duplex_rb_init(captureFormat: ma_format, captureChannels: ma_uint32, sampleRate: ma_uint32, captureInternalSampleRate: ma_uint32, captureInternalPeriodSizeInFrames: ma_uint32, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pRB: [*c]ma_duplex_rb) ma_result;
pub extern fn ma_duplex_rb_uninit(pRB: [*c]ma_duplex_rb) ma_result;
pub extern fn ma_result_description(result: ma_result) [*c]const u8;
pub extern fn ma_malloc(sz: usize, pAllocationCallbacks: [*c]const ma_allocation_callbacks) ?*anyopaque;
pub extern fn ma_calloc(sz: usize, pAllocationCallbacks: [*c]const ma_allocation_callbacks) ?*anyopaque;
pub extern fn ma_realloc(p: ?*anyopaque, sz: usize, pAllocationCallbacks: [*c]const ma_allocation_callbacks) ?*anyopaque;
pub extern fn ma_free(p: ?*anyopaque, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_aligned_malloc(sz: usize, alignment: usize, pAllocationCallbacks: [*c]const ma_allocation_callbacks) ?*anyopaque;
pub extern fn ma_aligned_free(p: ?*anyopaque, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_get_format_name(format: ma_format) [*c]const u8;
pub extern fn ma_blend_f32(pOut: [*c]f32, pInA: [*c]f32, pInB: [*c]f32, factor: f32, channels: ma_uint32) void;
pub extern fn ma_get_bytes_per_sample(format: ma_format) ma_uint32;
pub inline fn ma_get_bytes_per_frame(arg_format: ma_format, arg_channels: ma_uint32) ma_uint32 {
    var format = arg_format;
    _ = &format;
    var channels = arg_channels;
    _ = &channels;
    return ma_get_bytes_per_sample(format) *% channels;
}
pub extern fn ma_log_level_to_string(logLevel: ma_uint32) [*c]const u8;
pub extern fn ma_spinlock_lock(pSpinlock: [*c]volatile ma_spinlock) ma_result;
pub extern fn ma_spinlock_lock_noyield(pSpinlock: [*c]volatile ma_spinlock) ma_result;
pub extern fn ma_spinlock_unlock(pSpinlock: [*c]volatile ma_spinlock) ma_result;
pub extern fn ma_mutex_init(pMutex: [*c]ma_mutex) ma_result;
pub extern fn ma_mutex_uninit(pMutex: [*c]ma_mutex) void;
pub extern fn ma_mutex_lock(pMutex: [*c]ma_mutex) void;
pub extern fn ma_mutex_unlock(pMutex: [*c]ma_mutex) void;
pub extern fn ma_event_init(pEvent: [*c]ma_event) ma_result;
pub extern fn ma_event_uninit(pEvent: [*c]ma_event) void;
pub extern fn ma_event_wait(pEvent: [*c]ma_event) ma_result;
pub extern fn ma_event_signal(pEvent: [*c]ma_event) ma_result;
pub extern fn ma_semaphore_init(initialValue: c_int, pSemaphore: [*c]ma_semaphore) ma_result;
pub extern fn ma_semaphore_uninit(pSemaphore: [*c]ma_semaphore) void;
pub extern fn ma_semaphore_wait(pSemaphore: [*c]ma_semaphore) ma_result;
pub extern fn ma_semaphore_release(pSemaphore: [*c]ma_semaphore) ma_result;
pub const ma_fence = extern struct {
    e: ma_event align(2) = @import("std").mem.zeroes(ma_event),
    counter: ma_uint32 align(2) = 0,
    pub const ma_fence_init = __root.ma_fence_init;
    pub const ma_fence_uninit = __root.ma_fence_uninit;
    pub const ma_fence_acquire = __root.ma_fence_acquire;
    pub const ma_fence_release = __root.ma_fence_release;
    pub const ma_fence_wait = __root.ma_fence_wait;
    pub const init = __root.ma_fence_init;
    pub const uninit = __root.ma_fence_uninit;
    pub const acquire = __root.ma_fence_acquire;
    pub const release = __root.ma_fence_release;
    pub const wait = __root.ma_fence_wait;
};
pub extern fn ma_fence_init(pFence: [*c]ma_fence) ma_result;
pub extern fn ma_fence_uninit(pFence: [*c]ma_fence) void;
pub extern fn ma_fence_acquire(pFence: [*c]ma_fence) ma_result;
pub extern fn ma_fence_release(pFence: [*c]ma_fence) ma_result;
pub extern fn ma_fence_wait(pFence: [*c]ma_fence) ma_result;
pub const ma_async_notification = anyopaque;
pub const ma_async_notification_callbacks = extern struct {
    onSignal: ?*const fn (pNotification: ?*ma_async_notification) callconv(.c) void align(2) = null,
};
pub extern fn ma_async_notification_signal(pNotification: ?*ma_async_notification) ma_result;
pub const ma_async_notification_poll = extern struct {
    cb: ma_async_notification_callbacks align(2) = @import("std").mem.zeroes(ma_async_notification_callbacks),
    signalled: ma_bool32 align(2) = 0,
    pub const ma_async_notification_poll_init = __root.ma_async_notification_poll_init;
    pub const ma_async_notification_poll_is_signalled = __root.ma_async_notification_poll_is_signalled;
    pub const init = __root.ma_async_notification_poll_init;
    pub const is_signalled = __root.ma_async_notification_poll_is_signalled;
};
pub extern fn ma_async_notification_poll_init(pNotificationPoll: [*c]ma_async_notification_poll) ma_result;
pub extern fn ma_async_notification_poll_is_signalled(pNotificationPoll: [*c]const ma_async_notification_poll) ma_bool32;
pub const ma_async_notification_event = extern struct {
    cb: ma_async_notification_callbacks = @import("std").mem.zeroes(ma_async_notification_callbacks),
    e: ma_event = @import("std").mem.zeroes(ma_event),
    pub const ma_async_notification_event_init = __root.ma_async_notification_event_init;
    pub const ma_async_notification_event_uninit = __root.ma_async_notification_event_uninit;
    pub const ma_async_notification_event_wait = __root.ma_async_notification_event_wait;
    pub const ma_async_notification_event_signal = __root.ma_async_notification_event_signal;
    pub const init = __root.ma_async_notification_event_init;
    pub const uninit = __root.ma_async_notification_event_uninit;
    pub const wait = __root.ma_async_notification_event_wait;
    pub const signal = __root.ma_async_notification_event_signal;
};
pub extern fn ma_async_notification_event_init(pNotificationEvent: [*c]ma_async_notification_event) ma_result;
pub extern fn ma_async_notification_event_uninit(pNotificationEvent: [*c]ma_async_notification_event) ma_result;
pub extern fn ma_async_notification_event_wait(pNotificationEvent: [*c]ma_async_notification_event) ma_result;
pub extern fn ma_async_notification_event_signal(pNotificationEvent: [*c]ma_async_notification_event) ma_result;
pub const ma_slot_allocator_config = extern struct {
    capacity: ma_uint32 align(2) = 0,
    pub const ma_slot_allocator_get_heap_size = __root.ma_slot_allocator_get_heap_size;
    pub const ma_slot_allocator_init_preallocated = __root.ma_slot_allocator_init_preallocated;
    pub const ma_slot_allocator_init = __root.ma_slot_allocator_init;
    pub const size = __root.ma_slot_allocator_get_heap_size;
    pub const preallocated = __root.ma_slot_allocator_init_preallocated;
    pub const init = __root.ma_slot_allocator_init;
};
pub extern fn ma_slot_allocator_config_init(capacity: ma_uint32) ma_slot_allocator_config;
pub const ma_slot_allocator_group = extern struct {
    bitfield: ma_uint32 align(2) = 0,
};
pub const ma_slot_allocator = extern struct {
    pGroups: [*c]ma_slot_allocator_group align(2) = null,
    pSlots: [*c]ma_uint32 align(2) = null,
    count: ma_uint32 align(2) = 0,
    capacity: ma_uint32 align(2) = 0,
    _ownsHeap: ma_bool32 align(2) = 0,
    _pHeap: ?*anyopaque align(2) = null,
    pub const ma_slot_allocator_uninit = __root.ma_slot_allocator_uninit;
    pub const ma_slot_allocator_alloc = __root.ma_slot_allocator_alloc;
    pub const ma_slot_allocator_free = __root.ma_slot_allocator_free;
    pub const uninit = __root.ma_slot_allocator_uninit;
    pub const alloc = __root.ma_slot_allocator_alloc;
    pub const free = __root.ma_slot_allocator_free;
};
pub extern fn ma_slot_allocator_get_heap_size(pConfig: [*c]const ma_slot_allocator_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_slot_allocator_init_preallocated(pConfig: [*c]const ma_slot_allocator_config, pHeap: ?*anyopaque, pAllocator: [*c]ma_slot_allocator) ma_result;
pub extern fn ma_slot_allocator_init(pConfig: [*c]const ma_slot_allocator_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pAllocator: [*c]ma_slot_allocator) ma_result;
pub extern fn ma_slot_allocator_uninit(pAllocator: [*c]ma_slot_allocator, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_slot_allocator_alloc(pAllocator: [*c]ma_slot_allocator, pSlot: [*c]ma_uint64) ma_result;
pub extern fn ma_slot_allocator_free(pAllocator: [*c]ma_slot_allocator, slot: ma_uint64) ma_result;
const struct_unnamed_59 = extern struct {
    code: ma_uint16 align(2) = 0,
    slot: ma_uint16 = 0,
    refcount: ma_uint32 align(2) = 0,
};
const union_unnamed_58 = extern union {
    breakup: struct_unnamed_59 align(2),
    allocation: ma_uint64 align(2),
};
pub const ma_job = struct_ma_job;
pub const ma_job_proc = ?*const fn (pJob: [*c]ma_job) callconv(.c) ma_result;
const struct_unnamed_61 = extern struct {
    proc: ma_job_proc align(2) = null,
    data0: ma_uintptr align(2) = 0,
    data1: ma_uintptr align(2) = 0,
};
const struct_unnamed_63 = extern struct {
    pResourceManager: ?*anyopaque align(2) = null,
    pDataBufferNode: ?*anyopaque align(2) = null,
    pFilePath: [*c]u8 align(2) = null,
    pFilePathW: [*c]wchar_t align(2) = null,
    flags: ma_uint32 align(2) = 0,
    pInitNotification: ?*ma_async_notification align(2) = null,
    pDoneNotification: ?*ma_async_notification align(2) = null,
    pInitFence: [*c]ma_fence align(2) = null,
    pDoneFence: [*c]ma_fence align(2) = null,
};
const struct_unnamed_64 = extern struct {
    pResourceManager: ?*anyopaque align(2) = null,
    pDataBufferNode: ?*anyopaque align(2) = null,
    pDoneNotification: ?*ma_async_notification align(2) = null,
    pDoneFence: [*c]ma_fence align(2) = null,
};
const struct_unnamed_65 = extern struct {
    pResourceManager: ?*anyopaque align(2) = null,
    pDataBufferNode: ?*anyopaque align(2) = null,
    pDecoder: ?*anyopaque align(2) = null,
    pDoneNotification: ?*ma_async_notification align(2) = null,
    pDoneFence: [*c]ma_fence align(2) = null,
};
const struct_unnamed_66 = extern struct {
    pDataBuffer: ?*anyopaque align(2) = null,
    pInitNotification: ?*ma_async_notification align(2) = null,
    pDoneNotification: ?*ma_async_notification align(2) = null,
    pInitFence: [*c]ma_fence align(2) = null,
    pDoneFence: [*c]ma_fence align(2) = null,
    rangeBegInPCMFrames: ma_uint64 align(2) = 0,
    rangeEndInPCMFrames: ma_uint64 align(2) = 0,
    loopPointBegInPCMFrames: ma_uint64 align(2) = 0,
    loopPointEndInPCMFrames: ma_uint64 align(2) = 0,
    isLooping: ma_uint32 align(2) = 0,
};
const struct_unnamed_67 = extern struct {
    pDataBuffer: ?*anyopaque align(2) = null,
    pDoneNotification: ?*ma_async_notification align(2) = null,
    pDoneFence: [*c]ma_fence align(2) = null,
};
const struct_unnamed_68 = extern struct {
    pDataStream: ?*anyopaque align(2) = null,
    pFilePath: [*c]u8 align(2) = null,
    pFilePathW: [*c]wchar_t align(2) = null,
    initialSeekPoint: ma_uint64 align(2) = 0,
    pInitNotification: ?*ma_async_notification align(2) = null,
    pInitFence: [*c]ma_fence align(2) = null,
};
const struct_unnamed_69 = extern struct {
    pDataStream: ?*anyopaque align(2) = null,
    pDoneNotification: ?*ma_async_notification align(2) = null,
    pDoneFence: [*c]ma_fence align(2) = null,
};
const struct_unnamed_70 = extern struct {
    pDataStream: ?*anyopaque align(2) = null,
    pageIndex: ma_uint32 align(2) = 0,
};
const struct_unnamed_71 = extern struct {
    pDataStream: ?*anyopaque align(2) = null,
    frameIndex: ma_uint64 align(2) = 0,
};
const union_unnamed_62 = extern union {
    loadDataBufferNode: struct_unnamed_63,
    freeDataBufferNode: struct_unnamed_64,
    pageDataBufferNode: struct_unnamed_65,
    loadDataBuffer: struct_unnamed_66,
    freeDataBuffer: struct_unnamed_67,
    loadDataStream: struct_unnamed_68,
    freeDataStream: struct_unnamed_69,
    pageDataStream: struct_unnamed_70,
    seekDataStream: struct_unnamed_71,
};
const struct_unnamed_74 = extern struct {
    pDevice: ?*anyopaque align(2) = null,
    deviceType: ma_uint32 align(2) = 0,
};
const union_unnamed_73 = extern union {
    reroute: struct_unnamed_74,
};
const union_unnamed_72 = extern union {
    aaudio: union_unnamed_73,
};
const union_unnamed_60 = extern union {
    custom: struct_unnamed_61,
    resourceManager: union_unnamed_62,
    device: union_unnamed_72,
};
pub const struct_ma_job = extern struct {
    toc: union_unnamed_58 align(2) = @import("std").mem.zeroes(union_unnamed_58),
    next: ma_uint64 align(2) = 0,
    order: ma_uint32 align(2) = 0,
    data: union_unnamed_60 = @import("std").mem.zeroes(union_unnamed_60),
    pub const ma_job_process = __root.ma_job_process;
    pub const process = __root.ma_job_process;
};
pub const MA_JOB_TYPE_QUIT: c_int = 0;
pub const MA_JOB_TYPE_CUSTOM: c_int = 1;
pub const MA_JOB_TYPE_RESOURCE_MANAGER_LOAD_DATA_BUFFER_NODE: c_int = 2;
pub const MA_JOB_TYPE_RESOURCE_MANAGER_FREE_DATA_BUFFER_NODE: c_int = 3;
pub const MA_JOB_TYPE_RESOURCE_MANAGER_PAGE_DATA_BUFFER_NODE: c_int = 4;
pub const MA_JOB_TYPE_RESOURCE_MANAGER_LOAD_DATA_BUFFER: c_int = 5;
pub const MA_JOB_TYPE_RESOURCE_MANAGER_FREE_DATA_BUFFER: c_int = 6;
pub const MA_JOB_TYPE_RESOURCE_MANAGER_LOAD_DATA_STREAM: c_int = 7;
pub const MA_JOB_TYPE_RESOURCE_MANAGER_FREE_DATA_STREAM: c_int = 8;
pub const MA_JOB_TYPE_RESOURCE_MANAGER_PAGE_DATA_STREAM: c_int = 9;
pub const MA_JOB_TYPE_RESOURCE_MANAGER_SEEK_DATA_STREAM: c_int = 10;
pub const MA_JOB_TYPE_DEVICE_AAUDIO_REROUTE: c_int = 11;
pub const MA_JOB_TYPE_COUNT: c_int = 12;
pub const ma_job_type = c_uint;
pub extern fn ma_job_init(code: ma_uint16) ma_job;
pub extern fn ma_job_process(pJob: [*c]ma_job) ma_result;
pub const MA_JOB_QUEUE_FLAG_NON_BLOCKING: c_int = 1;
pub const ma_job_queue_flags = c_uint;
pub const ma_job_queue_config = extern struct {
    flags: ma_uint32 align(2) = 0,
    capacity: ma_uint32 align(2) = 0,
    pub const ma_job_queue_get_heap_size = __root.ma_job_queue_get_heap_size;
    pub const ma_job_queue_init_preallocated = __root.ma_job_queue_init_preallocated;
    pub const ma_job_queue_init = __root.ma_job_queue_init;
    pub const size = __root.ma_job_queue_get_heap_size;
    pub const preallocated = __root.ma_job_queue_init_preallocated;
    pub const init = __root.ma_job_queue_init;
};
pub extern fn ma_job_queue_config_init(flags: ma_uint32, capacity: ma_uint32) ma_job_queue_config;
pub const ma_job_queue = extern struct {
    flags: ma_uint32 align(2) = 0,
    capacity: ma_uint32 align(2) = 0,
    head: ma_uint64 align(2) = 0,
    tail: ma_uint64 align(2) = 0,
    sem: ma_semaphore = @import("std").mem.zeroes(ma_semaphore),
    allocator: ma_slot_allocator = @import("std").mem.zeroes(ma_slot_allocator),
    pJobs: [*c]ma_job align(2) = null,
    lock: ma_spinlock align(2) = 0,
    _pHeap: ?*anyopaque align(2) = null,
    _ownsHeap: ma_bool32 align(2) = 0,
    pub const ma_job_queue_uninit = __root.ma_job_queue_uninit;
    pub const ma_job_queue_post = __root.ma_job_queue_post;
    pub const ma_job_queue_next = __root.ma_job_queue_next;
    pub const uninit = __root.ma_job_queue_uninit;
    pub const post = __root.ma_job_queue_post;
    pub const next = __root.ma_job_queue_next;
};
pub extern fn ma_job_queue_get_heap_size(pConfig: [*c]const ma_job_queue_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_job_queue_init_preallocated(pConfig: [*c]const ma_job_queue_config, pHeap: ?*anyopaque, pQueue: [*c]ma_job_queue) ma_result;
pub extern fn ma_job_queue_init(pConfig: [*c]const ma_job_queue_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pQueue: [*c]ma_job_queue) ma_result;
pub extern fn ma_job_queue_uninit(pQueue: [*c]ma_job_queue, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_job_queue_post(pQueue: [*c]ma_job_queue, pJob: [*c]const ma_job) ma_result;
pub extern fn ma_job_queue_next(pQueue: [*c]ma_job_queue, pJob: [*c]ma_job) ma_result;
pub const ma_device_state_uninitialized: c_int = 0;
pub const ma_device_state_stopped: c_int = 1;
pub const ma_device_state_started: c_int = 2;
pub const ma_device_state_starting: c_int = 3;
pub const ma_device_state_stopping: c_int = 4;
pub const ma_device_state = c_uint;
pub const ma_atomic_device_state = extern struct {
    value: ma_device_state align(2) = @import("std").mem.zeroes(ma_device_state),
};
pub const ma_backend_wasapi: c_int = 0;
pub const ma_backend_dsound: c_int = 1;
pub const ma_backend_winmm: c_int = 2;
pub const ma_backend_coreaudio: c_int = 3;
pub const ma_backend_sndio: c_int = 4;
pub const ma_backend_audio4: c_int = 5;
pub const ma_backend_oss: c_int = 6;
pub const ma_backend_pulseaudio: c_int = 7;
pub const ma_backend_alsa: c_int = 8;
pub const ma_backend_jack: c_int = 9;
pub const ma_backend_aaudio: c_int = 10;
pub const ma_backend_opensl: c_int = 11;
pub const ma_backend_webaudio: c_int = 12;
pub const ma_backend_custom: c_int = 13;
pub const ma_backend_null: c_int = 14;
pub const ma_backend = c_uint;
pub const ma_device_job_thread_config = extern struct {
    noThread: ma_bool32 align(2) = 0,
    jobQueueCapacity: ma_uint32 align(2) = 0,
    jobQueueFlags: ma_uint32 align(2) = 0,
    pub const ma_device_job_thread_init = __root.ma_device_job_thread_init;
    pub const init = __root.ma_device_job_thread_init;
};
pub extern fn ma_device_job_thread_config_init() ma_device_job_thread_config;
pub const ma_device_job_thread = extern struct {
    thread: ma_thread align(2) = 0,
    jobQueue: ma_job_queue = @import("std").mem.zeroes(ma_job_queue),
    _hasThread: ma_bool32 align(2) = 0,
    pub const ma_device_job_thread_uninit = __root.ma_device_job_thread_uninit;
    pub const ma_device_job_thread_post = __root.ma_device_job_thread_post;
    pub const ma_device_job_thread_next = __root.ma_device_job_thread_next;
    pub const uninit = __root.ma_device_job_thread_uninit;
    pub const post = __root.ma_device_job_thread_post;
    pub const next = __root.ma_device_job_thread_next;
};
pub extern fn ma_device_job_thread_init(pConfig: [*c]const ma_device_job_thread_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pJobThread: [*c]ma_device_job_thread) ma_result;
pub extern fn ma_device_job_thread_uninit(pJobThread: [*c]ma_device_job_thread, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_device_job_thread_post(pJobThread: [*c]ma_device_job_thread, pJob: [*c]const ma_job) ma_result;
pub extern fn ma_device_job_thread_next(pJobThread: [*c]ma_device_job_thread, pJob: [*c]ma_job) ma_result;
pub const ma_device_notification_type_started: c_int = 0;
pub const ma_device_notification_type_stopped: c_int = 1;
pub const ma_device_notification_type_rerouted: c_int = 2;
pub const ma_device_notification_type_interruption_began: c_int = 3;
pub const ma_device_notification_type_interruption_ended: c_int = 4;
pub const ma_device_notification_type_unlocked: c_int = 5;
pub const ma_device_notification_type = c_uint;
const struct_unnamed_76 = extern struct {
    _unused: c_int align(2) = 0,
};
const struct_unnamed_77 = extern struct {
    _unused: c_int align(2) = 0,
};
const struct_unnamed_78 = extern struct {
    _unused: c_int align(2) = 0,
};
const struct_unnamed_79 = extern struct {
    _unused: c_int align(2) = 0,
};
const union_unnamed_75 = extern union {
    started: struct_unnamed_76,
    stopped: struct_unnamed_77,
    rerouted: struct_unnamed_78,
    interruption: struct_unnamed_79,
};
pub const ma_device_notification = extern struct {
    pDevice: [*c]ma_device align(2) = null,
    type: ma_device_notification_type align(2) = @import("std").mem.zeroes(ma_device_notification_type),
    data: union_unnamed_75 = @import("std").mem.zeroes(union_unnamed_75),
};
pub const ma_device_type_playback: c_int = 1;
pub const ma_device_type_capture: c_int = 2;
pub const ma_device_type_duplex: c_int = 3;
pub const ma_device_type_loopback: c_int = 4;
pub const ma_device_type = c_uint;
pub const ma_share_mode_shared: c_int = 0;
pub const ma_share_mode_exclusive: c_int = 1;
pub const ma_share_mode = c_uint;
pub const ma_ios_session_category_default: c_int = 0;
pub const ma_ios_session_category_none: c_int = 1;
pub const ma_ios_session_category_ambient: c_int = 2;
pub const ma_ios_session_category_solo_ambient: c_int = 3;
pub const ma_ios_session_category_playback: c_int = 4;
pub const ma_ios_session_category_record: c_int = 5;
pub const ma_ios_session_category_play_and_record: c_int = 6;
pub const ma_ios_session_category_multi_route: c_int = 7;
pub const ma_ios_session_category = c_uint;
pub const ma_ios_session_category_option_mix_with_others: c_int = 1;
pub const ma_ios_session_category_option_duck_others: c_int = 2;
pub const ma_ios_session_category_option_allow_bluetooth: c_int = 4;
pub const ma_ios_session_category_option_default_to_speaker: c_int = 8;
pub const ma_ios_session_category_option_interrupt_spoken_audio_and_mix_with_others: c_int = 17;
pub const ma_ios_session_category_option_allow_bluetooth_a2dp: c_int = 32;
pub const ma_ios_session_category_option_allow_air_play: c_int = 64;
pub const ma_ios_session_category_option = c_uint;
pub const ma_opensl_stream_type_default: c_int = 0;
pub const ma_opensl_stream_type_voice: c_int = 1;
pub const ma_opensl_stream_type_system: c_int = 2;
pub const ma_opensl_stream_type_ring: c_int = 3;
pub const ma_opensl_stream_type_media: c_int = 4;
pub const ma_opensl_stream_type_alarm: c_int = 5;
pub const ma_opensl_stream_type_notification: c_int = 6;
pub const ma_opensl_stream_type = c_uint;
pub const ma_opensl_recording_preset_default: c_int = 0;
pub const ma_opensl_recording_preset_generic: c_int = 1;
pub const ma_opensl_recording_preset_camcorder: c_int = 2;
pub const ma_opensl_recording_preset_voice_recognition: c_int = 3;
pub const ma_opensl_recording_preset_voice_communication: c_int = 4;
pub const ma_opensl_recording_preset_voice_unprocessed: c_int = 5;
pub const ma_opensl_recording_preset = c_uint;
pub const ma_wasapi_usage_default: c_int = 0;
pub const ma_wasapi_usage_games: c_int = 1;
pub const ma_wasapi_usage_pro_audio: c_int = 2;
pub const ma_wasapi_usage = c_uint;
pub const ma_aaudio_usage_default: c_int = 0;
pub const ma_aaudio_usage_media: c_int = 1;
pub const ma_aaudio_usage_voice_communication: c_int = 2;
pub const ma_aaudio_usage_voice_communication_signalling: c_int = 3;
pub const ma_aaudio_usage_alarm: c_int = 4;
pub const ma_aaudio_usage_notification: c_int = 5;
pub const ma_aaudio_usage_notification_ringtone: c_int = 6;
pub const ma_aaudio_usage_notification_event: c_int = 7;
pub const ma_aaudio_usage_assistance_accessibility: c_int = 8;
pub const ma_aaudio_usage_assistance_navigation_guidance: c_int = 9;
pub const ma_aaudio_usage_assistance_sonification: c_int = 10;
pub const ma_aaudio_usage_game: c_int = 11;
pub const ma_aaudio_usage_assitant: c_int = 12;
pub const ma_aaudio_usage_emergency: c_int = 13;
pub const ma_aaudio_usage_safety: c_int = 14;
pub const ma_aaudio_usage_vehicle_status: c_int = 15;
pub const ma_aaudio_usage_announcement: c_int = 16;
pub const ma_aaudio_usage = c_uint;
pub const ma_aaudio_content_type_default: c_int = 0;
pub const ma_aaudio_content_type_speech: c_int = 1;
pub const ma_aaudio_content_type_music: c_int = 2;
pub const ma_aaudio_content_type_movie: c_int = 3;
pub const ma_aaudio_content_type_sonification: c_int = 4;
pub const ma_aaudio_content_type = c_uint;
pub const ma_aaudio_input_preset_default: c_int = 0;
pub const ma_aaudio_input_preset_generic: c_int = 1;
pub const ma_aaudio_input_preset_camcorder: c_int = 2;
pub const ma_aaudio_input_preset_voice_recognition: c_int = 3;
pub const ma_aaudio_input_preset_voice_communication: c_int = 4;
pub const ma_aaudio_input_preset_unprocessed: c_int = 5;
pub const ma_aaudio_input_preset_voice_performance: c_int = 6;
pub const ma_aaudio_input_preset = c_uint;
pub const ma_aaudio_allow_capture_default: c_int = 0;
pub const ma_aaudio_allow_capture_by_all: c_int = 1;
pub const ma_aaudio_allow_capture_by_system: c_int = 2;
pub const ma_aaudio_allow_capture_by_none: c_int = 3;
pub const ma_aaudio_allowed_capture_policy = c_uint;
pub const ma_timer = extern union {
    counter: ma_int64 align(2),
    counterD: f64 align(2),
};
const union_unnamed_80 = extern union {
    i: c_int align(2),
    s: [256]u8 align(2),
    p: ?*anyopaque align(2),
};
pub const ma_device_id = extern union {
    wasapi: [64]ma_wchar_win32 align(2),
    dsound: [16]ma_uint8 align(2),
    winmm: ma_uint32 align(2),
    alsa: [256]u8 align(2),
    pulse: [256]u8 align(2),
    jack: c_int align(2),
    coreaudio: [256]u8 align(2),
    sndio: [256]u8 align(2),
    audio4: [256]u8 align(2),
    oss: [64]u8 align(2),
    aaudio: ma_int32 align(2),
    opensl: ma_uint32 align(2),
    webaudio: [32]u8 align(2),
    custom: union_unnamed_80 align(2),
    nullbackend: c_int align(2),
    pub const ma_device_id_equal = __root.ma_device_id_equal;
    pub const equal = __root.ma_device_id_equal;
};
pub extern fn ma_device_id_equal(pA: [*c]const ma_device_id, pB: [*c]const ma_device_id) ma_bool32;
const struct_unnamed_81 = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    flags: ma_uint32 align(2) = 0,
};
pub const ma_device_info = extern struct {
    id: ma_device_id align(2) = @import("std").mem.zeroes(ma_device_id),
    name: [256]u8 = @import("std").mem.zeroes([256]u8),
    isDefault: ma_bool32 align(2) = 0,
    nativeDataFormatCount: ma_uint32 align(2) = 0,
    nativeDataFormats: [64]struct_unnamed_81 = @import("std").mem.zeroes([64]struct_unnamed_81),
};
pub const ma_device_descriptor = extern struct {
    pDeviceID: [*c]const ma_device_id align(2) = null,
    shareMode: ma_share_mode align(2) = @import("std").mem.zeroes(ma_share_mode),
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    channelMap: [254]ma_channel = @import("std").mem.zeroes([254]ma_channel),
    periodSizeInFrames: ma_uint32 align(2) = 0,
    periodSizeInMilliseconds: ma_uint32 align(2) = 0,
    periodCount: ma_uint32 align(2) = 0,
    pub const ma_calculate_buffer_size_in_frames_from_descriptor = __root.ma_calculate_buffer_size_in_frames_from_descriptor;
    pub const descriptor = __root.ma_calculate_buffer_size_in_frames_from_descriptor;
};
const struct_unnamed_83 = extern struct {
    _unused: c_int align(2) = 0,
};
const struct_unnamed_84 = extern struct {
    deviceType: ma_device_type align(2) = @import("std").mem.zeroes(ma_device_type),
    pAudioClient: ?*anyopaque align(2) = null,
    ppAudioClientService: [*c]?*anyopaque align(2) = null,
    pResult: [*c]ma_result align(2) = null,
};
const struct_unnamed_85 = extern struct {
    pDevice: [*c]ma_device align(2) = null,
    deviceType: ma_device_type align(2) = @import("std").mem.zeroes(ma_device_type),
};
const union_unnamed_82 = extern union {
    quit: struct_unnamed_83,
    createAudioClient: struct_unnamed_84,
    releaseAudioClient: struct_unnamed_85,
};
pub const ma_context_command__wasapi = extern struct {
    code: c_int align(2) = 0,
    pEvent: [*c]ma_event align(2) = null,
    data: union_unnamed_82 = @import("std").mem.zeroes(union_unnamed_82),
};
pub extern fn ma_context_config_init() ma_context_config;
pub extern fn ma_context_init(backends: [*c]const ma_backend, backendCount: ma_uint32, pConfig: [*c]const ma_context_config, pContext: [*c]ma_context) ma_result;
pub extern fn ma_context_uninit(pContext: [*c]ma_context) ma_result;
pub extern fn ma_context_sizeof() usize;
pub extern fn ma_context_get_log(pContext: [*c]ma_context) [*c]ma_log;
pub extern fn ma_context_enumerate_devices(pContext: [*c]ma_context, callback: ma_enum_devices_callback_proc, pUserData: ?*anyopaque) ma_result;
pub extern fn ma_context_get_devices(pContext: [*c]ma_context, ppPlaybackDeviceInfos: [*c][*c]ma_device_info, pPlaybackDeviceCount: [*c]ma_uint32, ppCaptureDeviceInfos: [*c][*c]ma_device_info, pCaptureDeviceCount: [*c]ma_uint32) ma_result;
pub extern fn ma_context_get_device_info(pContext: [*c]ma_context, deviceType: ma_device_type, pDeviceID: [*c]const ma_device_id, pDeviceInfo: [*c]ma_device_info) ma_result;
pub extern fn ma_context_is_loopback_supported(pContext: [*c]ma_context) ma_bool32;
pub extern fn ma_device_config_init(deviceType: ma_device_type) ma_device_config;
pub extern fn ma_device_init(pContext: [*c]ma_context, pConfig: [*c]const ma_device_config, pDevice: [*c]ma_device) ma_result;
pub extern fn ma_device_init_ex(backends: [*c]const ma_backend, backendCount: ma_uint32, pContextConfig: [*c]const ma_context_config, pConfig: [*c]const ma_device_config, pDevice: [*c]ma_device) ma_result;
pub extern fn ma_device_uninit(pDevice: [*c]ma_device) void;
pub extern fn ma_device_get_context(pDevice: [*c]ma_device) [*c]ma_context;
pub extern fn ma_device_get_log(pDevice: [*c]ma_device) [*c]ma_log;
pub extern fn ma_device_get_info(pDevice: [*c]ma_device, @"type": ma_device_type, pDeviceInfo: [*c]ma_device_info) ma_result;
pub extern fn ma_device_get_name(pDevice: [*c]ma_device, @"type": ma_device_type, pName: [*c]u8, nameCap: usize, pLengthNotIncludingNullTerminator: [*c]usize) ma_result;
pub extern fn ma_device_start(pDevice: [*c]ma_device) ma_result;
pub extern fn ma_device_stop(pDevice: [*c]ma_device) ma_result;
pub extern fn ma_device_is_started(pDevice: [*c]const ma_device) ma_bool32;
pub extern fn ma_device_get_state(pDevice: [*c]const ma_device) ma_device_state;
pub extern fn ma_device_post_init(pDevice: [*c]ma_device, deviceType: ma_device_type, pPlaybackDescriptor: [*c]const ma_device_descriptor, pCaptureDescriptor: [*c]const ma_device_descriptor) ma_result;
pub extern fn ma_device_set_master_volume(pDevice: [*c]ma_device, volume: f32) ma_result;
pub extern fn ma_device_get_master_volume(pDevice: [*c]ma_device, pVolume: [*c]f32) ma_result;
pub extern fn ma_device_set_master_volume_db(pDevice: [*c]ma_device, gainDB: f32) ma_result;
pub extern fn ma_device_get_master_volume_db(pDevice: [*c]ma_device, pGainDB: [*c]f32) ma_result;
pub extern fn ma_device_handle_backend_data_callback(pDevice: [*c]ma_device, pOutput: ?*anyopaque, pInput: ?*const anyopaque, frameCount: ma_uint32) ma_result;
pub extern fn ma_calculate_buffer_size_in_frames_from_descriptor(pDescriptor: [*c]const ma_device_descriptor, nativeSampleRate: ma_uint32, performanceProfile: ma_performance_profile) ma_uint32;
pub extern fn ma_get_backend_name(backend: ma_backend) [*c]const u8;
pub extern fn ma_get_backend_from_name(pBackendName: [*c]const u8, pBackend: [*c]ma_backend) ma_result;
pub extern fn ma_is_backend_enabled(backend: ma_backend) ma_bool32;
pub extern fn ma_get_enabled_backends(pBackends: [*c]ma_backend, backendCap: usize, pBackendCount: [*c]usize) ma_result;
pub extern fn ma_is_loopback_supported(backend: ma_backend) ma_bool32;
pub extern fn ma_calculate_buffer_size_in_milliseconds_from_frames(bufferSizeInFrames: ma_uint32, sampleRate: ma_uint32) ma_uint32;
pub extern fn ma_calculate_buffer_size_in_frames_from_milliseconds(bufferSizeInMilliseconds: ma_uint32, sampleRate: ma_uint32) ma_uint32;
pub extern fn ma_copy_pcm_frames(dst: ?*anyopaque, src: ?*const anyopaque, frameCount: ma_uint64, format: ma_format, channels: ma_uint32) void;
pub extern fn ma_silence_pcm_frames(p: ?*anyopaque, frameCount: ma_uint64, format: ma_format, channels: ma_uint32) void;
pub extern fn ma_offset_pcm_frames_ptr(p: ?*anyopaque, offsetInFrames: ma_uint64, format: ma_format, channels: ma_uint32) ?*anyopaque;
pub extern fn ma_offset_pcm_frames_const_ptr(p: ?*const anyopaque, offsetInFrames: ma_uint64, format: ma_format, channels: ma_uint32) ?*const anyopaque;
pub inline fn ma_offset_pcm_frames_ptr_f32(arg_p: [*c]f32, arg_offsetInFrames: ma_uint64, arg_channels: ma_uint32) [*c]f32 {
    var p = arg_p;
    _ = &p;
    var offsetInFrames = arg_offsetInFrames;
    _ = &offsetInFrames;
    var channels = arg_channels;
    _ = &channels;
    return @ptrCast(@alignCast(ma_offset_pcm_frames_ptr(@ptrCast(@alignCast(p)), offsetInFrames, ma_format_f32, channels)));
}
pub inline fn ma_offset_pcm_frames_const_ptr_f32(arg_p: [*c]const f32, arg_offsetInFrames: ma_uint64, arg_channels: ma_uint32) [*c]const f32 {
    var p = arg_p;
    _ = &p;
    var offsetInFrames = arg_offsetInFrames;
    _ = &offsetInFrames;
    var channels = arg_channels;
    _ = &channels;
    return @ptrCast(@alignCast(ma_offset_pcm_frames_const_ptr(@ptrCast(@alignCast(p)), offsetInFrames, ma_format_f32, channels)));
}
pub extern fn ma_clip_samples_u8(pDst: [*c]ma_uint8, pSrc: [*c]const ma_int16, count: ma_uint64) void;
pub extern fn ma_clip_samples_s16(pDst: [*c]ma_int16, pSrc: [*c]const ma_int32, count: ma_uint64) void;
pub extern fn ma_clip_samples_s24(pDst: [*c]ma_uint8, pSrc: [*c]const ma_int64, count: ma_uint64) void;
pub extern fn ma_clip_samples_s32(pDst: [*c]ma_int32, pSrc: [*c]const ma_int64, count: ma_uint64) void;
pub extern fn ma_clip_samples_f32(pDst: [*c]f32, pSrc: [*c]const f32, count: ma_uint64) void;
pub extern fn ma_clip_pcm_frames(pDst: ?*anyopaque, pSrc: ?*const anyopaque, frameCount: ma_uint64, format: ma_format, channels: ma_uint32) void;
pub extern fn ma_copy_and_apply_volume_factor_u8(pSamplesOut: [*c]ma_uint8, pSamplesIn: [*c]const ma_uint8, sampleCount: ma_uint64, factor: f32) void;
pub extern fn ma_copy_and_apply_volume_factor_s16(pSamplesOut: [*c]ma_int16, pSamplesIn: [*c]const ma_int16, sampleCount: ma_uint64, factor: f32) void;
pub extern fn ma_copy_and_apply_volume_factor_s24(pSamplesOut: ?*anyopaque, pSamplesIn: ?*const anyopaque, sampleCount: ma_uint64, factor: f32) void;
pub extern fn ma_copy_and_apply_volume_factor_s32(pSamplesOut: [*c]ma_int32, pSamplesIn: [*c]const ma_int32, sampleCount: ma_uint64, factor: f32) void;
pub extern fn ma_copy_and_apply_volume_factor_f32(pSamplesOut: [*c]f32, pSamplesIn: [*c]const f32, sampleCount: ma_uint64, factor: f32) void;
pub extern fn ma_apply_volume_factor_u8(pSamples: [*c]ma_uint8, sampleCount: ma_uint64, factor: f32) void;
pub extern fn ma_apply_volume_factor_s16(pSamples: [*c]ma_int16, sampleCount: ma_uint64, factor: f32) void;
pub extern fn ma_apply_volume_factor_s24(pSamples: ?*anyopaque, sampleCount: ma_uint64, factor: f32) void;
pub extern fn ma_apply_volume_factor_s32(pSamples: [*c]ma_int32, sampleCount: ma_uint64, factor: f32) void;
pub extern fn ma_apply_volume_factor_f32(pSamples: [*c]f32, sampleCount: ma_uint64, factor: f32) void;
pub extern fn ma_copy_and_apply_volume_factor_pcm_frames_u8(pFramesOut: [*c]ma_uint8, pFramesIn: [*c]const ma_uint8, frameCount: ma_uint64, channels: ma_uint32, factor: f32) void;
pub extern fn ma_copy_and_apply_volume_factor_pcm_frames_s16(pFramesOut: [*c]ma_int16, pFramesIn: [*c]const ma_int16, frameCount: ma_uint64, channels: ma_uint32, factor: f32) void;
pub extern fn ma_copy_and_apply_volume_factor_pcm_frames_s24(pFramesOut: ?*anyopaque, pFramesIn: ?*const anyopaque, frameCount: ma_uint64, channels: ma_uint32, factor: f32) void;
pub extern fn ma_copy_and_apply_volume_factor_pcm_frames_s32(pFramesOut: [*c]ma_int32, pFramesIn: [*c]const ma_int32, frameCount: ma_uint64, channels: ma_uint32, factor: f32) void;
pub extern fn ma_copy_and_apply_volume_factor_pcm_frames_f32(pFramesOut: [*c]f32, pFramesIn: [*c]const f32, frameCount: ma_uint64, channels: ma_uint32, factor: f32) void;
pub extern fn ma_copy_and_apply_volume_factor_pcm_frames(pFramesOut: ?*anyopaque, pFramesIn: ?*const anyopaque, frameCount: ma_uint64, format: ma_format, channels: ma_uint32, factor: f32) void;
pub extern fn ma_apply_volume_factor_pcm_frames_u8(pFrames: [*c]ma_uint8, frameCount: ma_uint64, channels: ma_uint32, factor: f32) void;
pub extern fn ma_apply_volume_factor_pcm_frames_s16(pFrames: [*c]ma_int16, frameCount: ma_uint64, channels: ma_uint32, factor: f32) void;
pub extern fn ma_apply_volume_factor_pcm_frames_s24(pFrames: ?*anyopaque, frameCount: ma_uint64, channels: ma_uint32, factor: f32) void;
pub extern fn ma_apply_volume_factor_pcm_frames_s32(pFrames: [*c]ma_int32, frameCount: ma_uint64, channels: ma_uint32, factor: f32) void;
pub extern fn ma_apply_volume_factor_pcm_frames_f32(pFrames: [*c]f32, frameCount: ma_uint64, channels: ma_uint32, factor: f32) void;
pub extern fn ma_apply_volume_factor_pcm_frames(pFrames: ?*anyopaque, frameCount: ma_uint64, format: ma_format, channels: ma_uint32, factor: f32) void;
pub extern fn ma_copy_and_apply_volume_factor_per_channel_f32(pFramesOut: [*c]f32, pFramesIn: [*c]const f32, frameCount: ma_uint64, channels: ma_uint32, pChannelGains: [*c]f32) void;
pub extern fn ma_copy_and_apply_volume_and_clip_samples_u8(pDst: [*c]ma_uint8, pSrc: [*c]const ma_int16, count: ma_uint64, volume: f32) void;
pub extern fn ma_copy_and_apply_volume_and_clip_samples_s16(pDst: [*c]ma_int16, pSrc: [*c]const ma_int32, count: ma_uint64, volume: f32) void;
pub extern fn ma_copy_and_apply_volume_and_clip_samples_s24(pDst: [*c]ma_uint8, pSrc: [*c]const ma_int64, count: ma_uint64, volume: f32) void;
pub extern fn ma_copy_and_apply_volume_and_clip_samples_s32(pDst: [*c]ma_int32, pSrc: [*c]const ma_int64, count: ma_uint64, volume: f32) void;
pub extern fn ma_copy_and_apply_volume_and_clip_samples_f32(pDst: [*c]f32, pSrc: [*c]const f32, count: ma_uint64, volume: f32) void;
pub extern fn ma_copy_and_apply_volume_and_clip_pcm_frames(pDst: ?*anyopaque, pSrc: ?*const anyopaque, frameCount: ma_uint64, format: ma_format, channels: ma_uint32, volume: f32) void;
pub extern fn ma_volume_linear_to_db(factor: f32) f32;
pub extern fn ma_volume_db_to_linear(gain: f32) f32;
pub extern fn ma_mix_pcm_frames_f32(pDst: [*c]f32, pSrc: [*c]const f32, frameCount: ma_uint64, channels: ma_uint32, volume: f32) ma_result;
pub const ma_vfs = anyopaque;
pub const ma_vfs_file = ma_handle;
pub const MA_OPEN_MODE_READ: c_int = 1;
pub const MA_OPEN_MODE_WRITE: c_int = 2;
pub const ma_open_mode_flags = c_uint;
pub const ma_seek_origin_start: c_int = 0;
pub const ma_seek_origin_current: c_int = 1;
pub const ma_seek_origin_end: c_int = 2;
pub const ma_seek_origin = c_uint;
pub const ma_file_info = extern struct {
    sizeInBytes: ma_uint64 align(2) = 0,
};
pub const ma_vfs_callbacks = extern struct {
    onOpen: ?*const fn (pVFS: ?*ma_vfs, pFilePath: [*c]const u8, openMode: ma_uint32, pFile: [*c]ma_vfs_file) callconv(.c) ma_result align(2) = null,
    onOpenW: ?*const fn (pVFS: ?*ma_vfs, pFilePath: [*c]const wchar_t, openMode: ma_uint32, pFile: [*c]ma_vfs_file) callconv(.c) ma_result align(2) = null,
    onClose: ?*const fn (pVFS: ?*ma_vfs, file: ma_vfs_file) callconv(.c) ma_result align(2) = null,
    onRead: ?*const fn (pVFS: ?*ma_vfs, file: ma_vfs_file, pDst: ?*anyopaque, sizeInBytes: usize, pBytesRead: [*c]usize) callconv(.c) ma_result align(2) = null,
    onWrite: ?*const fn (pVFS: ?*ma_vfs, file: ma_vfs_file, pSrc: ?*const anyopaque, sizeInBytes: usize, pBytesWritten: [*c]usize) callconv(.c) ma_result align(2) = null,
    onSeek: ?*const fn (pVFS: ?*ma_vfs, file: ma_vfs_file, offset: ma_int64, origin: ma_seek_origin) callconv(.c) ma_result align(2) = null,
    onTell: ?*const fn (pVFS: ?*ma_vfs, file: ma_vfs_file, pCursor: [*c]ma_int64) callconv(.c) ma_result align(2) = null,
    onInfo: ?*const fn (pVFS: ?*ma_vfs, file: ma_vfs_file, pInfo: [*c]ma_file_info) callconv(.c) ma_result align(2) = null,
};
pub extern fn ma_vfs_open(pVFS: ?*ma_vfs, pFilePath: [*c]const u8, openMode: ma_uint32, pFile: [*c]ma_vfs_file) ma_result;
pub extern fn ma_vfs_open_w(pVFS: ?*ma_vfs, pFilePath: [*c]const wchar_t, openMode: ma_uint32, pFile: [*c]ma_vfs_file) ma_result;
pub extern fn ma_vfs_close(pVFS: ?*ma_vfs, file: ma_vfs_file) ma_result;
pub extern fn ma_vfs_read(pVFS: ?*ma_vfs, file: ma_vfs_file, pDst: ?*anyopaque, sizeInBytes: usize, pBytesRead: [*c]usize) ma_result;
pub extern fn ma_vfs_write(pVFS: ?*ma_vfs, file: ma_vfs_file, pSrc: ?*const anyopaque, sizeInBytes: usize, pBytesWritten: [*c]usize) ma_result;
pub extern fn ma_vfs_seek(pVFS: ?*ma_vfs, file: ma_vfs_file, offset: ma_int64, origin: ma_seek_origin) ma_result;
pub extern fn ma_vfs_tell(pVFS: ?*ma_vfs, file: ma_vfs_file, pCursor: [*c]ma_int64) ma_result;
pub extern fn ma_vfs_info(pVFS: ?*ma_vfs, file: ma_vfs_file, pInfo: [*c]ma_file_info) ma_result;
pub extern fn ma_vfs_open_and_read_file(pVFS: ?*ma_vfs, pFilePath: [*c]const u8, ppData: [*c]?*anyopaque, pSize: [*c]usize, pAllocationCallbacks: [*c]const ma_allocation_callbacks) ma_result;
pub const ma_default_vfs = extern struct {
    cb: ma_vfs_callbacks = @import("std").mem.zeroes(ma_vfs_callbacks),
    allocationCallbacks: ma_allocation_callbacks = @import("std").mem.zeroes(ma_allocation_callbacks),
    pub const ma_default_vfs_init = __root.ma_default_vfs_init;
    pub const init = __root.ma_default_vfs_init;
};
pub extern fn ma_default_vfs_init(pVFS: [*c]ma_default_vfs, pAllocationCallbacks: [*c]const ma_allocation_callbacks) ma_result;
pub const ma_read_proc = ?*const fn (pUserData: ?*anyopaque, pBufferOut: ?*anyopaque, bytesToRead: usize, pBytesRead: [*c]usize) callconv(.c) ma_result;
pub const ma_seek_proc = ?*const fn (pUserData: ?*anyopaque, offset: ma_int64, origin: ma_seek_origin) callconv(.c) ma_result;
pub const ma_tell_proc = ?*const fn (pUserData: ?*anyopaque, pCursor: [*c]ma_int64) callconv(.c) ma_result;
pub const ma_encoding_format_unknown: c_int = 0;
pub const ma_encoding_format_wav: c_int = 1;
pub const ma_encoding_format_flac: c_int = 2;
pub const ma_encoding_format_mp3: c_int = 3;
pub const ma_encoding_format_vorbis: c_int = 4;
pub const ma_encoding_format = c_uint;
pub const ma_decoder = struct_ma_decoder;
pub const ma_decoder_read_proc = ?*const fn (pDecoder: [*c]ma_decoder, pBufferOut: ?*anyopaque, bytesToRead: usize, pBytesRead: [*c]usize) callconv(.c) ma_result;
pub const ma_decoder_seek_proc = ?*const fn (pDecoder: [*c]ma_decoder, byteOffset: ma_int64, origin: ma_seek_origin) callconv(.c) ma_result;
pub const ma_decoder_tell_proc = ?*const fn (pDecoder: [*c]ma_decoder, pCursor: [*c]ma_int64) callconv(.c) ma_result;
const struct_unnamed_87 = extern struct {
    pVFS: ?*ma_vfs align(2) = null,
    file: ma_vfs_file align(2) = null,
};
const struct_unnamed_88 = extern struct {
    pData: [*c]const ma_uint8 align(2) = null,
    dataSize: usize align(2) = 0,
    currentReadPos: usize align(2) = 0,
};
const union_unnamed_86 = extern union {
    vfs: struct_unnamed_87,
    memory: struct_unnamed_88,
};
pub const struct_ma_decoder = extern struct {
    ds: ma_data_source_base align(2) = @import("std").mem.zeroes(ma_data_source_base),
    pBackend: ?*ma_data_source align(2) = null,
    pBackendVTable: [*c]const ma_decoding_backend_vtable align(2) = null,
    pBackendUserData: ?*anyopaque align(2) = null,
    onRead: ma_decoder_read_proc align(2) = null,
    onSeek: ma_decoder_seek_proc align(2) = null,
    onTell: ma_decoder_tell_proc align(2) = null,
    pUserData: ?*anyopaque align(2) = null,
    readPointerInPCMFrames: ma_uint64 align(2) = 0,
    outputFormat: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    outputChannels: ma_uint32 align(2) = 0,
    outputSampleRate: ma_uint32 align(2) = 0,
    converter: ma_data_converter = @import("std").mem.zeroes(ma_data_converter),
    pInputCache: ?*anyopaque align(2) = null,
    inputCacheCap: ma_uint64 align(2) = 0,
    inputCacheConsumed: ma_uint64 align(2) = 0,
    inputCacheRemaining: ma_uint64 align(2) = 0,
    allocationCallbacks: ma_allocation_callbacks = @import("std").mem.zeroes(ma_allocation_callbacks),
    data: union_unnamed_86 = @import("std").mem.zeroes(union_unnamed_86),
    pub const ma_decoder_uninit = __root.ma_decoder_uninit;
    pub const ma_decoder_read_pcm_frames = __root.ma_decoder_read_pcm_frames;
    pub const ma_decoder_seek_to_pcm_frame = __root.ma_decoder_seek_to_pcm_frame;
    pub const ma_decoder_get_data_format = __root.ma_decoder_get_data_format;
    pub const ma_decoder_get_cursor_in_pcm_frames = __root.ma_decoder_get_cursor_in_pcm_frames;
    pub const ma_decoder_get_length_in_pcm_frames = __root.ma_decoder_get_length_in_pcm_frames;
    pub const ma_decoder_get_available_frames = __root.ma_decoder_get_available_frames;
    pub const uninit = __root.ma_decoder_uninit;
    pub const read_pcm_frames = __root.ma_decoder_read_pcm_frames;
    pub const seek_to_pcm_frame = __root.ma_decoder_seek_to_pcm_frame;
    pub const get_data_format = __root.ma_decoder_get_data_format;
    pub const get_cursor_in_pcm_frames = __root.ma_decoder_get_cursor_in_pcm_frames;
    pub const get_length_in_pcm_frames = __root.ma_decoder_get_length_in_pcm_frames;
    pub const get_available_frames = __root.ma_decoder_get_available_frames;
};
pub const ma_decoding_backend_config = extern struct {
    preferredFormat: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    seekPointCount: ma_uint32 align(2) = 0,
};
pub extern fn ma_decoding_backend_config_init(preferredFormat: ma_format, seekPointCount: ma_uint32) ma_decoding_backend_config;
pub const ma_decoding_backend_vtable = extern struct {
    onInit: ?*const fn (pUserData: ?*anyopaque, onRead: ma_read_proc, onSeek: ma_seek_proc, onTell: ma_tell_proc, pReadSeekTellUserData: ?*anyopaque, pConfig: [*c]const ma_decoding_backend_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, ppBackend: [*c]?*ma_data_source) callconv(.c) ma_result align(2) = null,
    onInitFile: ?*const fn (pUserData: ?*anyopaque, pFilePath: [*c]const u8, pConfig: [*c]const ma_decoding_backend_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, ppBackend: [*c]?*ma_data_source) callconv(.c) ma_result align(2) = null,
    onInitFileW: ?*const fn (pUserData: ?*anyopaque, pFilePath: [*c]const wchar_t, pConfig: [*c]const ma_decoding_backend_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, ppBackend: [*c]?*ma_data_source) callconv(.c) ma_result align(2) = null,
    onInitMemory: ?*const fn (pUserData: ?*anyopaque, pData: ?*const anyopaque, dataSize: usize, pConfig: [*c]const ma_decoding_backend_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, ppBackend: [*c]?*ma_data_source) callconv(.c) ma_result align(2) = null,
    onUninit: ?*const fn (pUserData: ?*anyopaque, pBackend: ?*ma_data_source, pAllocationCallbacks: [*c]const ma_allocation_callbacks) callconv(.c) void align(2) = null,
};
pub const ma_decoder_config = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    pChannelMap: [*c]ma_channel align(2) = null,
    channelMixMode: ma_channel_mix_mode align(2) = @import("std").mem.zeroes(ma_channel_mix_mode),
    ditherMode: ma_dither_mode align(2) = @import("std").mem.zeroes(ma_dither_mode),
    resampling: ma_resampler_config = @import("std").mem.zeroes(ma_resampler_config),
    allocationCallbacks: ma_allocation_callbacks = @import("std").mem.zeroes(ma_allocation_callbacks),
    encodingFormat: ma_encoding_format align(2) = @import("std").mem.zeroes(ma_encoding_format),
    seekPointCount: ma_uint32 align(2) = 0,
    ppCustomBackendVTables: [*c][*c]ma_decoding_backend_vtable align(2) = null,
    customBackendCount: ma_uint32 align(2) = 0,
    pCustomBackendUserData: ?*anyopaque align(2) = null,
};
pub extern fn ma_decoder_config_init(outputFormat: ma_format, outputChannels: ma_uint32, outputSampleRate: ma_uint32) ma_decoder_config;
pub extern fn ma_decoder_config_init_default() ma_decoder_config;
pub extern fn ma_decoder_init(onRead: ma_decoder_read_proc, onSeek: ma_decoder_seek_proc, pUserData: ?*anyopaque, pConfig: [*c]const ma_decoder_config, pDecoder: [*c]ma_decoder) ma_result;
pub extern fn ma_decoder_init_memory(pData: ?*const anyopaque, dataSize: usize, pConfig: [*c]const ma_decoder_config, pDecoder: [*c]ma_decoder) ma_result;
pub extern fn ma_decoder_init_vfs(pVFS: ?*ma_vfs, pFilePath: [*c]const u8, pConfig: [*c]const ma_decoder_config, pDecoder: [*c]ma_decoder) ma_result;
pub extern fn ma_decoder_init_vfs_w(pVFS: ?*ma_vfs, pFilePath: [*c]const wchar_t, pConfig: [*c]const ma_decoder_config, pDecoder: [*c]ma_decoder) ma_result;
pub extern fn ma_decoder_init_file(pFilePath: [*c]const u8, pConfig: [*c]const ma_decoder_config, pDecoder: [*c]ma_decoder) ma_result;
pub extern fn ma_decoder_init_file_w(pFilePath: [*c]const wchar_t, pConfig: [*c]const ma_decoder_config, pDecoder: [*c]ma_decoder) ma_result;
pub extern fn ma_decoder_uninit(pDecoder: [*c]ma_decoder) ma_result;
pub extern fn ma_decoder_read_pcm_frames(pDecoder: [*c]ma_decoder, pFramesOut: ?*anyopaque, frameCount: ma_uint64, pFramesRead: [*c]ma_uint64) ma_result;
pub extern fn ma_decoder_seek_to_pcm_frame(pDecoder: [*c]ma_decoder, frameIndex: ma_uint64) ma_result;
pub extern fn ma_decoder_get_data_format(pDecoder: [*c]ma_decoder, pFormat: [*c]ma_format, pChannels: [*c]ma_uint32, pSampleRate: [*c]ma_uint32, pChannelMap: [*c]ma_channel, channelMapCap: usize) ma_result;
pub extern fn ma_decoder_get_cursor_in_pcm_frames(pDecoder: [*c]ma_decoder, pCursor: [*c]ma_uint64) ma_result;
pub extern fn ma_decoder_get_length_in_pcm_frames(pDecoder: [*c]ma_decoder, pLength: [*c]ma_uint64) ma_result;
pub extern fn ma_decoder_get_available_frames(pDecoder: [*c]ma_decoder, pAvailableFrames: [*c]ma_uint64) ma_result;
pub extern fn ma_decode_from_vfs(pVFS: ?*ma_vfs, pFilePath: [*c]const u8, pConfig: [*c]ma_decoder_config, pFrameCountOut: [*c]ma_uint64, ppPCMFramesOut: [*c]?*anyopaque) ma_result;
pub extern fn ma_decode_file(pFilePath: [*c]const u8, pConfig: [*c]ma_decoder_config, pFrameCountOut: [*c]ma_uint64, ppPCMFramesOut: [*c]?*anyopaque) ma_result;
pub extern fn ma_decode_memory(pData: ?*const anyopaque, dataSize: usize, pConfig: [*c]ma_decoder_config, pFrameCountOut: [*c]ma_uint64, ppPCMFramesOut: [*c]?*anyopaque) ma_result;
pub const ma_encoder = struct_ma_encoder;
pub const ma_encoder_write_proc = ?*const fn (pEncoder: [*c]ma_encoder, pBufferIn: ?*const anyopaque, bytesToWrite: usize, pBytesWritten: [*c]usize) callconv(.c) ma_result;
pub const ma_encoder_seek_proc = ?*const fn (pEncoder: [*c]ma_encoder, offset: ma_int64, origin: ma_seek_origin) callconv(.c) ma_result;
pub const ma_encoder_init_proc = ?*const fn (pEncoder: [*c]ma_encoder) callconv(.c) ma_result;
pub const ma_encoder_uninit_proc = ?*const fn (pEncoder: [*c]ma_encoder) callconv(.c) void;
pub const ma_encoder_write_pcm_frames_proc = ?*const fn (pEncoder: [*c]ma_encoder, pFramesIn: ?*const anyopaque, frameCount: ma_uint64, pFramesWritten: [*c]ma_uint64) callconv(.c) ma_result;
const struct_unnamed_90 = extern struct {
    pVFS: ?*ma_vfs align(2) = null,
    file: ma_vfs_file align(2) = null,
};
const union_unnamed_89 = extern union {
    vfs: struct_unnamed_90,
};
pub const struct_ma_encoder = extern struct {
    config: ma_encoder_config align(2) = @import("std").mem.zeroes(ma_encoder_config),
    onWrite: ma_encoder_write_proc align(2) = null,
    onSeek: ma_encoder_seek_proc align(2) = null,
    onInit: ma_encoder_init_proc align(2) = null,
    onUninit: ma_encoder_uninit_proc align(2) = null,
    onWritePCMFrames: ma_encoder_write_pcm_frames_proc align(2) = null,
    pUserData: ?*anyopaque align(2) = null,
    pInternalEncoder: ?*anyopaque align(2) = null,
    data: union_unnamed_89 = @import("std").mem.zeroes(union_unnamed_89),
    pub const ma_encoder_uninit = __root.ma_encoder_uninit;
    pub const ma_encoder_write_pcm_frames = __root.ma_encoder_write_pcm_frames;
    pub const uninit = __root.ma_encoder_uninit;
    pub const write_pcm_frames = __root.ma_encoder_write_pcm_frames;
};
pub const ma_encoder_config = extern struct {
    encodingFormat: ma_encoding_format align(2) = @import("std").mem.zeroes(ma_encoding_format),
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    allocationCallbacks: ma_allocation_callbacks = @import("std").mem.zeroes(ma_allocation_callbacks),
};
pub extern fn ma_encoder_config_init(encodingFormat: ma_encoding_format, format: ma_format, channels: ma_uint32, sampleRate: ma_uint32) ma_encoder_config;
pub extern fn ma_encoder_init(onWrite: ma_encoder_write_proc, onSeek: ma_encoder_seek_proc, pUserData: ?*anyopaque, pConfig: [*c]const ma_encoder_config, pEncoder: [*c]ma_encoder) ma_result;
pub extern fn ma_encoder_init_vfs(pVFS: ?*ma_vfs, pFilePath: [*c]const u8, pConfig: [*c]const ma_encoder_config, pEncoder: [*c]ma_encoder) ma_result;
pub extern fn ma_encoder_init_vfs_w(pVFS: ?*ma_vfs, pFilePath: [*c]const wchar_t, pConfig: [*c]const ma_encoder_config, pEncoder: [*c]ma_encoder) ma_result;
pub extern fn ma_encoder_init_file(pFilePath: [*c]const u8, pConfig: [*c]const ma_encoder_config, pEncoder: [*c]ma_encoder) ma_result;
pub extern fn ma_encoder_init_file_w(pFilePath: [*c]const wchar_t, pConfig: [*c]const ma_encoder_config, pEncoder: [*c]ma_encoder) ma_result;
pub extern fn ma_encoder_uninit(pEncoder: [*c]ma_encoder) void;
pub extern fn ma_encoder_write_pcm_frames(pEncoder: [*c]ma_encoder, pFramesIn: ?*const anyopaque, frameCount: ma_uint64, pFramesWritten: [*c]ma_uint64) ma_result;
pub const ma_waveform_type_sine: c_int = 0;
pub const ma_waveform_type_square: c_int = 1;
pub const ma_waveform_type_triangle: c_int = 2;
pub const ma_waveform_type_sawtooth: c_int = 3;
pub const ma_waveform_type = c_uint;
pub const ma_waveform_config = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    type: ma_waveform_type align(2) = @import("std").mem.zeroes(ma_waveform_type),
    amplitude: f64 align(2) = 0,
    frequency: f64 align(2) = 0,
    pub const ma_waveform_init = __root.ma_waveform_init;
    pub const init = __root.ma_waveform_init;
};
pub extern fn ma_waveform_config_init(format: ma_format, channels: ma_uint32, sampleRate: ma_uint32, @"type": ma_waveform_type, amplitude: f64, frequency: f64) ma_waveform_config;
pub const ma_waveform = extern struct {
    ds: ma_data_source_base align(2) = @import("std").mem.zeroes(ma_data_source_base),
    config: ma_waveform_config = @import("std").mem.zeroes(ma_waveform_config),
    advance: f64 align(2) = 0,
    time: f64 align(2) = 0,
    pub const ma_waveform_uninit = __root.ma_waveform_uninit;
    pub const ma_waveform_read_pcm_frames = __root.ma_waveform_read_pcm_frames;
    pub const ma_waveform_seek_to_pcm_frame = __root.ma_waveform_seek_to_pcm_frame;
    pub const ma_waveform_set_amplitude = __root.ma_waveform_set_amplitude;
    pub const ma_waveform_set_frequency = __root.ma_waveform_set_frequency;
    pub const ma_waveform_set_type = __root.ma_waveform_set_type;
    pub const ma_waveform_set_sample_rate = __root.ma_waveform_set_sample_rate;
    pub const uninit = __root.ma_waveform_uninit;
    pub const read_pcm_frames = __root.ma_waveform_read_pcm_frames;
    pub const seek_to_pcm_frame = __root.ma_waveform_seek_to_pcm_frame;
    pub const set_amplitude = __root.ma_waveform_set_amplitude;
    pub const set_frequency = __root.ma_waveform_set_frequency;
    pub const set_type = __root.ma_waveform_set_type;
    pub const set_sample_rate = __root.ma_waveform_set_sample_rate;
};
pub extern fn ma_waveform_init(pConfig: [*c]const ma_waveform_config, pWaveform: [*c]ma_waveform) ma_result;
pub extern fn ma_waveform_uninit(pWaveform: [*c]ma_waveform) void;
pub extern fn ma_waveform_read_pcm_frames(pWaveform: [*c]ma_waveform, pFramesOut: ?*anyopaque, frameCount: ma_uint64, pFramesRead: [*c]ma_uint64) ma_result;
pub extern fn ma_waveform_seek_to_pcm_frame(pWaveform: [*c]ma_waveform, frameIndex: ma_uint64) ma_result;
pub extern fn ma_waveform_set_amplitude(pWaveform: [*c]ma_waveform, amplitude: f64) ma_result;
pub extern fn ma_waveform_set_frequency(pWaveform: [*c]ma_waveform, frequency: f64) ma_result;
pub extern fn ma_waveform_set_type(pWaveform: [*c]ma_waveform, @"type": ma_waveform_type) ma_result;
pub extern fn ma_waveform_set_sample_rate(pWaveform: [*c]ma_waveform, sampleRate: ma_uint32) ma_result;
pub const ma_pulsewave_config = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    dutyCycle: f64 align(2) = 0,
    amplitude: f64 align(2) = 0,
    frequency: f64 align(2) = 0,
    pub const ma_pulsewave_init = __root.ma_pulsewave_init;
    pub const init = __root.ma_pulsewave_init;
};
pub extern fn ma_pulsewave_config_init(format: ma_format, channels: ma_uint32, sampleRate: ma_uint32, dutyCycle: f64, amplitude: f64, frequency: f64) ma_pulsewave_config;
pub const ma_pulsewave = extern struct {
    waveform: ma_waveform = @import("std").mem.zeroes(ma_waveform),
    config: ma_pulsewave_config = @import("std").mem.zeroes(ma_pulsewave_config),
    pub const ma_pulsewave_uninit = __root.ma_pulsewave_uninit;
    pub const ma_pulsewave_read_pcm_frames = __root.ma_pulsewave_read_pcm_frames;
    pub const ma_pulsewave_seek_to_pcm_frame = __root.ma_pulsewave_seek_to_pcm_frame;
    pub const ma_pulsewave_set_amplitude = __root.ma_pulsewave_set_amplitude;
    pub const ma_pulsewave_set_frequency = __root.ma_pulsewave_set_frequency;
    pub const ma_pulsewave_set_sample_rate = __root.ma_pulsewave_set_sample_rate;
    pub const ma_pulsewave_set_duty_cycle = __root.ma_pulsewave_set_duty_cycle;
    pub const uninit = __root.ma_pulsewave_uninit;
    pub const read_pcm_frames = __root.ma_pulsewave_read_pcm_frames;
    pub const seek_to_pcm_frame = __root.ma_pulsewave_seek_to_pcm_frame;
    pub const set_amplitude = __root.ma_pulsewave_set_amplitude;
    pub const set_frequency = __root.ma_pulsewave_set_frequency;
    pub const set_sample_rate = __root.ma_pulsewave_set_sample_rate;
    pub const set_duty_cycle = __root.ma_pulsewave_set_duty_cycle;
};
pub extern fn ma_pulsewave_init(pConfig: [*c]const ma_pulsewave_config, pWaveform: [*c]ma_pulsewave) ma_result;
pub extern fn ma_pulsewave_uninit(pWaveform: [*c]ma_pulsewave) void;
pub extern fn ma_pulsewave_read_pcm_frames(pWaveform: [*c]ma_pulsewave, pFramesOut: ?*anyopaque, frameCount: ma_uint64, pFramesRead: [*c]ma_uint64) ma_result;
pub extern fn ma_pulsewave_seek_to_pcm_frame(pWaveform: [*c]ma_pulsewave, frameIndex: ma_uint64) ma_result;
pub extern fn ma_pulsewave_set_amplitude(pWaveform: [*c]ma_pulsewave, amplitude: f64) ma_result;
pub extern fn ma_pulsewave_set_frequency(pWaveform: [*c]ma_pulsewave, frequency: f64) ma_result;
pub extern fn ma_pulsewave_set_sample_rate(pWaveform: [*c]ma_pulsewave, sampleRate: ma_uint32) ma_result;
pub extern fn ma_pulsewave_set_duty_cycle(pWaveform: [*c]ma_pulsewave, dutyCycle: f64) ma_result;
pub const ma_noise_type_white: c_int = 0;
pub const ma_noise_type_pink: c_int = 1;
pub const ma_noise_type_brownian: c_int = 2;
pub const ma_noise_type = c_uint;
pub const ma_noise_config = extern struct {
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    type: ma_noise_type align(2) = @import("std").mem.zeroes(ma_noise_type),
    seed: ma_int32 align(2) = 0,
    amplitude: f64 align(2) = 0,
    duplicateChannels: ma_bool32 align(2) = 0,
    pub const ma_noise_get_heap_size = __root.ma_noise_get_heap_size;
    pub const ma_noise_init_preallocated = __root.ma_noise_init_preallocated;
    pub const ma_noise_init = __root.ma_noise_init;
    pub const size = __root.ma_noise_get_heap_size;
    pub const preallocated = __root.ma_noise_init_preallocated;
    pub const init = __root.ma_noise_init;
};
pub extern fn ma_noise_config_init(format: ma_format, channels: ma_uint32, @"type": ma_noise_type, seed: ma_int32, amplitude: f64) ma_noise_config;
const struct_unnamed_92 = extern struct {
    bin: [*c][*c]f64 align(2) = null,
    accumulation: [*c]f64 align(2) = null,
    counter: [*c]ma_uint32 align(2) = null,
};
const struct_unnamed_93 = extern struct {
    accumulation: [*c]f64 align(2) = null,
};
const union_unnamed_91 = extern union {
    pink: struct_unnamed_92,
    brownian: struct_unnamed_93,
};
pub const ma_noise = extern struct {
    ds: ma_data_source_base align(2) = @import("std").mem.zeroes(ma_data_source_base),
    config: ma_noise_config = @import("std").mem.zeroes(ma_noise_config),
    lcg: ma_lcg = @import("std").mem.zeroes(ma_lcg),
    state: union_unnamed_91 = @import("std").mem.zeroes(union_unnamed_91),
    _pHeap: ?*anyopaque align(2) = null,
    _ownsHeap: ma_bool32 align(2) = 0,
    pub const ma_noise_uninit = __root.ma_noise_uninit;
    pub const ma_noise_read_pcm_frames = __root.ma_noise_read_pcm_frames;
    pub const ma_noise_set_amplitude = __root.ma_noise_set_amplitude;
    pub const ma_noise_set_seed = __root.ma_noise_set_seed;
    pub const ma_noise_set_type = __root.ma_noise_set_type;
    pub const uninit = __root.ma_noise_uninit;
    pub const read_pcm_frames = __root.ma_noise_read_pcm_frames;
    pub const set_amplitude = __root.ma_noise_set_amplitude;
    pub const set_seed = __root.ma_noise_set_seed;
    pub const set_type = __root.ma_noise_set_type;
};
pub extern fn ma_noise_get_heap_size(pConfig: [*c]const ma_noise_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_noise_init_preallocated(pConfig: [*c]const ma_noise_config, pHeap: ?*anyopaque, pNoise: [*c]ma_noise) ma_result;
pub extern fn ma_noise_init(pConfig: [*c]const ma_noise_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pNoise: [*c]ma_noise) ma_result;
pub extern fn ma_noise_uninit(pNoise: [*c]ma_noise, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_noise_read_pcm_frames(pNoise: [*c]ma_noise, pFramesOut: ?*anyopaque, frameCount: ma_uint64, pFramesRead: [*c]ma_uint64) ma_result;
pub extern fn ma_noise_set_amplitude(pNoise: [*c]ma_noise, amplitude: f64) ma_result;
pub extern fn ma_noise_set_seed(pNoise: [*c]ma_noise, seed: ma_int32) ma_result;
pub extern fn ma_noise_set_type(pNoise: [*c]ma_noise, @"type": ma_noise_type) ma_result;
pub const struct_ma_resource_manager_data_buffer_node = extern struct {
    hashedName32: ma_uint32 align(2) = 0,
    refCount: ma_uint32 align(2) = 0,
    result: ma_result align(2) = @import("std").mem.zeroes(ma_result),
    executionCounter: ma_uint32 align(2) = 0,
    executionPointer: ma_uint32 align(2) = 0,
    isDataOwnedByResourceManager: ma_bool32 align(2) = 0,
    data: ma_resource_manager_data_supply = @import("std").mem.zeroes(ma_resource_manager_data_supply),
    pParent: [*c]ma_resource_manager_data_buffer_node align(2) = null,
    pChildLo: [*c]ma_resource_manager_data_buffer_node align(2) = null,
    pChildHi: [*c]ma_resource_manager_data_buffer_node align(2) = null,
};
pub const ma_resource_manager_data_buffer_node = struct_ma_resource_manager_data_buffer_node;
pub const struct_ma_resource_manager = extern struct {
    config: ma_resource_manager_config align(2) = @import("std").mem.zeroes(ma_resource_manager_config),
    pRootDataBufferNode: [*c]ma_resource_manager_data_buffer_node align(2) = null,
    dataBufferBSTLock: ma_mutex align(2) = @import("std").mem.zeroes(ma_mutex),
    jobThreads: [64]ma_thread align(2) = @import("std").mem.zeroes([64]ma_thread),
    jobQueue: ma_job_queue = @import("std").mem.zeroes(ma_job_queue),
    defaultVFS: ma_default_vfs = @import("std").mem.zeroes(ma_default_vfs),
    log: ma_log = @import("std").mem.zeroes(ma_log),
    pub const ma_resource_manager_uninit = __root.ma_resource_manager_uninit;
    pub const ma_resource_manager_get_log = __root.ma_resource_manager_get_log;
    pub const ma_resource_manager_register_file = __root.ma_resource_manager_register_file;
    pub const ma_resource_manager_register_file_w = __root.ma_resource_manager_register_file_w;
    pub const ma_resource_manager_register_decoded_data = __root.ma_resource_manager_register_decoded_data;
    pub const ma_resource_manager_register_decoded_data_w = __root.ma_resource_manager_register_decoded_data_w;
    pub const ma_resource_manager_register_encoded_data = __root.ma_resource_manager_register_encoded_data;
    pub const ma_resource_manager_register_encoded_data_w = __root.ma_resource_manager_register_encoded_data_w;
    pub const ma_resource_manager_unregister_file = __root.ma_resource_manager_unregister_file;
    pub const ma_resource_manager_unregister_file_w = __root.ma_resource_manager_unregister_file_w;
    pub const ma_resource_manager_unregister_data = __root.ma_resource_manager_unregister_data;
    pub const ma_resource_manager_unregister_data_w = __root.ma_resource_manager_unregister_data_w;
    pub const ma_resource_manager_data_buffer_init_ex = __root.ma_resource_manager_data_buffer_init_ex;
    pub const ma_resource_manager_data_buffer_init = __root.ma_resource_manager_data_buffer_init;
    pub const ma_resource_manager_data_buffer_init_w = __root.ma_resource_manager_data_buffer_init_w;
    pub const ma_resource_manager_data_buffer_init_copy = __root.ma_resource_manager_data_buffer_init_copy;
    pub const ma_resource_manager_data_stream_init_ex = __root.ma_resource_manager_data_stream_init_ex;
    pub const ma_resource_manager_data_stream_init = __root.ma_resource_manager_data_stream_init;
    pub const ma_resource_manager_data_stream_init_w = __root.ma_resource_manager_data_stream_init_w;
    pub const ma_resource_manager_data_source_init_ex = __root.ma_resource_manager_data_source_init_ex;
    pub const ma_resource_manager_data_source_init = __root.ma_resource_manager_data_source_init;
    pub const ma_resource_manager_data_source_init_w = __root.ma_resource_manager_data_source_init_w;
    pub const ma_resource_manager_data_source_init_copy = __root.ma_resource_manager_data_source_init_copy;
    pub const ma_resource_manager_post_job = __root.ma_resource_manager_post_job;
    pub const ma_resource_manager_post_job_quit = __root.ma_resource_manager_post_job_quit;
    pub const ma_resource_manager_next_job = __root.ma_resource_manager_next_job;
    pub const ma_resource_manager_process_job = __root.ma_resource_manager_process_job;
    pub const ma_resource_manager_process_next_job = __root.ma_resource_manager_process_next_job;
    pub const uninit = __root.ma_resource_manager_uninit;
    pub const get_log = __root.ma_resource_manager_get_log;
    pub const register_file = __root.ma_resource_manager_register_file;
    pub const register_file_w = __root.ma_resource_manager_register_file_w;
    pub const register_decoded_data = __root.ma_resource_manager_register_decoded_data;
    pub const register_decoded_data_w = __root.ma_resource_manager_register_decoded_data_w;
    pub const register_encoded_data = __root.ma_resource_manager_register_encoded_data;
    pub const register_encoded_data_w = __root.ma_resource_manager_register_encoded_data_w;
    pub const unregister_file = __root.ma_resource_manager_unregister_file;
    pub const unregister_file_w = __root.ma_resource_manager_unregister_file_w;
    pub const unregister_data = __root.ma_resource_manager_unregister_data;
    pub const unregister_data_w = __root.ma_resource_manager_unregister_data_w;
    pub const data_buffer_init_ex = __root.ma_resource_manager_data_buffer_init_ex;
    pub const data_buffer_init = __root.ma_resource_manager_data_buffer_init;
    pub const data_buffer_init_w = __root.ma_resource_manager_data_buffer_init_w;
    pub const data_buffer_init_copy = __root.ma_resource_manager_data_buffer_init_copy;
    pub const data_stream_init_ex = __root.ma_resource_manager_data_stream_init_ex;
    pub const data_stream_init = __root.ma_resource_manager_data_stream_init;
    pub const data_stream_init_w = __root.ma_resource_manager_data_stream_init_w;
    pub const data_source_init_ex = __root.ma_resource_manager_data_source_init_ex;
    pub const data_source_init = __root.ma_resource_manager_data_source_init;
    pub const data_source_init_w = __root.ma_resource_manager_data_source_init_w;
    pub const data_source_init_copy = __root.ma_resource_manager_data_source_init_copy;
    pub const post_job = __root.ma_resource_manager_post_job;
    pub const post_job_quit = __root.ma_resource_manager_post_job_quit;
    pub const next_job = __root.ma_resource_manager_next_job;
    pub const process_job = __root.ma_resource_manager_process_job;
    pub const process_next_job = __root.ma_resource_manager_process_next_job;
};
pub const ma_resource_manager = struct_ma_resource_manager;
const union_unnamed_94 = extern union {
    decoder: ma_decoder,
    buffer: ma_audio_buffer,
    pagedBuffer: ma_paged_audio_buffer,
};
pub const struct_ma_resource_manager_data_buffer = extern struct {
    ds: ma_data_source_base align(2) = @import("std").mem.zeroes(ma_data_source_base),
    pResourceManager: [*c]ma_resource_manager align(2) = null,
    pNode: [*c]ma_resource_manager_data_buffer_node align(2) = null,
    flags: ma_uint32 align(2) = 0,
    executionCounter: ma_uint32 align(2) = 0,
    executionPointer: ma_uint32 align(2) = 0,
    seekTargetInPCMFrames: ma_uint64 align(2) = 0,
    seekToCursorOnNextRead: ma_bool32 align(2) = 0,
    result: ma_result align(2) = @import("std").mem.zeroes(ma_result),
    isLooping: ma_bool32 align(2) = 0,
    isConnectorInitialized: ma_atomic_bool32 = @import("std").mem.zeroes(ma_atomic_bool32),
    connector: union_unnamed_94 = @import("std").mem.zeroes(union_unnamed_94),
    pub const ma_resource_manager_data_buffer_uninit = __root.ma_resource_manager_data_buffer_uninit;
    pub const ma_resource_manager_data_buffer_read_pcm_frames = __root.ma_resource_manager_data_buffer_read_pcm_frames;
    pub const ma_resource_manager_data_buffer_seek_to_pcm_frame = __root.ma_resource_manager_data_buffer_seek_to_pcm_frame;
    pub const ma_resource_manager_data_buffer_get_data_format = __root.ma_resource_manager_data_buffer_get_data_format;
    pub const ma_resource_manager_data_buffer_get_cursor_in_pcm_frames = __root.ma_resource_manager_data_buffer_get_cursor_in_pcm_frames;
    pub const ma_resource_manager_data_buffer_get_length_in_pcm_frames = __root.ma_resource_manager_data_buffer_get_length_in_pcm_frames;
    pub const ma_resource_manager_data_buffer_result = __root.ma_resource_manager_data_buffer_result;
    pub const ma_resource_manager_data_buffer_set_looping = __root.ma_resource_manager_data_buffer_set_looping;
    pub const ma_resource_manager_data_buffer_is_looping = __root.ma_resource_manager_data_buffer_is_looping;
    pub const ma_resource_manager_data_buffer_get_available_frames = __root.ma_resource_manager_data_buffer_get_available_frames;
    pub const uninit = __root.ma_resource_manager_data_buffer_uninit;
    pub const read_pcm_frames = __root.ma_resource_manager_data_buffer_read_pcm_frames;
    pub const seek_to_pcm_frame = __root.ma_resource_manager_data_buffer_seek_to_pcm_frame;
    pub const get_data_format = __root.ma_resource_manager_data_buffer_get_data_format;
    pub const get_cursor_in_pcm_frames = __root.ma_resource_manager_data_buffer_get_cursor_in_pcm_frames;
    pub const get_length_in_pcm_frames = __root.ma_resource_manager_data_buffer_get_length_in_pcm_frames;
    pub const set_looping = __root.ma_resource_manager_data_buffer_set_looping;
    pub const is_looping = __root.ma_resource_manager_data_buffer_is_looping;
    pub const get_available_frames = __root.ma_resource_manager_data_buffer_get_available_frames;
};
pub const ma_resource_manager_data_buffer = struct_ma_resource_manager_data_buffer;
pub const struct_ma_resource_manager_data_stream = extern struct {
    ds: ma_data_source_base align(2) = @import("std").mem.zeroes(ma_data_source_base),
    pResourceManager: [*c]ma_resource_manager align(2) = null,
    flags: ma_uint32 align(2) = 0,
    decoder: ma_decoder = @import("std").mem.zeroes(ma_decoder),
    isDecoderInitialized: ma_bool32 align(2) = 0,
    totalLengthInPCMFrames: ma_uint64 align(1) = 0,
    relativeCursor: ma_uint32 align(2) = 0,
    absoluteCursor: ma_uint64 align(2) = 0,
    currentPageIndex: ma_uint32 align(2) = 0,
    executionCounter: ma_uint32 align(2) = 0,
    executionPointer: ma_uint32 align(2) = 0,
    isLooping: ma_bool32 align(2) = 0,
    pPageData: ?*anyopaque align(2) = null,
    pageFrameCount: [2]ma_uint32 align(2) = @import("std").mem.zeroes([2]ma_uint32),
    result: ma_result align(2) = @import("std").mem.zeroes(ma_result),
    isDecoderAtEnd: ma_bool32 align(2) = 0,
    isPageValid: [2]ma_bool32 align(2) = @import("std").mem.zeroes([2]ma_bool32),
    seekCounter: ma_bool32 align(2) = 0,
    pub const ma_resource_manager_data_stream_uninit = __root.ma_resource_manager_data_stream_uninit;
    pub const ma_resource_manager_data_stream_read_pcm_frames = __root.ma_resource_manager_data_stream_read_pcm_frames;
    pub const ma_resource_manager_data_stream_seek_to_pcm_frame = __root.ma_resource_manager_data_stream_seek_to_pcm_frame;
    pub const ma_resource_manager_data_stream_get_data_format = __root.ma_resource_manager_data_stream_get_data_format;
    pub const ma_resource_manager_data_stream_get_cursor_in_pcm_frames = __root.ma_resource_manager_data_stream_get_cursor_in_pcm_frames;
    pub const ma_resource_manager_data_stream_get_length_in_pcm_frames = __root.ma_resource_manager_data_stream_get_length_in_pcm_frames;
    pub const ma_resource_manager_data_stream_result = __root.ma_resource_manager_data_stream_result;
    pub const ma_resource_manager_data_stream_set_looping = __root.ma_resource_manager_data_stream_set_looping;
    pub const ma_resource_manager_data_stream_is_looping = __root.ma_resource_manager_data_stream_is_looping;
    pub const ma_resource_manager_data_stream_get_available_frames = __root.ma_resource_manager_data_stream_get_available_frames;
    pub const uninit = __root.ma_resource_manager_data_stream_uninit;
    pub const read_pcm_frames = __root.ma_resource_manager_data_stream_read_pcm_frames;
    pub const seek_to_pcm_frame = __root.ma_resource_manager_data_stream_seek_to_pcm_frame;
    pub const get_data_format = __root.ma_resource_manager_data_stream_get_data_format;
    pub const get_cursor_in_pcm_frames = __root.ma_resource_manager_data_stream_get_cursor_in_pcm_frames;
    pub const get_length_in_pcm_frames = __root.ma_resource_manager_data_stream_get_length_in_pcm_frames;
    pub const set_looping = __root.ma_resource_manager_data_stream_set_looping;
    pub const is_looping = __root.ma_resource_manager_data_stream_is_looping;
    pub const get_available_frames = __root.ma_resource_manager_data_stream_get_available_frames;
};
pub const ma_resource_manager_data_stream = struct_ma_resource_manager_data_stream;
const union_unnamed_95 = extern union {
    buffer: ma_resource_manager_data_buffer,
    stream: ma_resource_manager_data_stream,
};
pub const struct_ma_resource_manager_data_source = extern struct {
    backend: union_unnamed_95 align(2) = @import("std").mem.zeroes(union_unnamed_95),
    flags: ma_uint32 align(2) = 0,
    executionCounter: ma_uint32 align(2) = 0,
    executionPointer: ma_uint32 align(2) = 0,
    pub const ma_resource_manager_data_source_uninit = __root.ma_resource_manager_data_source_uninit;
    pub const ma_resource_manager_data_source_read_pcm_frames = __root.ma_resource_manager_data_source_read_pcm_frames;
    pub const ma_resource_manager_data_source_seek_to_pcm_frame = __root.ma_resource_manager_data_source_seek_to_pcm_frame;
    pub const ma_resource_manager_data_source_get_data_format = __root.ma_resource_manager_data_source_get_data_format;
    pub const ma_resource_manager_data_source_get_cursor_in_pcm_frames = __root.ma_resource_manager_data_source_get_cursor_in_pcm_frames;
    pub const ma_resource_manager_data_source_get_length_in_pcm_frames = __root.ma_resource_manager_data_source_get_length_in_pcm_frames;
    pub const ma_resource_manager_data_source_result = __root.ma_resource_manager_data_source_result;
    pub const ma_resource_manager_data_source_set_looping = __root.ma_resource_manager_data_source_set_looping;
    pub const ma_resource_manager_data_source_is_looping = __root.ma_resource_manager_data_source_is_looping;
    pub const ma_resource_manager_data_source_get_available_frames = __root.ma_resource_manager_data_source_get_available_frames;
    pub const uninit = __root.ma_resource_manager_data_source_uninit;
    pub const read_pcm_frames = __root.ma_resource_manager_data_source_read_pcm_frames;
    pub const seek_to_pcm_frame = __root.ma_resource_manager_data_source_seek_to_pcm_frame;
    pub const get_data_format = __root.ma_resource_manager_data_source_get_data_format;
    pub const get_cursor_in_pcm_frames = __root.ma_resource_manager_data_source_get_cursor_in_pcm_frames;
    pub const get_length_in_pcm_frames = __root.ma_resource_manager_data_source_get_length_in_pcm_frames;
    pub const result = __root.ma_resource_manager_data_source_result;
    pub const set_looping = __root.ma_resource_manager_data_source_set_looping;
    pub const is_looping = __root.ma_resource_manager_data_source_is_looping;
    pub const get_available_frames = __root.ma_resource_manager_data_source_get_available_frames;
};
pub const ma_resource_manager_data_source = struct_ma_resource_manager_data_source;
pub const MA_RESOURCE_MANAGER_DATA_SOURCE_FLAG_STREAM: c_int = 1;
pub const MA_RESOURCE_MANAGER_DATA_SOURCE_FLAG_DECODE: c_int = 2;
pub const MA_RESOURCE_MANAGER_DATA_SOURCE_FLAG_ASYNC: c_int = 4;
pub const MA_RESOURCE_MANAGER_DATA_SOURCE_FLAG_WAIT_INIT: c_int = 8;
pub const MA_RESOURCE_MANAGER_DATA_SOURCE_FLAG_UNKNOWN_LENGTH: c_int = 16;
pub const MA_RESOURCE_MANAGER_DATA_SOURCE_FLAG_LOOPING: c_int = 32;
pub const ma_resource_manager_data_source_flags = c_uint;
pub const ma_resource_manager_pipeline_stage_notification = extern struct {
    pNotification: ?*ma_async_notification align(2) = null,
    pFence: [*c]ma_fence align(2) = null,
};
pub const ma_resource_manager_pipeline_notifications = extern struct {
    init: ma_resource_manager_pipeline_stage_notification = @import("std").mem.zeroes(ma_resource_manager_pipeline_stage_notification),
    done: ma_resource_manager_pipeline_stage_notification = @import("std").mem.zeroes(ma_resource_manager_pipeline_stage_notification),
};
pub extern fn ma_resource_manager_pipeline_notifications_init() ma_resource_manager_pipeline_notifications;
pub const MA_RESOURCE_MANAGER_FLAG_NON_BLOCKING: c_int = 1;
pub const MA_RESOURCE_MANAGER_FLAG_NO_THREADING: c_int = 2;
pub const ma_resource_manager_flags = c_uint;
pub const ma_resource_manager_data_source_config = extern struct {
    pFilePath: [*c]const u8 align(2) = null,
    pFilePathW: [*c]const wchar_t align(2) = null,
    pNotifications: [*c]const ma_resource_manager_pipeline_notifications align(2) = null,
    initialSeekPointInPCMFrames: ma_uint64 align(2) = 0,
    rangeBegInPCMFrames: ma_uint64 align(2) = 0,
    rangeEndInPCMFrames: ma_uint64 align(2) = 0,
    loopPointBegInPCMFrames: ma_uint64 align(2) = 0,
    loopPointEndInPCMFrames: ma_uint64 align(2) = 0,
    flags: ma_uint32 align(2) = 0,
    isLooping: ma_bool32 align(2) = 0,
};
pub extern fn ma_resource_manager_data_source_config_init() ma_resource_manager_data_source_config;
pub const ma_resource_manager_data_supply_type_unknown: c_int = 0;
pub const ma_resource_manager_data_supply_type_encoded: c_int = 1;
pub const ma_resource_manager_data_supply_type_decoded: c_int = 2;
pub const ma_resource_manager_data_supply_type_decoded_paged: c_int = 3;
pub const ma_resource_manager_data_supply_type = c_uint;
const struct_unnamed_97 = extern struct {
    pData: ?*const anyopaque align(2) = null,
    sizeInBytes: usize align(2) = 0,
};
const struct_unnamed_98 = extern struct {
    pData: ?*const anyopaque align(2) = null,
    totalFrameCount: ma_uint64 align(2) = 0,
    decodedFrameCount: ma_uint64 align(2) = 0,
    format: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
};
const struct_unnamed_99 = extern struct {
    data: ma_paged_audio_buffer_data align(2) = @import("std").mem.zeroes(ma_paged_audio_buffer_data),
    decodedFrameCount: ma_uint64 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
};
const union_unnamed_96 = extern union {
    encoded: struct_unnamed_97,
    decoded: struct_unnamed_98,
    decodedPaged: struct_unnamed_99,
};
pub const ma_resource_manager_data_supply = extern struct {
    type: ma_resource_manager_data_supply_type align(2) = @import("std").mem.zeroes(ma_resource_manager_data_supply_type),
    backend: union_unnamed_96 = @import("std").mem.zeroes(union_unnamed_96),
};
pub const ma_resource_manager_config = extern struct {
    allocationCallbacks: ma_allocation_callbacks align(2) = @import("std").mem.zeroes(ma_allocation_callbacks),
    pLog: [*c]ma_log align(2) = null,
    decodedFormat: ma_format align(2) = @import("std").mem.zeroes(ma_format),
    decodedChannels: ma_uint32 align(2) = 0,
    decodedSampleRate: ma_uint32 align(2) = 0,
    jobThreadCount: ma_uint32 align(2) = 0,
    jobThreadStackSize: usize align(2) = 0,
    jobQueueCapacity: ma_uint32 align(2) = 0,
    flags: ma_uint32 align(2) = 0,
    pVFS: ?*ma_vfs align(2) = null,
    ppCustomDecodingBackendVTables: [*c][*c]ma_decoding_backend_vtable align(2) = null,
    customDecodingBackendCount: ma_uint32 align(2) = 0,
    pCustomDecodingBackendUserData: ?*anyopaque align(2) = null,
    pub const ma_resource_manager_init = __root.ma_resource_manager_init;
    pub const init = __root.ma_resource_manager_init;
};
pub extern fn ma_resource_manager_config_init() ma_resource_manager_config;
pub extern fn ma_resource_manager_init(pConfig: [*c]const ma_resource_manager_config, pResourceManager: [*c]ma_resource_manager) ma_result;
pub extern fn ma_resource_manager_uninit(pResourceManager: [*c]ma_resource_manager) void;
pub extern fn ma_resource_manager_get_log(pResourceManager: [*c]ma_resource_manager) [*c]ma_log;
pub extern fn ma_resource_manager_register_file(pResourceManager: [*c]ma_resource_manager, pFilePath: [*c]const u8, flags: ma_uint32) ma_result;
pub extern fn ma_resource_manager_register_file_w(pResourceManager: [*c]ma_resource_manager, pFilePath: [*c]const wchar_t, flags: ma_uint32) ma_result;
pub extern fn ma_resource_manager_register_decoded_data(pResourceManager: [*c]ma_resource_manager, pName: [*c]const u8, pData: ?*const anyopaque, frameCount: ma_uint64, format: ma_format, channels: ma_uint32, sampleRate: ma_uint32) ma_result;
pub extern fn ma_resource_manager_register_decoded_data_w(pResourceManager: [*c]ma_resource_manager, pName: [*c]const wchar_t, pData: ?*const anyopaque, frameCount: ma_uint64, format: ma_format, channels: ma_uint32, sampleRate: ma_uint32) ma_result;
pub extern fn ma_resource_manager_register_encoded_data(pResourceManager: [*c]ma_resource_manager, pName: [*c]const u8, pData: ?*const anyopaque, sizeInBytes: usize) ma_result;
pub extern fn ma_resource_manager_register_encoded_data_w(pResourceManager: [*c]ma_resource_manager, pName: [*c]const wchar_t, pData: ?*const anyopaque, sizeInBytes: usize) ma_result;
pub extern fn ma_resource_manager_unregister_file(pResourceManager: [*c]ma_resource_manager, pFilePath: [*c]const u8) ma_result;
pub extern fn ma_resource_manager_unregister_file_w(pResourceManager: [*c]ma_resource_manager, pFilePath: [*c]const wchar_t) ma_result;
pub extern fn ma_resource_manager_unregister_data(pResourceManager: [*c]ma_resource_manager, pName: [*c]const u8) ma_result;
pub extern fn ma_resource_manager_unregister_data_w(pResourceManager: [*c]ma_resource_manager, pName: [*c]const wchar_t) ma_result;
pub extern fn ma_resource_manager_data_buffer_init_ex(pResourceManager: [*c]ma_resource_manager, pConfig: [*c]const ma_resource_manager_data_source_config, pDataBuffer: [*c]ma_resource_manager_data_buffer) ma_result;
pub extern fn ma_resource_manager_data_buffer_init(pResourceManager: [*c]ma_resource_manager, pFilePath: [*c]const u8, flags: ma_uint32, pNotifications: [*c]const ma_resource_manager_pipeline_notifications, pDataBuffer: [*c]ma_resource_manager_data_buffer) ma_result;
pub extern fn ma_resource_manager_data_buffer_init_w(pResourceManager: [*c]ma_resource_manager, pFilePath: [*c]const wchar_t, flags: ma_uint32, pNotifications: [*c]const ma_resource_manager_pipeline_notifications, pDataBuffer: [*c]ma_resource_manager_data_buffer) ma_result;
pub extern fn ma_resource_manager_data_buffer_init_copy(pResourceManager: [*c]ma_resource_manager, pExistingDataBuffer: [*c]const ma_resource_manager_data_buffer, pDataBuffer: [*c]ma_resource_manager_data_buffer) ma_result;
pub extern fn ma_resource_manager_data_buffer_uninit(pDataBuffer: [*c]ma_resource_manager_data_buffer) ma_result;
pub extern fn ma_resource_manager_data_buffer_read_pcm_frames(pDataBuffer: [*c]ma_resource_manager_data_buffer, pFramesOut: ?*anyopaque, frameCount: ma_uint64, pFramesRead: [*c]ma_uint64) ma_result;
pub extern fn ma_resource_manager_data_buffer_seek_to_pcm_frame(pDataBuffer: [*c]ma_resource_manager_data_buffer, frameIndex: ma_uint64) ma_result;
pub extern fn ma_resource_manager_data_buffer_get_data_format(pDataBuffer: [*c]ma_resource_manager_data_buffer, pFormat: [*c]ma_format, pChannels: [*c]ma_uint32, pSampleRate: [*c]ma_uint32, pChannelMap: [*c]ma_channel, channelMapCap: usize) ma_result;
pub extern fn ma_resource_manager_data_buffer_get_cursor_in_pcm_frames(pDataBuffer: [*c]ma_resource_manager_data_buffer, pCursor: [*c]ma_uint64) ma_result;
pub extern fn ma_resource_manager_data_buffer_get_length_in_pcm_frames(pDataBuffer: [*c]ma_resource_manager_data_buffer, pLength: [*c]ma_uint64) ma_result;
pub extern fn ma_resource_manager_data_buffer_result(pDataBuffer: [*c]const ma_resource_manager_data_buffer) ma_result;
pub extern fn ma_resource_manager_data_buffer_set_looping(pDataBuffer: [*c]ma_resource_manager_data_buffer, isLooping: ma_bool32) ma_result;
pub extern fn ma_resource_manager_data_buffer_is_looping(pDataBuffer: [*c]const ma_resource_manager_data_buffer) ma_bool32;
pub extern fn ma_resource_manager_data_buffer_get_available_frames(pDataBuffer: [*c]ma_resource_manager_data_buffer, pAvailableFrames: [*c]ma_uint64) ma_result;
pub extern fn ma_resource_manager_data_stream_init_ex(pResourceManager: [*c]ma_resource_manager, pConfig: [*c]const ma_resource_manager_data_source_config, pDataStream: [*c]ma_resource_manager_data_stream) ma_result;
pub extern fn ma_resource_manager_data_stream_init(pResourceManager: [*c]ma_resource_manager, pFilePath: [*c]const u8, flags: ma_uint32, pNotifications: [*c]const ma_resource_manager_pipeline_notifications, pDataStream: [*c]ma_resource_manager_data_stream) ma_result;
pub extern fn ma_resource_manager_data_stream_init_w(pResourceManager: [*c]ma_resource_manager, pFilePath: [*c]const wchar_t, flags: ma_uint32, pNotifications: [*c]const ma_resource_manager_pipeline_notifications, pDataStream: [*c]ma_resource_manager_data_stream) ma_result;
pub extern fn ma_resource_manager_data_stream_uninit(pDataStream: [*c]ma_resource_manager_data_stream) ma_result;
pub extern fn ma_resource_manager_data_stream_read_pcm_frames(pDataStream: [*c]ma_resource_manager_data_stream, pFramesOut: ?*anyopaque, frameCount: ma_uint64, pFramesRead: [*c]ma_uint64) ma_result;
pub extern fn ma_resource_manager_data_stream_seek_to_pcm_frame(pDataStream: [*c]ma_resource_manager_data_stream, frameIndex: ma_uint64) ma_result;
pub extern fn ma_resource_manager_data_stream_get_data_format(pDataStream: [*c]ma_resource_manager_data_stream, pFormat: [*c]ma_format, pChannels: [*c]ma_uint32, pSampleRate: [*c]ma_uint32, pChannelMap: [*c]ma_channel, channelMapCap: usize) ma_result;
pub extern fn ma_resource_manager_data_stream_get_cursor_in_pcm_frames(pDataStream: [*c]ma_resource_manager_data_stream, pCursor: [*c]ma_uint64) ma_result;
pub extern fn ma_resource_manager_data_stream_get_length_in_pcm_frames(pDataStream: [*c]ma_resource_manager_data_stream, pLength: [*c]ma_uint64) ma_result;
pub extern fn ma_resource_manager_data_stream_result(pDataStream: [*c]const ma_resource_manager_data_stream) ma_result;
pub extern fn ma_resource_manager_data_stream_set_looping(pDataStream: [*c]ma_resource_manager_data_stream, isLooping: ma_bool32) ma_result;
pub extern fn ma_resource_manager_data_stream_is_looping(pDataStream: [*c]const ma_resource_manager_data_stream) ma_bool32;
pub extern fn ma_resource_manager_data_stream_get_available_frames(pDataStream: [*c]ma_resource_manager_data_stream, pAvailableFrames: [*c]ma_uint64) ma_result;
pub extern fn ma_resource_manager_data_source_init_ex(pResourceManager: [*c]ma_resource_manager, pConfig: [*c]const ma_resource_manager_data_source_config, pDataSource: [*c]ma_resource_manager_data_source) ma_result;
pub extern fn ma_resource_manager_data_source_init(pResourceManager: [*c]ma_resource_manager, pName: [*c]const u8, flags: ma_uint32, pNotifications: [*c]const ma_resource_manager_pipeline_notifications, pDataSource: [*c]ma_resource_manager_data_source) ma_result;
pub extern fn ma_resource_manager_data_source_init_w(pResourceManager: [*c]ma_resource_manager, pName: [*c]const wchar_t, flags: ma_uint32, pNotifications: [*c]const ma_resource_manager_pipeline_notifications, pDataSource: [*c]ma_resource_manager_data_source) ma_result;
pub extern fn ma_resource_manager_data_source_init_copy(pResourceManager: [*c]ma_resource_manager, pExistingDataSource: [*c]const ma_resource_manager_data_source, pDataSource: [*c]ma_resource_manager_data_source) ma_result;
pub extern fn ma_resource_manager_data_source_uninit(pDataSource: [*c]ma_resource_manager_data_source) ma_result;
pub extern fn ma_resource_manager_data_source_read_pcm_frames(pDataSource: [*c]ma_resource_manager_data_source, pFramesOut: ?*anyopaque, frameCount: ma_uint64, pFramesRead: [*c]ma_uint64) ma_result;
pub extern fn ma_resource_manager_data_source_seek_to_pcm_frame(pDataSource: [*c]ma_resource_manager_data_source, frameIndex: ma_uint64) ma_result;
pub extern fn ma_resource_manager_data_source_get_data_format(pDataSource: [*c]ma_resource_manager_data_source, pFormat: [*c]ma_format, pChannels: [*c]ma_uint32, pSampleRate: [*c]ma_uint32, pChannelMap: [*c]ma_channel, channelMapCap: usize) ma_result;
pub extern fn ma_resource_manager_data_source_get_cursor_in_pcm_frames(pDataSource: [*c]ma_resource_manager_data_source, pCursor: [*c]ma_uint64) ma_result;
pub extern fn ma_resource_manager_data_source_get_length_in_pcm_frames(pDataSource: [*c]ma_resource_manager_data_source, pLength: [*c]ma_uint64) ma_result;
pub extern fn ma_resource_manager_data_source_result(pDataSource: [*c]const ma_resource_manager_data_source) ma_result;
pub extern fn ma_resource_manager_data_source_set_looping(pDataSource: [*c]ma_resource_manager_data_source, isLooping: ma_bool32) ma_result;
pub extern fn ma_resource_manager_data_source_is_looping(pDataSource: [*c]const ma_resource_manager_data_source) ma_bool32;
pub extern fn ma_resource_manager_data_source_get_available_frames(pDataSource: [*c]ma_resource_manager_data_source, pAvailableFrames: [*c]ma_uint64) ma_result;
pub extern fn ma_resource_manager_post_job(pResourceManager: [*c]ma_resource_manager, pJob: [*c]const ma_job) ma_result;
pub extern fn ma_resource_manager_post_job_quit(pResourceManager: [*c]ma_resource_manager) ma_result;
pub extern fn ma_resource_manager_next_job(pResourceManager: [*c]ma_resource_manager, pJob: [*c]ma_job) ma_result;
pub extern fn ma_resource_manager_process_job(pResourceManager: [*c]ma_resource_manager, pJob: [*c]ma_job) ma_result;
pub extern fn ma_resource_manager_process_next_job(pResourceManager: [*c]ma_resource_manager) ma_result;
pub const ma_stack = extern struct {
    offset: usize align(2) = 0,
    sizeInBytes: usize align(2) = 0,
    _data: [1]u8 = @import("std").mem.zeroes([1]u8),
};
pub const ma_node_graph = struct_ma_node_graph;
pub const ma_node = anyopaque;
pub const struct_ma_node_output_bus = extern struct {
    pNode: ?*ma_node align(2) = null,
    outputBusIndex: ma_uint8 = 0,
    channels: ma_uint8 = 0,
    inputNodeInputBusIndex: ma_uint8 = 0,
    flags: ma_uint32 align(2) = 0,
    refCount: ma_uint32 align(2) = 0,
    isAttached: ma_bool32 align(2) = 0,
    lock: ma_spinlock align(2) = 0,
    volume: f32 align(2) = 0,
    pNext: [*c]ma_node_output_bus align(2) = null,
    pPrev: [*c]ma_node_output_bus align(2) = null,
    pInputNode: ?*ma_node align(2) = null,
};
pub const ma_node_output_bus = struct_ma_node_output_bus;
pub const struct_ma_node_input_bus = extern struct {
    head: ma_node_output_bus align(2) = @import("std").mem.zeroes(ma_node_output_bus),
    nextCounter: ma_uint32 align(2) = 0,
    lock: ma_spinlock align(2) = 0,
    channels: ma_uint8 = 0,
};
pub const ma_node_input_bus = struct_ma_node_input_bus;
pub const struct_ma_node_base = extern struct {
    pNodeGraph: [*c]ma_node_graph align(2) = null,
    vtable: [*c]const ma_node_vtable align(2) = null,
    inputBusCount: ma_uint32 align(2) = 0,
    outputBusCount: ma_uint32 align(2) = 0,
    pInputBuses: [*c]ma_node_input_bus align(2) = null,
    pOutputBuses: [*c]ma_node_output_bus align(2) = null,
    pCachedData: [*c]f32 align(2) = null,
    cachedDataCapInFramesPerBus: ma_uint16 = 0,
    cachedFrameCountOut: ma_uint16 = 0,
    cachedFrameCountIn: ma_uint16 = 0,
    consumedFrameCountIn: ma_uint16 = 0,
    state: ma_node_state align(2) = @import("std").mem.zeroes(ma_node_state),
    stateTimes: [2]ma_uint64 align(2) = @import("std").mem.zeroes([2]ma_uint64),
    localTime: ma_uint64 align(2) = 0,
    _inputBuses: [2]ma_node_input_bus = @import("std").mem.zeroes([2]ma_node_input_bus),
    _outputBuses: [2]ma_node_output_bus = @import("std").mem.zeroes([2]ma_node_output_bus),
    _pHeap: ?*anyopaque align(2) = null,
    _ownsHeap: ma_bool32 align(2) = 0,
};
pub const ma_node_base = struct_ma_node_base;
pub const struct_ma_node_graph = extern struct {
    base: ma_node_base align(2) = @import("std").mem.zeroes(ma_node_base),
    endpoint: ma_node_base = @import("std").mem.zeroes(ma_node_base),
    pProcessingCache: [*c]f32 align(2) = null,
    processingCacheFramesRemaining: ma_uint32 align(2) = 0,
    processingSizeInFrames: ma_uint32 align(2) = 0,
    isReading: ma_bool32 align(2) = 0,
    pPreMixStack: [*c]ma_stack align(2) = null,
    pub const ma_node_get_heap_size = __root.ma_node_get_heap_size;
    pub const ma_node_init_preallocated = __root.ma_node_init_preallocated;
    pub const ma_node_init = __root.ma_node_init;
    pub const ma_node_graph_uninit = __root.ma_node_graph_uninit;
    pub const ma_node_graph_get_endpoint = __root.ma_node_graph_get_endpoint;
    pub const ma_node_graph_read_pcm_frames = __root.ma_node_graph_read_pcm_frames;
    pub const ma_node_graph_get_channels = __root.ma_node_graph_get_channels;
    pub const ma_node_graph_get_time = __root.ma_node_graph_get_time;
    pub const ma_node_graph_set_time = __root.ma_node_graph_set_time;
    pub const ma_data_source_node_init = __root.ma_data_source_node_init;
    pub const ma_splitter_node_init = __root.ma_splitter_node_init;
    pub const ma_biquad_node_init = __root.ma_biquad_node_init;
    pub const ma_lpf_node_init = __root.ma_lpf_node_init;
    pub const ma_hpf_node_init = __root.ma_hpf_node_init;
    pub const ma_bpf_node_init = __root.ma_bpf_node_init;
    pub const ma_notch_node_init = __root.ma_notch_node_init;
    pub const ma_peak_node_init = __root.ma_peak_node_init;
    pub const ma_loshelf_node_init = __root.ma_loshelf_node_init;
    pub const ma_hishelf_node_init = __root.ma_hishelf_node_init;
    pub const ma_delay_node_init = __root.ma_delay_node_init;
    pub const size = __root.ma_node_get_heap_size;
    pub const preallocated = __root.ma_node_init_preallocated;
    pub const init = __root.ma_node_init;
    pub const uninit = __root.ma_node_graph_uninit;
    pub const get_endpoint = __root.ma_node_graph_get_endpoint;
    pub const read_pcm_frames = __root.ma_node_graph_read_pcm_frames;
    pub const get_channels = __root.ma_node_graph_get_channels;
    pub const get_time = __root.ma_node_graph_get_time;
    pub const set_time = __root.ma_node_graph_set_time;
};
pub const MA_NODE_FLAG_PASSTHROUGH: c_int = 1;
pub const MA_NODE_FLAG_CONTINUOUS_PROCESSING: c_int = 2;
pub const MA_NODE_FLAG_ALLOW_NULL_INPUT: c_int = 4;
pub const MA_NODE_FLAG_DIFFERENT_PROCESSING_RATES: c_int = 8;
pub const MA_NODE_FLAG_SILENT_OUTPUT: c_int = 16;
pub const ma_node_flags = c_uint;
pub const ma_node_state_started: c_int = 0;
pub const ma_node_state_stopped: c_int = 1;
pub const ma_node_state = c_uint;
pub const ma_node_vtable = extern struct {
    onProcess: ?*const fn (pNode: ?*ma_node, ppFramesIn: [*c][*c]const f32, pFrameCountIn: [*c]ma_uint32, ppFramesOut: [*c][*c]f32, pFrameCountOut: [*c]ma_uint32) callconv(.c) void align(2) = null,
    onGetRequiredInputFrameCount: ?*const fn (pNode: ?*ma_node, outputFrameCount: ma_uint32, pInputFrameCount: [*c]ma_uint32) callconv(.c) ma_result align(2) = null,
    inputBusCount: ma_uint8 = 0,
    outputBusCount: ma_uint8 = 0,
    flags: ma_uint32 align(2) = 0,
};
pub const ma_node_config = extern struct {
    vtable: [*c]const ma_node_vtable align(2) = null,
    initialState: ma_node_state align(2) = @import("std").mem.zeroes(ma_node_state),
    inputBusCount: ma_uint32 align(2) = 0,
    outputBusCount: ma_uint32 align(2) = 0,
    pInputChannels: [*c]const ma_uint32 align(2) = null,
    pOutputChannels: [*c]const ma_uint32 align(2) = null,
};
pub extern fn ma_node_config_init() ma_node_config;
pub extern fn ma_node_get_heap_size(pNodeGraph: [*c]ma_node_graph, pConfig: [*c]const ma_node_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_node_init_preallocated(pNodeGraph: [*c]ma_node_graph, pConfig: [*c]const ma_node_config, pHeap: ?*anyopaque, pNode: ?*ma_node) ma_result;
pub extern fn ma_node_init(pNodeGraph: [*c]ma_node_graph, pConfig: [*c]const ma_node_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pNode: ?*ma_node) ma_result;
pub extern fn ma_node_uninit(pNode: ?*ma_node, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_node_get_node_graph(pNode: ?*const ma_node) [*c]ma_node_graph;
pub extern fn ma_node_get_input_bus_count(pNode: ?*const ma_node) ma_uint32;
pub extern fn ma_node_get_output_bus_count(pNode: ?*const ma_node) ma_uint32;
pub extern fn ma_node_get_input_channels(pNode: ?*const ma_node, inputBusIndex: ma_uint32) ma_uint32;
pub extern fn ma_node_get_output_channels(pNode: ?*const ma_node, outputBusIndex: ma_uint32) ma_uint32;
pub extern fn ma_node_attach_output_bus(pNode: ?*ma_node, outputBusIndex: ma_uint32, pOtherNode: ?*ma_node, otherNodeInputBusIndex: ma_uint32) ma_result;
pub extern fn ma_node_detach_output_bus(pNode: ?*ma_node, outputBusIndex: ma_uint32) ma_result;
pub extern fn ma_node_detach_all_output_buses(pNode: ?*ma_node) ma_result;
pub extern fn ma_node_set_output_bus_volume(pNode: ?*ma_node, outputBusIndex: ma_uint32, volume: f32) ma_result;
pub extern fn ma_node_get_output_bus_volume(pNode: ?*const ma_node, outputBusIndex: ma_uint32) f32;
pub extern fn ma_node_set_state(pNode: ?*ma_node, state: ma_node_state) ma_result;
pub extern fn ma_node_get_state(pNode: ?*const ma_node) ma_node_state;
pub extern fn ma_node_set_state_time(pNode: ?*ma_node, state: ma_node_state, globalTime: ma_uint64) ma_result;
pub extern fn ma_node_get_state_time(pNode: ?*const ma_node, state: ma_node_state) ma_uint64;
pub extern fn ma_node_get_state_by_time(pNode: ?*const ma_node, globalTime: ma_uint64) ma_node_state;
pub extern fn ma_node_get_state_by_time_range(pNode: ?*const ma_node, globalTimeBeg: ma_uint64, globalTimeEnd: ma_uint64) ma_node_state;
pub extern fn ma_node_get_time(pNode: ?*const ma_node) ma_uint64;
pub extern fn ma_node_set_time(pNode: ?*ma_node, localTime: ma_uint64) ma_result;
pub const ma_node_graph_config = extern struct {
    channels: ma_uint32 align(2) = 0,
    processingSizeInFrames: ma_uint32 align(2) = 0,
    preMixStackSizeInBytes: usize align(2) = 0,
    pub const ma_node_graph_init = __root.ma_node_graph_init;
    pub const init = __root.ma_node_graph_init;
};
pub extern fn ma_node_graph_config_init(channels: ma_uint32) ma_node_graph_config;
pub extern fn ma_node_graph_init(pConfig: [*c]const ma_node_graph_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pNodeGraph: [*c]ma_node_graph) ma_result;
pub extern fn ma_node_graph_uninit(pNodeGraph: [*c]ma_node_graph, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_node_graph_get_endpoint(pNodeGraph: [*c]ma_node_graph) ?*ma_node;
pub extern fn ma_node_graph_read_pcm_frames(pNodeGraph: [*c]ma_node_graph, pFramesOut: ?*anyopaque, frameCount: ma_uint64, pFramesRead: [*c]ma_uint64) ma_result;
pub extern fn ma_node_graph_get_channels(pNodeGraph: [*c]const ma_node_graph) ma_uint32;
pub extern fn ma_node_graph_get_time(pNodeGraph: [*c]const ma_node_graph) ma_uint64;
pub extern fn ma_node_graph_set_time(pNodeGraph: [*c]ma_node_graph, globalTime: ma_uint64) ma_result;
pub const ma_data_source_node_config = extern struct {
    nodeConfig: ma_node_config align(2) = @import("std").mem.zeroes(ma_node_config),
    pDataSource: ?*ma_data_source align(2) = null,
};
pub extern fn ma_data_source_node_config_init(pDataSource: ?*ma_data_source) ma_data_source_node_config;
pub const ma_data_source_node = extern struct {
    base: ma_node_base align(2) = @import("std").mem.zeroes(ma_node_base),
    pDataSource: ?*ma_data_source align(2) = null,
    pub const ma_data_source_node_uninit = __root.ma_data_source_node_uninit;
    pub const ma_data_source_node_set_looping = __root.ma_data_source_node_set_looping;
    pub const ma_data_source_node_is_looping = __root.ma_data_source_node_is_looping;
    pub const uninit = __root.ma_data_source_node_uninit;
    pub const set_looping = __root.ma_data_source_node_set_looping;
    pub const is_looping = __root.ma_data_source_node_is_looping;
};
pub extern fn ma_data_source_node_init(pNodeGraph: [*c]ma_node_graph, pConfig: [*c]const ma_data_source_node_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pDataSourceNode: [*c]ma_data_source_node) ma_result;
pub extern fn ma_data_source_node_uninit(pDataSourceNode: [*c]ma_data_source_node, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_data_source_node_set_looping(pDataSourceNode: [*c]ma_data_source_node, isLooping: ma_bool32) ma_result;
pub extern fn ma_data_source_node_is_looping(pDataSourceNode: [*c]ma_data_source_node) ma_bool32;
pub const ma_splitter_node_config = extern struct {
    nodeConfig: ma_node_config align(2) = @import("std").mem.zeroes(ma_node_config),
    channels: ma_uint32 align(2) = 0,
    outputBusCount: ma_uint32 align(2) = 0,
};
pub extern fn ma_splitter_node_config_init(channels: ma_uint32) ma_splitter_node_config;
pub const ma_splitter_node = extern struct {
    base: ma_node_base = @import("std").mem.zeroes(ma_node_base),
    pub const ma_splitter_node_uninit = __root.ma_splitter_node_uninit;
    pub const uninit = __root.ma_splitter_node_uninit;
};
pub extern fn ma_splitter_node_init(pNodeGraph: [*c]ma_node_graph, pConfig: [*c]const ma_splitter_node_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pSplitterNode: [*c]ma_splitter_node) ma_result;
pub extern fn ma_splitter_node_uninit(pSplitterNode: [*c]ma_splitter_node, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub const ma_biquad_node_config = extern struct {
    nodeConfig: ma_node_config = @import("std").mem.zeroes(ma_node_config),
    biquad: ma_biquad_config = @import("std").mem.zeroes(ma_biquad_config),
};
pub extern fn ma_biquad_node_config_init(channels: ma_uint32, b0: f32, b1: f32, b2: f32, a0: f32, a1: f32, a2: f32) ma_biquad_node_config;
pub const ma_biquad_node = extern struct {
    baseNode: ma_node_base = @import("std").mem.zeroes(ma_node_base),
    biquad: ma_biquad = @import("std").mem.zeroes(ma_biquad),
    pub const ma_biquad_node_uninit = __root.ma_biquad_node_uninit;
    pub const uninit = __root.ma_biquad_node_uninit;
};
pub extern fn ma_biquad_node_init(pNodeGraph: [*c]ma_node_graph, pConfig: [*c]const ma_biquad_node_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pNode: [*c]ma_biquad_node) ma_result;
pub extern fn ma_biquad_node_reinit(pConfig: [*c]const ma_biquad_config, pNode: [*c]ma_biquad_node) ma_result;
pub extern fn ma_biquad_node_uninit(pNode: [*c]ma_biquad_node, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub const ma_lpf_node_config = extern struct {
    nodeConfig: ma_node_config = @import("std").mem.zeroes(ma_node_config),
    lpf: ma_lpf_config = @import("std").mem.zeroes(ma_lpf_config),
};
pub extern fn ma_lpf_node_config_init(channels: ma_uint32, sampleRate: ma_uint32, cutoffFrequency: f64, order: ma_uint32) ma_lpf_node_config;
pub const ma_lpf_node = extern struct {
    baseNode: ma_node_base = @import("std").mem.zeroes(ma_node_base),
    lpf: ma_lpf = @import("std").mem.zeroes(ma_lpf),
    pub const ma_lpf_node_uninit = __root.ma_lpf_node_uninit;
    pub const uninit = __root.ma_lpf_node_uninit;
};
pub extern fn ma_lpf_node_init(pNodeGraph: [*c]ma_node_graph, pConfig: [*c]const ma_lpf_node_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pNode: [*c]ma_lpf_node) ma_result;
pub extern fn ma_lpf_node_reinit(pConfig: [*c]const ma_lpf_config, pNode: [*c]ma_lpf_node) ma_result;
pub extern fn ma_lpf_node_uninit(pNode: [*c]ma_lpf_node, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub const ma_hpf_node_config = extern struct {
    nodeConfig: ma_node_config = @import("std").mem.zeroes(ma_node_config),
    hpf: ma_hpf_config = @import("std").mem.zeroes(ma_hpf_config),
};
pub extern fn ma_hpf_node_config_init(channels: ma_uint32, sampleRate: ma_uint32, cutoffFrequency: f64, order: ma_uint32) ma_hpf_node_config;
pub const ma_hpf_node = extern struct {
    baseNode: ma_node_base = @import("std").mem.zeroes(ma_node_base),
    hpf: ma_hpf = @import("std").mem.zeroes(ma_hpf),
    pub const ma_hpf_node_uninit = __root.ma_hpf_node_uninit;
    pub const uninit = __root.ma_hpf_node_uninit;
};
pub extern fn ma_hpf_node_init(pNodeGraph: [*c]ma_node_graph, pConfig: [*c]const ma_hpf_node_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pNode: [*c]ma_hpf_node) ma_result;
pub extern fn ma_hpf_node_reinit(pConfig: [*c]const ma_hpf_config, pNode: [*c]ma_hpf_node) ma_result;
pub extern fn ma_hpf_node_uninit(pNode: [*c]ma_hpf_node, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub const ma_bpf_node_config = extern struct {
    nodeConfig: ma_node_config = @import("std").mem.zeroes(ma_node_config),
    bpf: ma_bpf_config = @import("std").mem.zeroes(ma_bpf_config),
};
pub extern fn ma_bpf_node_config_init(channels: ma_uint32, sampleRate: ma_uint32, cutoffFrequency: f64, order: ma_uint32) ma_bpf_node_config;
pub const ma_bpf_node = extern struct {
    baseNode: ma_node_base = @import("std").mem.zeroes(ma_node_base),
    bpf: ma_bpf = @import("std").mem.zeroes(ma_bpf),
    pub const ma_bpf_node_uninit = __root.ma_bpf_node_uninit;
    pub const uninit = __root.ma_bpf_node_uninit;
};
pub extern fn ma_bpf_node_init(pNodeGraph: [*c]ma_node_graph, pConfig: [*c]const ma_bpf_node_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pNode: [*c]ma_bpf_node) ma_result;
pub extern fn ma_bpf_node_reinit(pConfig: [*c]const ma_bpf_config, pNode: [*c]ma_bpf_node) ma_result;
pub extern fn ma_bpf_node_uninit(pNode: [*c]ma_bpf_node, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub const ma_notch_node_config = extern struct {
    nodeConfig: ma_node_config = @import("std").mem.zeroes(ma_node_config),
    notch: ma_notch_config = @import("std").mem.zeroes(ma_notch_config),
};
pub extern fn ma_notch_node_config_init(channels: ma_uint32, sampleRate: ma_uint32, q: f64, frequency: f64) ma_notch_node_config;
pub const ma_notch_node = extern struct {
    baseNode: ma_node_base = @import("std").mem.zeroes(ma_node_base),
    notch: ma_notch2 = @import("std").mem.zeroes(ma_notch2),
    pub const ma_notch_node_uninit = __root.ma_notch_node_uninit;
    pub const uninit = __root.ma_notch_node_uninit;
};
pub extern fn ma_notch_node_init(pNodeGraph: [*c]ma_node_graph, pConfig: [*c]const ma_notch_node_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pNode: [*c]ma_notch_node) ma_result;
pub extern fn ma_notch_node_reinit(pConfig: [*c]const ma_notch_config, pNode: [*c]ma_notch_node) ma_result;
pub extern fn ma_notch_node_uninit(pNode: [*c]ma_notch_node, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub const ma_peak_node_config = extern struct {
    nodeConfig: ma_node_config = @import("std").mem.zeroes(ma_node_config),
    peak: ma_peak_config = @import("std").mem.zeroes(ma_peak_config),
};
pub extern fn ma_peak_node_config_init(channels: ma_uint32, sampleRate: ma_uint32, gainDB: f64, q: f64, frequency: f64) ma_peak_node_config;
pub const ma_peak_node = extern struct {
    baseNode: ma_node_base = @import("std").mem.zeroes(ma_node_base),
    peak: ma_peak2 = @import("std").mem.zeroes(ma_peak2),
    pub const ma_peak_node_uninit = __root.ma_peak_node_uninit;
    pub const uninit = __root.ma_peak_node_uninit;
};
pub extern fn ma_peak_node_init(pNodeGraph: [*c]ma_node_graph, pConfig: [*c]const ma_peak_node_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pNode: [*c]ma_peak_node) ma_result;
pub extern fn ma_peak_node_reinit(pConfig: [*c]const ma_peak_config, pNode: [*c]ma_peak_node) ma_result;
pub extern fn ma_peak_node_uninit(pNode: [*c]ma_peak_node, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub const ma_loshelf_node_config = extern struct {
    nodeConfig: ma_node_config = @import("std").mem.zeroes(ma_node_config),
    loshelf: ma_loshelf_config = @import("std").mem.zeroes(ma_loshelf_config),
};
pub extern fn ma_loshelf_node_config_init(channels: ma_uint32, sampleRate: ma_uint32, gainDB: f64, q: f64, frequency: f64) ma_loshelf_node_config;
pub const ma_loshelf_node = extern struct {
    baseNode: ma_node_base = @import("std").mem.zeroes(ma_node_base),
    loshelf: ma_loshelf2 = @import("std").mem.zeroes(ma_loshelf2),
    pub const ma_loshelf_node_uninit = __root.ma_loshelf_node_uninit;
    pub const uninit = __root.ma_loshelf_node_uninit;
};
pub extern fn ma_loshelf_node_init(pNodeGraph: [*c]ma_node_graph, pConfig: [*c]const ma_loshelf_node_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pNode: [*c]ma_loshelf_node) ma_result;
pub extern fn ma_loshelf_node_reinit(pConfig: [*c]const ma_loshelf_config, pNode: [*c]ma_loshelf_node) ma_result;
pub extern fn ma_loshelf_node_uninit(pNode: [*c]ma_loshelf_node, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub const ma_hishelf_node_config = extern struct {
    nodeConfig: ma_node_config = @import("std").mem.zeroes(ma_node_config),
    hishelf: ma_hishelf_config = @import("std").mem.zeroes(ma_hishelf_config),
};
pub extern fn ma_hishelf_node_config_init(channels: ma_uint32, sampleRate: ma_uint32, gainDB: f64, q: f64, frequency: f64) ma_hishelf_node_config;
pub const ma_hishelf_node = extern struct {
    baseNode: ma_node_base = @import("std").mem.zeroes(ma_node_base),
    hishelf: ma_hishelf2 = @import("std").mem.zeroes(ma_hishelf2),
    pub const ma_hishelf_node_uninit = __root.ma_hishelf_node_uninit;
    pub const uninit = __root.ma_hishelf_node_uninit;
};
pub extern fn ma_hishelf_node_init(pNodeGraph: [*c]ma_node_graph, pConfig: [*c]const ma_hishelf_node_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pNode: [*c]ma_hishelf_node) ma_result;
pub extern fn ma_hishelf_node_reinit(pConfig: [*c]const ma_hishelf_config, pNode: [*c]ma_hishelf_node) ma_result;
pub extern fn ma_hishelf_node_uninit(pNode: [*c]ma_hishelf_node, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub const ma_delay_node_config = extern struct {
    nodeConfig: ma_node_config = @import("std").mem.zeroes(ma_node_config),
    delay: ma_delay_config = @import("std").mem.zeroes(ma_delay_config),
};
pub extern fn ma_delay_node_config_init(channels: ma_uint32, sampleRate: ma_uint32, delayInFrames: ma_uint32, decay: f32) ma_delay_node_config;
pub const ma_delay_node = extern struct {
    baseNode: ma_node_base = @import("std").mem.zeroes(ma_node_base),
    delay: ma_delay = @import("std").mem.zeroes(ma_delay),
    pub const ma_delay_node_uninit = __root.ma_delay_node_uninit;
    pub const ma_delay_node_set_wet = __root.ma_delay_node_set_wet;
    pub const ma_delay_node_get_wet = __root.ma_delay_node_get_wet;
    pub const ma_delay_node_set_dry = __root.ma_delay_node_set_dry;
    pub const ma_delay_node_get_dry = __root.ma_delay_node_get_dry;
    pub const ma_delay_node_set_decay = __root.ma_delay_node_set_decay;
    pub const ma_delay_node_get_decay = __root.ma_delay_node_get_decay;
    pub const uninit = __root.ma_delay_node_uninit;
    pub const set_wet = __root.ma_delay_node_set_wet;
    pub const get_wet = __root.ma_delay_node_get_wet;
    pub const set_dry = __root.ma_delay_node_set_dry;
    pub const get_dry = __root.ma_delay_node_get_dry;
    pub const set_decay = __root.ma_delay_node_set_decay;
    pub const get_decay = __root.ma_delay_node_get_decay;
};
pub extern fn ma_delay_node_init(pNodeGraph: [*c]ma_node_graph, pConfig: [*c]const ma_delay_node_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pDelayNode: [*c]ma_delay_node) ma_result;
pub extern fn ma_delay_node_uninit(pDelayNode: [*c]ma_delay_node, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub extern fn ma_delay_node_set_wet(pDelayNode: [*c]ma_delay_node, value: f32) void;
pub extern fn ma_delay_node_get_wet(pDelayNode: [*c]const ma_delay_node) f32;
pub extern fn ma_delay_node_set_dry(pDelayNode: [*c]ma_delay_node, value: f32) void;
pub extern fn ma_delay_node_get_dry(pDelayNode: [*c]const ma_delay_node) f32;
pub extern fn ma_delay_node_set_decay(pDelayNode: [*c]ma_delay_node, value: f32) void;
pub extern fn ma_delay_node_get_decay(pDelayNode: [*c]const ma_delay_node) f32;
pub const ma_sound_end_proc = ?*const fn (pUserData: ?*anyopaque, pSound: [*c]ma_sound) callconv(.c) void;
pub const struct_ma_sound = extern struct {
    engineNode: ma_engine_node align(2) = @import("std").mem.zeroes(ma_engine_node),
    pDataSource: ?*ma_data_source align(1) = null,
    seekTarget: ma_uint64 align(1) = 0,
    atEnd: ma_bool32 align(2) = 0,
    endCallback: ma_sound_end_proc align(2) = null,
    pEndCallbackUserData: ?*anyopaque align(2) = null,
    ownsDataSource: ma_bool8 = 0,
    pResourceManagerDataSource: [*c]ma_resource_manager_data_source align(2) = null,
    pub const ma_sound_uninit = __root.ma_sound_uninit;
    pub const ma_sound_get_engine = __root.ma_sound_get_engine;
    pub const ma_sound_get_data_source = __root.ma_sound_get_data_source;
    pub const ma_sound_start = __root.ma_sound_start;
    pub const ma_sound_stop = __root.ma_sound_stop;
    pub const ma_sound_stop_with_fade_in_pcm_frames = __root.ma_sound_stop_with_fade_in_pcm_frames;
    pub const ma_sound_stop_with_fade_in_milliseconds = __root.ma_sound_stop_with_fade_in_milliseconds;
    pub const ma_sound_set_volume = __root.ma_sound_set_volume;
    pub const ma_sound_get_volume = __root.ma_sound_get_volume;
    pub const ma_sound_set_pan = __root.ma_sound_set_pan;
    pub const ma_sound_get_pan = __root.ma_sound_get_pan;
    pub const ma_sound_set_pan_mode = __root.ma_sound_set_pan_mode;
    pub const ma_sound_get_pan_mode = __root.ma_sound_get_pan_mode;
    pub const ma_sound_set_pitch = __root.ma_sound_set_pitch;
    pub const ma_sound_get_pitch = __root.ma_sound_get_pitch;
    pub const ma_sound_set_spatialization_enabled = __root.ma_sound_set_spatialization_enabled;
    pub const ma_sound_is_spatialization_enabled = __root.ma_sound_is_spatialization_enabled;
    pub const ma_sound_set_pinned_listener_index = __root.ma_sound_set_pinned_listener_index;
    pub const ma_sound_get_pinned_listener_index = __root.ma_sound_get_pinned_listener_index;
    pub const ma_sound_get_listener_index = __root.ma_sound_get_listener_index;
    pub const ma_sound_get_direction_to_listener = __root.ma_sound_get_direction_to_listener;
    pub const ma_sound_set_position = __root.ma_sound_set_position;
    pub const ma_sound_get_position = __root.ma_sound_get_position;
    pub const ma_sound_set_direction = __root.ma_sound_set_direction;
    pub const ma_sound_get_direction = __root.ma_sound_get_direction;
    pub const ma_sound_set_velocity = __root.ma_sound_set_velocity;
    pub const ma_sound_get_velocity = __root.ma_sound_get_velocity;
    pub const ma_sound_set_attenuation_model = __root.ma_sound_set_attenuation_model;
    pub const ma_sound_get_attenuation_model = __root.ma_sound_get_attenuation_model;
    pub const ma_sound_set_positioning = __root.ma_sound_set_positioning;
    pub const ma_sound_get_positioning = __root.ma_sound_get_positioning;
    pub const ma_sound_set_rolloff = __root.ma_sound_set_rolloff;
    pub const ma_sound_get_rolloff = __root.ma_sound_get_rolloff;
    pub const ma_sound_set_min_gain = __root.ma_sound_set_min_gain;
    pub const ma_sound_get_min_gain = __root.ma_sound_get_min_gain;
    pub const ma_sound_set_max_gain = __root.ma_sound_set_max_gain;
    pub const ma_sound_get_max_gain = __root.ma_sound_get_max_gain;
    pub const ma_sound_set_min_distance = __root.ma_sound_set_min_distance;
    pub const ma_sound_get_min_distance = __root.ma_sound_get_min_distance;
    pub const ma_sound_set_max_distance = __root.ma_sound_set_max_distance;
    pub const ma_sound_get_max_distance = __root.ma_sound_get_max_distance;
    pub const ma_sound_set_cone = __root.ma_sound_set_cone;
    pub const ma_sound_get_cone = __root.ma_sound_get_cone;
    pub const ma_sound_set_doppler_factor = __root.ma_sound_set_doppler_factor;
    pub const ma_sound_get_doppler_factor = __root.ma_sound_get_doppler_factor;
    pub const ma_sound_set_directional_attenuation_factor = __root.ma_sound_set_directional_attenuation_factor;
    pub const ma_sound_get_directional_attenuation_factor = __root.ma_sound_get_directional_attenuation_factor;
    pub const ma_sound_set_fade_in_pcm_frames = __root.ma_sound_set_fade_in_pcm_frames;
    pub const ma_sound_set_fade_in_milliseconds = __root.ma_sound_set_fade_in_milliseconds;
    pub const ma_sound_set_fade_start_in_pcm_frames = __root.ma_sound_set_fade_start_in_pcm_frames;
    pub const ma_sound_set_fade_start_in_milliseconds = __root.ma_sound_set_fade_start_in_milliseconds;
    pub const ma_sound_get_current_fade_volume = __root.ma_sound_get_current_fade_volume;
    pub const ma_sound_set_start_time_in_pcm_frames = __root.ma_sound_set_start_time_in_pcm_frames;
    pub const ma_sound_set_start_time_in_milliseconds = __root.ma_sound_set_start_time_in_milliseconds;
    pub const ma_sound_set_stop_time_in_pcm_frames = __root.ma_sound_set_stop_time_in_pcm_frames;
    pub const ma_sound_set_stop_time_in_milliseconds = __root.ma_sound_set_stop_time_in_milliseconds;
    pub const ma_sound_set_stop_time_with_fade_in_pcm_frames = __root.ma_sound_set_stop_time_with_fade_in_pcm_frames;
    pub const ma_sound_set_stop_time_with_fade_in_milliseconds = __root.ma_sound_set_stop_time_with_fade_in_milliseconds;
    pub const ma_sound_is_playing = __root.ma_sound_is_playing;
    pub const ma_sound_get_time_in_pcm_frames = __root.ma_sound_get_time_in_pcm_frames;
    pub const ma_sound_get_time_in_milliseconds = __root.ma_sound_get_time_in_milliseconds;
    pub const ma_sound_set_looping = __root.ma_sound_set_looping;
    pub const ma_sound_is_looping = __root.ma_sound_is_looping;
    pub const ma_sound_at_end = __root.ma_sound_at_end;
    pub const ma_sound_seek_to_pcm_frame = __root.ma_sound_seek_to_pcm_frame;
    pub const ma_sound_seek_to_second = __root.ma_sound_seek_to_second;
    pub const ma_sound_get_data_format = __root.ma_sound_get_data_format;
    pub const ma_sound_get_cursor_in_pcm_frames = __root.ma_sound_get_cursor_in_pcm_frames;
    pub const ma_sound_get_length_in_pcm_frames = __root.ma_sound_get_length_in_pcm_frames;
    pub const ma_sound_get_cursor_in_seconds = __root.ma_sound_get_cursor_in_seconds;
    pub const ma_sound_get_length_in_seconds = __root.ma_sound_get_length_in_seconds;
    pub const ma_sound_set_end_callback = __root.ma_sound_set_end_callback;
    pub const ma_sound_group_uninit = __root.ma_sound_group_uninit;
    pub const ma_sound_group_get_engine = __root.ma_sound_group_get_engine;
    pub const ma_sound_group_start = __root.ma_sound_group_start;
    pub const ma_sound_group_stop = __root.ma_sound_group_stop;
    pub const ma_sound_group_set_volume = __root.ma_sound_group_set_volume;
    pub const ma_sound_group_get_volume = __root.ma_sound_group_get_volume;
    pub const ma_sound_group_set_pan = __root.ma_sound_group_set_pan;
    pub const ma_sound_group_get_pan = __root.ma_sound_group_get_pan;
    pub const ma_sound_group_set_pan_mode = __root.ma_sound_group_set_pan_mode;
    pub const ma_sound_group_get_pan_mode = __root.ma_sound_group_get_pan_mode;
    pub const ma_sound_group_set_pitch = __root.ma_sound_group_set_pitch;
    pub const ma_sound_group_get_pitch = __root.ma_sound_group_get_pitch;
    pub const ma_sound_group_set_spatialization_enabled = __root.ma_sound_group_set_spatialization_enabled;
    pub const ma_sound_group_is_spatialization_enabled = __root.ma_sound_group_is_spatialization_enabled;
    pub const ma_sound_group_set_pinned_listener_index = __root.ma_sound_group_set_pinned_listener_index;
    pub const ma_sound_group_get_pinned_listener_index = __root.ma_sound_group_get_pinned_listener_index;
    pub const ma_sound_group_get_listener_index = __root.ma_sound_group_get_listener_index;
    pub const ma_sound_group_get_direction_to_listener = __root.ma_sound_group_get_direction_to_listener;
    pub const ma_sound_group_set_position = __root.ma_sound_group_set_position;
    pub const ma_sound_group_get_position = __root.ma_sound_group_get_position;
    pub const ma_sound_group_set_direction = __root.ma_sound_group_set_direction;
    pub const ma_sound_group_get_direction = __root.ma_sound_group_get_direction;
    pub const ma_sound_group_set_velocity = __root.ma_sound_group_set_velocity;
    pub const ma_sound_group_get_velocity = __root.ma_sound_group_get_velocity;
    pub const ma_sound_group_set_attenuation_model = __root.ma_sound_group_set_attenuation_model;
    pub const ma_sound_group_get_attenuation_model = __root.ma_sound_group_get_attenuation_model;
    pub const ma_sound_group_set_positioning = __root.ma_sound_group_set_positioning;
    pub const ma_sound_group_get_positioning = __root.ma_sound_group_get_positioning;
    pub const ma_sound_group_set_rolloff = __root.ma_sound_group_set_rolloff;
    pub const ma_sound_group_get_rolloff = __root.ma_sound_group_get_rolloff;
    pub const ma_sound_group_set_min_gain = __root.ma_sound_group_set_min_gain;
    pub const ma_sound_group_get_min_gain = __root.ma_sound_group_get_min_gain;
    pub const ma_sound_group_set_max_gain = __root.ma_sound_group_set_max_gain;
    pub const ma_sound_group_get_max_gain = __root.ma_sound_group_get_max_gain;
    pub const ma_sound_group_set_min_distance = __root.ma_sound_group_set_min_distance;
    pub const ma_sound_group_get_min_distance = __root.ma_sound_group_get_min_distance;
    pub const ma_sound_group_set_max_distance = __root.ma_sound_group_set_max_distance;
    pub const ma_sound_group_get_max_distance = __root.ma_sound_group_get_max_distance;
    pub const ma_sound_group_set_cone = __root.ma_sound_group_set_cone;
    pub const ma_sound_group_get_cone = __root.ma_sound_group_get_cone;
    pub const ma_sound_group_set_doppler_factor = __root.ma_sound_group_set_doppler_factor;
    pub const ma_sound_group_get_doppler_factor = __root.ma_sound_group_get_doppler_factor;
    pub const ma_sound_group_set_directional_attenuation_factor = __root.ma_sound_group_set_directional_attenuation_factor;
    pub const ma_sound_group_get_directional_attenuation_factor = __root.ma_sound_group_get_directional_attenuation_factor;
    pub const ma_sound_group_set_fade_in_pcm_frames = __root.ma_sound_group_set_fade_in_pcm_frames;
    pub const ma_sound_group_set_fade_in_milliseconds = __root.ma_sound_group_set_fade_in_milliseconds;
    pub const ma_sound_group_get_current_fade_volume = __root.ma_sound_group_get_current_fade_volume;
    pub const ma_sound_group_set_start_time_in_pcm_frames = __root.ma_sound_group_set_start_time_in_pcm_frames;
    pub const ma_sound_group_set_start_time_in_milliseconds = __root.ma_sound_group_set_start_time_in_milliseconds;
    pub const ma_sound_group_set_stop_time_in_pcm_frames = __root.ma_sound_group_set_stop_time_in_pcm_frames;
    pub const ma_sound_group_set_stop_time_in_milliseconds = __root.ma_sound_group_set_stop_time_in_milliseconds;
    pub const ma_sound_group_is_playing = __root.ma_sound_group_is_playing;
    pub const ma_sound_group_get_time_in_pcm_frames = __root.ma_sound_group_get_time_in_pcm_frames;
    pub const uninit = __root.ma_sound_uninit;
    pub const get_engine = __root.ma_sound_get_engine;
    pub const get_data_source = __root.ma_sound_get_data_source;
    pub const start = __root.ma_sound_start;
    pub const stop = __root.ma_sound_stop;
    pub const stop_with_fade_in_pcm_frames = __root.ma_sound_stop_with_fade_in_pcm_frames;
    pub const stop_with_fade_in_milliseconds = __root.ma_sound_stop_with_fade_in_milliseconds;
    pub const set_volume = __root.ma_sound_set_volume;
    pub const get_volume = __root.ma_sound_get_volume;
    pub const set_pan = __root.ma_sound_set_pan;
    pub const get_pan = __root.ma_sound_get_pan;
    pub const set_pan_mode = __root.ma_sound_set_pan_mode;
    pub const get_pan_mode = __root.ma_sound_get_pan_mode;
    pub const set_pitch = __root.ma_sound_set_pitch;
    pub const get_pitch = __root.ma_sound_get_pitch;
    pub const set_spatialization_enabled = __root.ma_sound_set_spatialization_enabled;
    pub const is_spatialization_enabled = __root.ma_sound_is_spatialization_enabled;
    pub const set_pinned_listener_index = __root.ma_sound_set_pinned_listener_index;
    pub const get_pinned_listener_index = __root.ma_sound_get_pinned_listener_index;
    pub const get_listener_index = __root.ma_sound_get_listener_index;
    pub const get_direction_to_listener = __root.ma_sound_get_direction_to_listener;
    pub const set_position = __root.ma_sound_set_position;
    pub const get_position = __root.ma_sound_get_position;
    pub const set_direction = __root.ma_sound_set_direction;
    pub const get_direction = __root.ma_sound_get_direction;
    pub const set_velocity = __root.ma_sound_set_velocity;
    pub const get_velocity = __root.ma_sound_get_velocity;
    pub const set_attenuation_model = __root.ma_sound_set_attenuation_model;
    pub const get_attenuation_model = __root.ma_sound_get_attenuation_model;
    pub const set_positioning = __root.ma_sound_set_positioning;
    pub const get_positioning = __root.ma_sound_get_positioning;
    pub const set_rolloff = __root.ma_sound_set_rolloff;
    pub const get_rolloff = __root.ma_sound_get_rolloff;
    pub const set_min_gain = __root.ma_sound_set_min_gain;
    pub const get_min_gain = __root.ma_sound_get_min_gain;
    pub const set_max_gain = __root.ma_sound_set_max_gain;
    pub const get_max_gain = __root.ma_sound_get_max_gain;
    pub const set_min_distance = __root.ma_sound_set_min_distance;
    pub const get_min_distance = __root.ma_sound_get_min_distance;
    pub const set_max_distance = __root.ma_sound_set_max_distance;
    pub const get_max_distance = __root.ma_sound_get_max_distance;
    pub const set_cone = __root.ma_sound_set_cone;
    pub const get_cone = __root.ma_sound_get_cone;
    pub const set_doppler_factor = __root.ma_sound_set_doppler_factor;
    pub const get_doppler_factor = __root.ma_sound_get_doppler_factor;
    pub const set_directional_attenuation_factor = __root.ma_sound_set_directional_attenuation_factor;
    pub const get_directional_attenuation_factor = __root.ma_sound_get_directional_attenuation_factor;
    pub const set_fade_in_pcm_frames = __root.ma_sound_set_fade_in_pcm_frames;
    pub const set_fade_in_milliseconds = __root.ma_sound_set_fade_in_milliseconds;
    pub const set_fade_start_in_pcm_frames = __root.ma_sound_set_fade_start_in_pcm_frames;
    pub const set_fade_start_in_milliseconds = __root.ma_sound_set_fade_start_in_milliseconds;
    pub const get_current_fade_volume = __root.ma_sound_get_current_fade_volume;
    pub const set_start_time_in_pcm_frames = __root.ma_sound_set_start_time_in_pcm_frames;
    pub const set_start_time_in_milliseconds = __root.ma_sound_set_start_time_in_milliseconds;
    pub const set_stop_time_in_pcm_frames = __root.ma_sound_set_stop_time_in_pcm_frames;
    pub const set_stop_time_in_milliseconds = __root.ma_sound_set_stop_time_in_milliseconds;
    pub const set_stop_time_with_fade_in_pcm_frames = __root.ma_sound_set_stop_time_with_fade_in_pcm_frames;
    pub const set_stop_time_with_fade_in_milliseconds = __root.ma_sound_set_stop_time_with_fade_in_milliseconds;
    pub const is_playing = __root.ma_sound_is_playing;
    pub const get_time_in_pcm_frames = __root.ma_sound_get_time_in_pcm_frames;
    pub const get_time_in_milliseconds = __root.ma_sound_get_time_in_milliseconds;
    pub const set_looping = __root.ma_sound_set_looping;
    pub const is_looping = __root.ma_sound_is_looping;
    pub const at_end = __root.ma_sound_at_end;
    pub const seek_to_pcm_frame = __root.ma_sound_seek_to_pcm_frame;
    pub const seek_to_second = __root.ma_sound_seek_to_second;
    pub const get_data_format = __root.ma_sound_get_data_format;
    pub const get_cursor_in_pcm_frames = __root.ma_sound_get_cursor_in_pcm_frames;
    pub const get_length_in_pcm_frames = __root.ma_sound_get_length_in_pcm_frames;
    pub const get_cursor_in_seconds = __root.ma_sound_get_cursor_in_seconds;
    pub const get_length_in_seconds = __root.ma_sound_get_length_in_seconds;
    pub const set_end_callback = __root.ma_sound_set_end_callback;
    pub const group_uninit = __root.ma_sound_group_uninit;
    pub const group_get_engine = __root.ma_sound_group_get_engine;
    pub const group_start = __root.ma_sound_group_start;
    pub const group_stop = __root.ma_sound_group_stop;
    pub const group_set_volume = __root.ma_sound_group_set_volume;
    pub const group_get_volume = __root.ma_sound_group_get_volume;
    pub const group_set_pan = __root.ma_sound_group_set_pan;
    pub const group_get_pan = __root.ma_sound_group_get_pan;
    pub const group_set_pan_mode = __root.ma_sound_group_set_pan_mode;
    pub const group_get_pan_mode = __root.ma_sound_group_get_pan_mode;
    pub const group_set_pitch = __root.ma_sound_group_set_pitch;
    pub const group_get_pitch = __root.ma_sound_group_get_pitch;
    pub const group_set_spatialization_enabled = __root.ma_sound_group_set_spatialization_enabled;
    pub const group_is_spatialization_enabled = __root.ma_sound_group_is_spatialization_enabled;
    pub const group_set_pinned_listener_index = __root.ma_sound_group_set_pinned_listener_index;
    pub const group_get_pinned_listener_index = __root.ma_sound_group_get_pinned_listener_index;
    pub const group_get_listener_index = __root.ma_sound_group_get_listener_index;
    pub const group_get_direction_to_listener = __root.ma_sound_group_get_direction_to_listener;
    pub const group_set_position = __root.ma_sound_group_set_position;
    pub const group_get_position = __root.ma_sound_group_get_position;
    pub const group_set_direction = __root.ma_sound_group_set_direction;
    pub const group_get_direction = __root.ma_sound_group_get_direction;
    pub const group_set_velocity = __root.ma_sound_group_set_velocity;
    pub const group_get_velocity = __root.ma_sound_group_get_velocity;
    pub const group_set_attenuation_model = __root.ma_sound_group_set_attenuation_model;
    pub const group_get_attenuation_model = __root.ma_sound_group_get_attenuation_model;
    pub const group_set_positioning = __root.ma_sound_group_set_positioning;
    pub const group_get_positioning = __root.ma_sound_group_get_positioning;
    pub const group_set_rolloff = __root.ma_sound_group_set_rolloff;
    pub const group_get_rolloff = __root.ma_sound_group_get_rolloff;
    pub const group_set_min_gain = __root.ma_sound_group_set_min_gain;
    pub const group_get_min_gain = __root.ma_sound_group_get_min_gain;
    pub const group_set_max_gain = __root.ma_sound_group_set_max_gain;
    pub const group_get_max_gain = __root.ma_sound_group_get_max_gain;
    pub const group_set_min_distance = __root.ma_sound_group_set_min_distance;
    pub const group_get_min_distance = __root.ma_sound_group_get_min_distance;
    pub const group_set_max_distance = __root.ma_sound_group_set_max_distance;
    pub const group_get_max_distance = __root.ma_sound_group_get_max_distance;
    pub const group_set_cone = __root.ma_sound_group_set_cone;
    pub const group_get_cone = __root.ma_sound_group_get_cone;
    pub const group_set_doppler_factor = __root.ma_sound_group_set_doppler_factor;
    pub const group_get_doppler_factor = __root.ma_sound_group_get_doppler_factor;
    pub const group_set_directional_attenuation_factor = __root.ma_sound_group_set_directional_attenuation_factor;
    pub const group_get_directional_attenuation_factor = __root.ma_sound_group_get_directional_attenuation_factor;
    pub const group_set_fade_in_pcm_frames = __root.ma_sound_group_set_fade_in_pcm_frames;
    pub const group_set_fade_in_milliseconds = __root.ma_sound_group_set_fade_in_milliseconds;
    pub const group_get_current_fade_volume = __root.ma_sound_group_get_current_fade_volume;
    pub const group_set_start_time_in_pcm_frames = __root.ma_sound_group_set_start_time_in_pcm_frames;
    pub const group_set_start_time_in_milliseconds = __root.ma_sound_group_set_start_time_in_milliseconds;
    pub const group_set_stop_time_in_pcm_frames = __root.ma_sound_group_set_stop_time_in_pcm_frames;
    pub const group_set_stop_time_in_milliseconds = __root.ma_sound_group_set_stop_time_in_milliseconds;
    pub const group_is_playing = __root.ma_sound_group_is_playing;
    pub const group_get_time_in_pcm_frames = __root.ma_sound_group_get_time_in_pcm_frames;
};
pub const ma_sound = struct_ma_sound;
pub const struct_ma_sound_inlined = extern struct {
    sound: ma_sound align(2) = @import("std").mem.zeroes(ma_sound),
    pNext: [*c]ma_sound_inlined align(2) = null,
    pPrev: [*c]ma_sound_inlined align(2) = null,
};
pub const ma_sound_inlined = struct_ma_sound_inlined;
pub const ma_engine_process_proc = ?*const fn (pUserData: ?*anyopaque, pFramesOut: [*c]f32, frameCount: ma_uint64) callconv(.c) void;
pub const struct_ma_engine = extern struct {
    nodeGraph: ma_node_graph align(2) = @import("std").mem.zeroes(ma_node_graph),
    pResourceManager: [*c]ma_resource_manager align(2) = null,
    pDevice: [*c]ma_device align(2) = null,
    pLog: [*c]ma_log align(2) = null,
    sampleRate: ma_uint32 align(2) = 0,
    listenerCount: ma_uint32 align(2) = 0,
    listeners: [4]ma_spatializer_listener = @import("std").mem.zeroes([4]ma_spatializer_listener),
    allocationCallbacks: ma_allocation_callbacks = @import("std").mem.zeroes(ma_allocation_callbacks),
    ownsResourceManager: ma_bool8 = 0,
    ownsDevice: ma_bool8 = 0,
    inlinedSoundLock: ma_spinlock align(2) = 0,
    pInlinedSoundHead: [*c]ma_sound_inlined align(2) = null,
    inlinedSoundCount: ma_uint32 align(2) = 0,
    gainSmoothTimeInFrames: ma_uint32 align(2) = 0,
    defaultVolumeSmoothTimeInPCMFrames: ma_uint32 align(2) = 0,
    monoExpansionMode: ma_mono_expansion_mode align(2) = @import("std").mem.zeroes(ma_mono_expansion_mode),
    onProcess: ma_engine_process_proc align(2) = null,
    pProcessUserData: ?*anyopaque align(2) = null,
    pub const ma_engine_node_config_init = __root.ma_engine_node_config_init;
    pub const ma_sound_config_init_2 = __root.ma_sound_config_init_2;
    pub const ma_sound_group_config_init_2 = __root.ma_sound_group_config_init_2;
    pub const ma_engine_uninit = __root.ma_engine_uninit;
    pub const ma_engine_read_pcm_frames = __root.ma_engine_read_pcm_frames;
    pub const ma_engine_get_node_graph = __root.ma_engine_get_node_graph;
    pub const ma_engine_get_resource_manager = __root.ma_engine_get_resource_manager;
    pub const ma_engine_get_device = __root.ma_engine_get_device;
    pub const ma_engine_get_log = __root.ma_engine_get_log;
    pub const ma_engine_get_endpoint = __root.ma_engine_get_endpoint;
    pub const ma_engine_get_time_in_pcm_frames = __root.ma_engine_get_time_in_pcm_frames;
    pub const ma_engine_get_time_in_milliseconds = __root.ma_engine_get_time_in_milliseconds;
    pub const ma_engine_set_time_in_pcm_frames = __root.ma_engine_set_time_in_pcm_frames;
    pub const ma_engine_set_time_in_milliseconds = __root.ma_engine_set_time_in_milliseconds;
    pub const ma_engine_get_time = __root.ma_engine_get_time;
    pub const ma_engine_set_time = __root.ma_engine_set_time;
    pub const ma_engine_get_channels = __root.ma_engine_get_channels;
    pub const ma_engine_get_sample_rate = __root.ma_engine_get_sample_rate;
    pub const ma_engine_start = __root.ma_engine_start;
    pub const ma_engine_stop = __root.ma_engine_stop;
    pub const ma_engine_set_volume = __root.ma_engine_set_volume;
    pub const ma_engine_get_volume = __root.ma_engine_get_volume;
    pub const ma_engine_set_gain_db = __root.ma_engine_set_gain_db;
    pub const ma_engine_get_gain_db = __root.ma_engine_get_gain_db;
    pub const ma_engine_get_listener_count = __root.ma_engine_get_listener_count;
    pub const ma_engine_find_closest_listener = __root.ma_engine_find_closest_listener;
    pub const ma_engine_listener_set_position = __root.ma_engine_listener_set_position;
    pub const ma_engine_listener_get_position = __root.ma_engine_listener_get_position;
    pub const ma_engine_listener_set_direction = __root.ma_engine_listener_set_direction;
    pub const ma_engine_listener_get_direction = __root.ma_engine_listener_get_direction;
    pub const ma_engine_listener_set_velocity = __root.ma_engine_listener_set_velocity;
    pub const ma_engine_listener_get_velocity = __root.ma_engine_listener_get_velocity;
    pub const ma_engine_listener_set_cone = __root.ma_engine_listener_set_cone;
    pub const ma_engine_listener_get_cone = __root.ma_engine_listener_get_cone;
    pub const ma_engine_listener_set_world_up = __root.ma_engine_listener_set_world_up;
    pub const ma_engine_listener_get_world_up = __root.ma_engine_listener_get_world_up;
    pub const ma_engine_listener_set_enabled = __root.ma_engine_listener_set_enabled;
    pub const ma_engine_listener_is_enabled = __root.ma_engine_listener_is_enabled;
    pub const ma_engine_play_sound_ex = __root.ma_engine_play_sound_ex;
    pub const ma_engine_play_sound = __root.ma_engine_play_sound;
    pub const ma_sound_init_from_file = __root.ma_sound_init_from_file;
    pub const ma_sound_init_from_file_w = __root.ma_sound_init_from_file_w;
    pub const ma_sound_init_copy = __root.ma_sound_init_copy;
    pub const ma_sound_init_from_data_source = __root.ma_sound_init_from_data_source;
    pub const ma_sound_init_ex = __root.ma_sound_init_ex;
    pub const ma_sound_group_init = __root.ma_sound_group_init;
    pub const ma_sound_group_init_ex = __root.ma_sound_group_init_ex;
    pub const node_config_init = __root.ma_engine_node_config_init;
    pub const @"2" = __root.ma_sound_config_init_2;
    pub const uninit = __root.ma_engine_uninit;
    pub const read_pcm_frames = __root.ma_engine_read_pcm_frames;
    pub const get_node_graph = __root.ma_engine_get_node_graph;
    pub const get_resource_manager = __root.ma_engine_get_resource_manager;
    pub const get_device = __root.ma_engine_get_device;
    pub const get_log = __root.ma_engine_get_log;
    pub const get_endpoint = __root.ma_engine_get_endpoint;
    pub const get_time_in_pcm_frames = __root.ma_engine_get_time_in_pcm_frames;
    pub const get_time_in_milliseconds = __root.ma_engine_get_time_in_milliseconds;
    pub const set_time_in_pcm_frames = __root.ma_engine_set_time_in_pcm_frames;
    pub const set_time_in_milliseconds = __root.ma_engine_set_time_in_milliseconds;
    pub const get_time = __root.ma_engine_get_time;
    pub const set_time = __root.ma_engine_set_time;
    pub const get_channels = __root.ma_engine_get_channels;
    pub const get_sample_rate = __root.ma_engine_get_sample_rate;
    pub const start = __root.ma_engine_start;
    pub const stop = __root.ma_engine_stop;
    pub const set_volume = __root.ma_engine_set_volume;
    pub const get_volume = __root.ma_engine_get_volume;
    pub const set_gain_db = __root.ma_engine_set_gain_db;
    pub const get_gain_db = __root.ma_engine_get_gain_db;
    pub const get_listener_count = __root.ma_engine_get_listener_count;
    pub const find_closest_listener = __root.ma_engine_find_closest_listener;
    pub const listener_set_position = __root.ma_engine_listener_set_position;
    pub const listener_get_position = __root.ma_engine_listener_get_position;
    pub const listener_set_direction = __root.ma_engine_listener_set_direction;
    pub const listener_get_direction = __root.ma_engine_listener_get_direction;
    pub const listener_set_velocity = __root.ma_engine_listener_set_velocity;
    pub const listener_get_velocity = __root.ma_engine_listener_get_velocity;
    pub const listener_set_cone = __root.ma_engine_listener_set_cone;
    pub const listener_get_cone = __root.ma_engine_listener_get_cone;
    pub const listener_set_world_up = __root.ma_engine_listener_set_world_up;
    pub const listener_get_world_up = __root.ma_engine_listener_get_world_up;
    pub const listener_set_enabled = __root.ma_engine_listener_set_enabled;
    pub const listener_is_enabled = __root.ma_engine_listener_is_enabled;
    pub const play_sound_ex = __root.ma_engine_play_sound_ex;
    pub const play_sound = __root.ma_engine_play_sound;
    pub const file = __root.ma_sound_init_from_file;
    pub const w = __root.ma_sound_init_from_file_w;
    pub const copy = __root.ma_sound_init_copy;
    pub const source = __root.ma_sound_init_from_data_source;
    pub const ex = __root.ma_sound_init_ex;
    pub const init = __root.ma_sound_group_init;
};
pub const ma_engine = struct_ma_engine;
pub const MA_SOUND_FLAG_STREAM: c_int = 1;
pub const MA_SOUND_FLAG_DECODE: c_int = 2;
pub const MA_SOUND_FLAG_ASYNC: c_int = 4;
pub const MA_SOUND_FLAG_WAIT_INIT: c_int = 8;
pub const MA_SOUND_FLAG_UNKNOWN_LENGTH: c_int = 16;
pub const MA_SOUND_FLAG_LOOPING: c_int = 32;
pub const MA_SOUND_FLAG_NO_DEFAULT_ATTACHMENT: c_int = 4096;
pub const MA_SOUND_FLAG_NO_PITCH: c_int = 8192;
pub const MA_SOUND_FLAG_NO_SPATIALIZATION: c_int = 16384;
pub const ma_sound_flags = c_uint;
pub const ma_engine_node_type_sound: c_int = 0;
pub const ma_engine_node_type_group: c_int = 1;
pub const ma_engine_node_type = c_uint;
pub const ma_engine_node_config = extern struct {
    pEngine: [*c]ma_engine align(2) = null,
    type: ma_engine_node_type align(2) = @import("std").mem.zeroes(ma_engine_node_type),
    channelsIn: ma_uint32 align(2) = 0,
    channelsOut: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    volumeSmoothTimeInPCMFrames: ma_uint32 align(2) = 0,
    monoExpansionMode: ma_mono_expansion_mode align(2) = @import("std").mem.zeroes(ma_mono_expansion_mode),
    isPitchDisabled: ma_bool8 = 0,
    isSpatializationDisabled: ma_bool8 = 0,
    pinnedListenerIndex: ma_uint8 = 0,
    pub const ma_engine_node_get_heap_size = __root.ma_engine_node_get_heap_size;
    pub const ma_engine_node_init_preallocated = __root.ma_engine_node_init_preallocated;
    pub const ma_engine_node_init = __root.ma_engine_node_init;
    pub const size = __root.ma_engine_node_get_heap_size;
    pub const preallocated = __root.ma_engine_node_init_preallocated;
    pub const init = __root.ma_engine_node_init;
};
pub extern fn ma_engine_node_config_init(pEngine: [*c]ma_engine, @"type": ma_engine_node_type, flags: ma_uint32) ma_engine_node_config;
const struct_unnamed_100 = extern struct {
    volumeBeg: ma_atomic_float = @import("std").mem.zeroes(ma_atomic_float),
    volumeEnd: ma_atomic_float = @import("std").mem.zeroes(ma_atomic_float),
    fadeLengthInFrames: ma_atomic_uint64 = @import("std").mem.zeroes(ma_atomic_uint64),
    absoluteGlobalTimeInFrames: ma_atomic_uint64 = @import("std").mem.zeroes(ma_atomic_uint64),
};
pub const ma_engine_node = extern struct {
    baseNode: ma_node_base align(2) = @import("std").mem.zeroes(ma_node_base),
    pEngine: [*c]ma_engine align(2) = null,
    sampleRate: ma_uint32 align(2) = 0,
    volumeSmoothTimeInPCMFrames: ma_uint32 align(2) = 0,
    monoExpansionMode: ma_mono_expansion_mode align(2) = @import("std").mem.zeroes(ma_mono_expansion_mode),
    fader: ma_fader = @import("std").mem.zeroes(ma_fader),
    resampler: ma_linear_resampler = @import("std").mem.zeroes(ma_linear_resampler),
    spatializer: ma_spatializer = @import("std").mem.zeroes(ma_spatializer),
    panner: ma_panner = @import("std").mem.zeroes(ma_panner),
    volumeGainer: ma_gainer = @import("std").mem.zeroes(ma_gainer),
    volume: ma_atomic_float = @import("std").mem.zeroes(ma_atomic_float),
    pitch: f32 align(2) = 0,
    oldPitch: f32 align(2) = 0,
    oldDopplerPitch: f32 align(2) = 0,
    isPitchDisabled: ma_bool32 align(2) = 0,
    isSpatializationDisabled: ma_bool32 align(2) = 0,
    pinnedListenerIndex: ma_uint32 align(2) = 0,
    fadeSettings: struct_unnamed_100 = @import("std").mem.zeroes(struct_unnamed_100),
    _ownsHeap: ma_bool8 = 0,
    _pHeap: ?*anyopaque align(1) = null,
    pub const ma_engine_node_uninit = __root.ma_engine_node_uninit;
    pub const uninit = __root.ma_engine_node_uninit;
};
pub extern fn ma_engine_node_get_heap_size(pConfig: [*c]const ma_engine_node_config, pHeapSizeInBytes: [*c]usize) ma_result;
pub extern fn ma_engine_node_init_preallocated(pConfig: [*c]const ma_engine_node_config, pHeap: ?*anyopaque, pEngineNode: [*c]ma_engine_node) ma_result;
pub extern fn ma_engine_node_init(pConfig: [*c]const ma_engine_node_config, pAllocationCallbacks: [*c]const ma_allocation_callbacks, pEngineNode: [*c]ma_engine_node) ma_result;
pub extern fn ma_engine_node_uninit(pEngineNode: [*c]ma_engine_node, pAllocationCallbacks: [*c]const ma_allocation_callbacks) void;
pub const ma_sound_config = extern struct {
    pFilePath: [*c]const u8 align(2) = null,
    pFilePathW: [*c]const wchar_t align(2) = null,
    pDataSource: ?*ma_data_source align(2) = null,
    pInitialAttachment: ?*ma_node align(2) = null,
    initialAttachmentInputBusIndex: ma_uint32 align(2) = 0,
    channelsIn: ma_uint32 align(2) = 0,
    channelsOut: ma_uint32 align(2) = 0,
    monoExpansionMode: ma_mono_expansion_mode align(2) = @import("std").mem.zeroes(ma_mono_expansion_mode),
    flags: ma_uint32 align(2) = 0,
    volumeSmoothTimeInPCMFrames: ma_uint32 align(2) = 0,
    initialSeekPointInPCMFrames: ma_uint64 align(2) = 0,
    rangeBegInPCMFrames: ma_uint64 align(2) = 0,
    rangeEndInPCMFrames: ma_uint64 align(2) = 0,
    loopPointBegInPCMFrames: ma_uint64 align(2) = 0,
    loopPointEndInPCMFrames: ma_uint64 align(2) = 0,
    endCallback: ma_sound_end_proc align(2) = null,
    pEndCallbackUserData: ?*anyopaque align(2) = null,
    initNotifications: ma_resource_manager_pipeline_notifications = @import("std").mem.zeroes(ma_resource_manager_pipeline_notifications),
    pDoneFence: [*c]ma_fence align(2) = null,
    isLooping: ma_bool32 align(2) = 0,
};
pub extern fn ma_sound_config_init() ma_sound_config;
pub extern fn ma_sound_config_init_2(pEngine: [*c]ma_engine) ma_sound_config;
pub const ma_sound_group_config = ma_sound_config;
pub const ma_sound_group = ma_sound;
pub extern fn ma_sound_group_config_init() ma_sound_group_config;
pub extern fn ma_sound_group_config_init_2(pEngine: [*c]ma_engine) ma_sound_group_config;
pub const ma_engine_config = extern struct {
    pResourceManager: [*c]ma_resource_manager align(2) = null,
    pContext: [*c]ma_context align(2) = null,
    pDevice: [*c]ma_device align(2) = null,
    pPlaybackDeviceID: [*c]ma_device_id align(2) = null,
    dataCallback: ma_device_data_proc align(2) = null,
    notificationCallback: ma_device_notification_proc align(2) = null,
    pLog: [*c]ma_log align(2) = null,
    listenerCount: ma_uint32 align(2) = 0,
    channels: ma_uint32 align(2) = 0,
    sampleRate: ma_uint32 align(2) = 0,
    periodSizeInFrames: ma_uint32 align(2) = 0,
    periodSizeInMilliseconds: ma_uint32 align(2) = 0,
    gainSmoothTimeInFrames: ma_uint32 align(2) = 0,
    gainSmoothTimeInMilliseconds: ma_uint32 align(2) = 0,
    defaultVolumeSmoothTimeInPCMFrames: ma_uint32 align(2) = 0,
    preMixStackSizeInBytes: ma_uint32 align(2) = 0,
    allocationCallbacks: ma_allocation_callbacks = @import("std").mem.zeroes(ma_allocation_callbacks),
    noAutoStart: ma_bool32 align(2) = 0,
    noDevice: ma_bool32 align(2) = 0,
    monoExpansionMode: ma_mono_expansion_mode align(2) = @import("std").mem.zeroes(ma_mono_expansion_mode),
    pResourceManagerVFS: ?*ma_vfs align(2) = null,
    onProcess: ma_engine_process_proc align(2) = null,
    pProcessUserData: ?*anyopaque align(2) = null,
    pub const ma_engine_init = __root.ma_engine_init;
    pub const init = __root.ma_engine_init;
};
pub extern fn ma_engine_config_init() ma_engine_config;
pub extern fn ma_engine_init(pConfig: [*c]const ma_engine_config, pEngine: [*c]ma_engine) ma_result;
pub extern fn ma_engine_uninit(pEngine: [*c]ma_engine) void;
pub extern fn ma_engine_read_pcm_frames(pEngine: [*c]ma_engine, pFramesOut: ?*anyopaque, frameCount: ma_uint64, pFramesRead: [*c]ma_uint64) ma_result;
pub extern fn ma_engine_get_node_graph(pEngine: [*c]ma_engine) [*c]ma_node_graph;
pub extern fn ma_engine_get_resource_manager(pEngine: [*c]ma_engine) [*c]ma_resource_manager;
pub extern fn ma_engine_get_device(pEngine: [*c]ma_engine) [*c]ma_device;
pub extern fn ma_engine_get_log(pEngine: [*c]ma_engine) [*c]ma_log;
pub extern fn ma_engine_get_endpoint(pEngine: [*c]ma_engine) ?*ma_node;
pub extern fn ma_engine_get_time_in_pcm_frames(pEngine: [*c]const ma_engine) ma_uint64;
pub extern fn ma_engine_get_time_in_milliseconds(pEngine: [*c]const ma_engine) ma_uint64;
pub extern fn ma_engine_set_time_in_pcm_frames(pEngine: [*c]ma_engine, globalTime: ma_uint64) ma_result;
pub extern fn ma_engine_set_time_in_milliseconds(pEngine: [*c]ma_engine, globalTime: ma_uint64) ma_result;
pub extern fn ma_engine_get_time(pEngine: [*c]const ma_engine) ma_uint64;
pub extern fn ma_engine_set_time(pEngine: [*c]ma_engine, globalTime: ma_uint64) ma_result;
pub extern fn ma_engine_get_channels(pEngine: [*c]const ma_engine) ma_uint32;
pub extern fn ma_engine_get_sample_rate(pEngine: [*c]const ma_engine) ma_uint32;
pub extern fn ma_engine_start(pEngine: [*c]ma_engine) ma_result;
pub extern fn ma_engine_stop(pEngine: [*c]ma_engine) ma_result;
pub extern fn ma_engine_set_volume(pEngine: [*c]ma_engine, volume: f32) ma_result;
pub extern fn ma_engine_get_volume(pEngine: [*c]ma_engine) f32;
pub extern fn ma_engine_set_gain_db(pEngine: [*c]ma_engine, gainDB: f32) ma_result;
pub extern fn ma_engine_get_gain_db(pEngine: [*c]ma_engine) f32;
pub extern fn ma_engine_get_listener_count(pEngine: [*c]const ma_engine) ma_uint32;
pub extern fn ma_engine_find_closest_listener(pEngine: [*c]const ma_engine, absolutePosX: f32, absolutePosY: f32, absolutePosZ: f32) ma_uint32;
pub extern fn ma_engine_listener_set_position(pEngine: [*c]ma_engine, listenerIndex: ma_uint32, x: f32, y: f32, z: f32) void;
pub extern fn ma_engine_listener_get_position(pEngine: [*c]const ma_engine, listenerIndex: ma_uint32) ma_vec3f;
pub extern fn ma_engine_listener_set_direction(pEngine: [*c]ma_engine, listenerIndex: ma_uint32, x: f32, y: f32, z: f32) void;
pub extern fn ma_engine_listener_get_direction(pEngine: [*c]const ma_engine, listenerIndex: ma_uint32) ma_vec3f;
pub extern fn ma_engine_listener_set_velocity(pEngine: [*c]ma_engine, listenerIndex: ma_uint32, x: f32, y: f32, z: f32) void;
pub extern fn ma_engine_listener_get_velocity(pEngine: [*c]const ma_engine, listenerIndex: ma_uint32) ma_vec3f;
pub extern fn ma_engine_listener_set_cone(pEngine: [*c]ma_engine, listenerIndex: ma_uint32, innerAngleInRadians: f32, outerAngleInRadians: f32, outerGain: f32) void;
pub extern fn ma_engine_listener_get_cone(pEngine: [*c]const ma_engine, listenerIndex: ma_uint32, pInnerAngleInRadians: [*c]f32, pOuterAngleInRadians: [*c]f32, pOuterGain: [*c]f32) void;
pub extern fn ma_engine_listener_set_world_up(pEngine: [*c]ma_engine, listenerIndex: ma_uint32, x: f32, y: f32, z: f32) void;
pub extern fn ma_engine_listener_get_world_up(pEngine: [*c]const ma_engine, listenerIndex: ma_uint32) ma_vec3f;
pub extern fn ma_engine_listener_set_enabled(pEngine: [*c]ma_engine, listenerIndex: ma_uint32, isEnabled: ma_bool32) void;
pub extern fn ma_engine_listener_is_enabled(pEngine: [*c]const ma_engine, listenerIndex: ma_uint32) ma_bool32;
pub extern fn ma_engine_play_sound_ex(pEngine: [*c]ma_engine, pFilePath: [*c]const u8, pNode: ?*ma_node, nodeInputBusIndex: ma_uint32) ma_result;
pub extern fn ma_engine_play_sound(pEngine: [*c]ma_engine, pFilePath: [*c]const u8, pGroup: [*c]ma_sound_group) ma_result;
pub extern fn ma_sound_init_from_file(pEngine: [*c]ma_engine, pFilePath: [*c]const u8, flags: ma_uint32, pGroup: [*c]ma_sound_group, pDoneFence: [*c]ma_fence, pSound: [*c]ma_sound) ma_result;
pub extern fn ma_sound_init_from_file_w(pEngine: [*c]ma_engine, pFilePath: [*c]const wchar_t, flags: ma_uint32, pGroup: [*c]ma_sound_group, pDoneFence: [*c]ma_fence, pSound: [*c]ma_sound) ma_result;
pub extern fn ma_sound_init_copy(pEngine: [*c]ma_engine, pExistingSound: [*c]const ma_sound, flags: ma_uint32, pGroup: [*c]ma_sound_group, pSound: [*c]ma_sound) ma_result;
pub extern fn ma_sound_init_from_data_source(pEngine: [*c]ma_engine, pDataSource: ?*ma_data_source, flags: ma_uint32, pGroup: [*c]ma_sound_group, pSound: [*c]ma_sound) ma_result;
pub extern fn ma_sound_init_ex(pEngine: [*c]ma_engine, pConfig: [*c]const ma_sound_config, pSound: [*c]ma_sound) ma_result;
pub extern fn ma_sound_uninit(pSound: [*c]ma_sound) void;
pub extern fn ma_sound_get_engine(pSound: [*c]const ma_sound) [*c]ma_engine;
pub extern fn ma_sound_get_data_source(pSound: [*c]const ma_sound) ?*ma_data_source;
pub extern fn ma_sound_start(pSound: [*c]ma_sound) ma_result;
pub extern fn ma_sound_stop(pSound: [*c]ma_sound) ma_result;
pub extern fn ma_sound_stop_with_fade_in_pcm_frames(pSound: [*c]ma_sound, fadeLengthInFrames: ma_uint64) ma_result;
pub extern fn ma_sound_stop_with_fade_in_milliseconds(pSound: [*c]ma_sound, fadeLengthInFrames: ma_uint64) ma_result;
pub extern fn ma_sound_set_volume(pSound: [*c]ma_sound, volume: f32) void;
pub extern fn ma_sound_get_volume(pSound: [*c]const ma_sound) f32;
pub extern fn ma_sound_set_pan(pSound: [*c]ma_sound, pan: f32) void;
pub extern fn ma_sound_get_pan(pSound: [*c]const ma_sound) f32;
pub extern fn ma_sound_set_pan_mode(pSound: [*c]ma_sound, panMode: ma_pan_mode) void;
pub extern fn ma_sound_get_pan_mode(pSound: [*c]const ma_sound) ma_pan_mode;
pub extern fn ma_sound_set_pitch(pSound: [*c]ma_sound, pitch: f32) void;
pub extern fn ma_sound_get_pitch(pSound: [*c]const ma_sound) f32;
pub extern fn ma_sound_set_spatialization_enabled(pSound: [*c]ma_sound, enabled: ma_bool32) void;
pub extern fn ma_sound_is_spatialization_enabled(pSound: [*c]const ma_sound) ma_bool32;
pub extern fn ma_sound_set_pinned_listener_index(pSound: [*c]ma_sound, listenerIndex: ma_uint32) void;
pub extern fn ma_sound_get_pinned_listener_index(pSound: [*c]const ma_sound) ma_uint32;
pub extern fn ma_sound_get_listener_index(pSound: [*c]const ma_sound) ma_uint32;
pub extern fn ma_sound_get_direction_to_listener(pSound: [*c]const ma_sound) ma_vec3f;
pub extern fn ma_sound_set_position(pSound: [*c]ma_sound, x: f32, y: f32, z: f32) void;
pub extern fn ma_sound_get_position(pSound: [*c]const ma_sound) ma_vec3f;
pub extern fn ma_sound_set_direction(pSound: [*c]ma_sound, x: f32, y: f32, z: f32) void;
pub extern fn ma_sound_get_direction(pSound: [*c]const ma_sound) ma_vec3f;
pub extern fn ma_sound_set_velocity(pSound: [*c]ma_sound, x: f32, y: f32, z: f32) void;
pub extern fn ma_sound_get_velocity(pSound: [*c]const ma_sound) ma_vec3f;
pub extern fn ma_sound_set_attenuation_model(pSound: [*c]ma_sound, attenuationModel: ma_attenuation_model) void;
pub extern fn ma_sound_get_attenuation_model(pSound: [*c]const ma_sound) ma_attenuation_model;
pub extern fn ma_sound_set_positioning(pSound: [*c]ma_sound, positioning: ma_positioning) void;
pub extern fn ma_sound_get_positioning(pSound: [*c]const ma_sound) ma_positioning;
pub extern fn ma_sound_set_rolloff(pSound: [*c]ma_sound, rolloff: f32) void;
pub extern fn ma_sound_get_rolloff(pSound: [*c]const ma_sound) f32;
pub extern fn ma_sound_set_min_gain(pSound: [*c]ma_sound, minGain: f32) void;
pub extern fn ma_sound_get_min_gain(pSound: [*c]const ma_sound) f32;
pub extern fn ma_sound_set_max_gain(pSound: [*c]ma_sound, maxGain: f32) void;
pub extern fn ma_sound_get_max_gain(pSound: [*c]const ma_sound) f32;
pub extern fn ma_sound_set_min_distance(pSound: [*c]ma_sound, minDistance: f32) void;
pub extern fn ma_sound_get_min_distance(pSound: [*c]const ma_sound) f32;
pub extern fn ma_sound_set_max_distance(pSound: [*c]ma_sound, maxDistance: f32) void;
pub extern fn ma_sound_get_max_distance(pSound: [*c]const ma_sound) f32;
pub extern fn ma_sound_set_cone(pSound: [*c]ma_sound, innerAngleInRadians: f32, outerAngleInRadians: f32, outerGain: f32) void;
pub extern fn ma_sound_get_cone(pSound: [*c]const ma_sound, pInnerAngleInRadians: [*c]f32, pOuterAngleInRadians: [*c]f32, pOuterGain: [*c]f32) void;
pub extern fn ma_sound_set_doppler_factor(pSound: [*c]ma_sound, dopplerFactor: f32) void;
pub extern fn ma_sound_get_doppler_factor(pSound: [*c]const ma_sound) f32;
pub extern fn ma_sound_set_directional_attenuation_factor(pSound: [*c]ma_sound, directionalAttenuationFactor: f32) void;
pub extern fn ma_sound_get_directional_attenuation_factor(pSound: [*c]const ma_sound) f32;
pub extern fn ma_sound_set_fade_in_pcm_frames(pSound: [*c]ma_sound, volumeBeg: f32, volumeEnd: f32, fadeLengthInFrames: ma_uint64) void;
pub extern fn ma_sound_set_fade_in_milliseconds(pSound: [*c]ma_sound, volumeBeg: f32, volumeEnd: f32, fadeLengthInMilliseconds: ma_uint64) void;
pub extern fn ma_sound_set_fade_start_in_pcm_frames(pSound: [*c]ma_sound, volumeBeg: f32, volumeEnd: f32, fadeLengthInFrames: ma_uint64, absoluteGlobalTimeInFrames: ma_uint64) void;
pub extern fn ma_sound_set_fade_start_in_milliseconds(pSound: [*c]ma_sound, volumeBeg: f32, volumeEnd: f32, fadeLengthInMilliseconds: ma_uint64, absoluteGlobalTimeInMilliseconds: ma_uint64) void;
pub extern fn ma_sound_get_current_fade_volume(pSound: [*c]const ma_sound) f32;
pub extern fn ma_sound_set_start_time_in_pcm_frames(pSound: [*c]ma_sound, absoluteGlobalTimeInFrames: ma_uint64) void;
pub extern fn ma_sound_set_start_time_in_milliseconds(pSound: [*c]ma_sound, absoluteGlobalTimeInMilliseconds: ma_uint64) void;
pub extern fn ma_sound_set_stop_time_in_pcm_frames(pSound: [*c]ma_sound, absoluteGlobalTimeInFrames: ma_uint64) void;
pub extern fn ma_sound_set_stop_time_in_milliseconds(pSound: [*c]ma_sound, absoluteGlobalTimeInMilliseconds: ma_uint64) void;
pub extern fn ma_sound_set_stop_time_with_fade_in_pcm_frames(pSound: [*c]ma_sound, stopAbsoluteGlobalTimeInFrames: ma_uint64, fadeLengthInFrames: ma_uint64) void;
pub extern fn ma_sound_set_stop_time_with_fade_in_milliseconds(pSound: [*c]ma_sound, stopAbsoluteGlobalTimeInMilliseconds: ma_uint64, fadeLengthInMilliseconds: ma_uint64) void;
pub extern fn ma_sound_is_playing(pSound: [*c]const ma_sound) ma_bool32;
pub extern fn ma_sound_get_time_in_pcm_frames(pSound: [*c]const ma_sound) ma_uint64;
pub extern fn ma_sound_get_time_in_milliseconds(pSound: [*c]const ma_sound) ma_uint64;
pub extern fn ma_sound_set_looping(pSound: [*c]ma_sound, isLooping: ma_bool32) void;
pub extern fn ma_sound_is_looping(pSound: [*c]const ma_sound) ma_bool32;
pub extern fn ma_sound_at_end(pSound: [*c]const ma_sound) ma_bool32;
pub extern fn ma_sound_seek_to_pcm_frame(pSound: [*c]ma_sound, frameIndex: ma_uint64) ma_result;
pub extern fn ma_sound_seek_to_second(pSound: [*c]ma_sound, seekPointInSeconds: f32) ma_result;
pub extern fn ma_sound_get_data_format(pSound: [*c]ma_sound, pFormat: [*c]ma_format, pChannels: [*c]ma_uint32, pSampleRate: [*c]ma_uint32, pChannelMap: [*c]ma_channel, channelMapCap: usize) ma_result;
pub extern fn ma_sound_get_cursor_in_pcm_frames(pSound: [*c]ma_sound, pCursor: [*c]ma_uint64) ma_result;
pub extern fn ma_sound_get_length_in_pcm_frames(pSound: [*c]ma_sound, pLength: [*c]ma_uint64) ma_result;
pub extern fn ma_sound_get_cursor_in_seconds(pSound: [*c]ma_sound, pCursor: [*c]f32) ma_result;
pub extern fn ma_sound_get_length_in_seconds(pSound: [*c]ma_sound, pLength: [*c]f32) ma_result;
pub extern fn ma_sound_set_end_callback(pSound: [*c]ma_sound, callback: ma_sound_end_proc, pUserData: ?*anyopaque) ma_result;
pub extern fn ma_sound_group_init(pEngine: [*c]ma_engine, flags: ma_uint32, pParentGroup: [*c]ma_sound_group, pGroup: [*c]ma_sound_group) ma_result;
pub extern fn ma_sound_group_init_ex(pEngine: [*c]ma_engine, pConfig: [*c]const ma_sound_group_config, pGroup: [*c]ma_sound_group) ma_result;
pub extern fn ma_sound_group_uninit(pGroup: [*c]ma_sound_group) void;
pub extern fn ma_sound_group_get_engine(pGroup: [*c]const ma_sound_group) [*c]ma_engine;
pub extern fn ma_sound_group_start(pGroup: [*c]ma_sound_group) ma_result;
pub extern fn ma_sound_group_stop(pGroup: [*c]ma_sound_group) ma_result;
pub extern fn ma_sound_group_set_volume(pGroup: [*c]ma_sound_group, volume: f32) void;
pub extern fn ma_sound_group_get_volume(pGroup: [*c]const ma_sound_group) f32;
pub extern fn ma_sound_group_set_pan(pGroup: [*c]ma_sound_group, pan: f32) void;
pub extern fn ma_sound_group_get_pan(pGroup: [*c]const ma_sound_group) f32;
pub extern fn ma_sound_group_set_pan_mode(pGroup: [*c]ma_sound_group, panMode: ma_pan_mode) void;
pub extern fn ma_sound_group_get_pan_mode(pGroup: [*c]const ma_sound_group) ma_pan_mode;
pub extern fn ma_sound_group_set_pitch(pGroup: [*c]ma_sound_group, pitch: f32) void;
pub extern fn ma_sound_group_get_pitch(pGroup: [*c]const ma_sound_group) f32;
pub extern fn ma_sound_group_set_spatialization_enabled(pGroup: [*c]ma_sound_group, enabled: ma_bool32) void;
pub extern fn ma_sound_group_is_spatialization_enabled(pGroup: [*c]const ma_sound_group) ma_bool32;
pub extern fn ma_sound_group_set_pinned_listener_index(pGroup: [*c]ma_sound_group, listenerIndex: ma_uint32) void;
pub extern fn ma_sound_group_get_pinned_listener_index(pGroup: [*c]const ma_sound_group) ma_uint32;
pub extern fn ma_sound_group_get_listener_index(pGroup: [*c]const ma_sound_group) ma_uint32;
pub extern fn ma_sound_group_get_direction_to_listener(pGroup: [*c]const ma_sound_group) ma_vec3f;
pub extern fn ma_sound_group_set_position(pGroup: [*c]ma_sound_group, x: f32, y: f32, z: f32) void;
pub extern fn ma_sound_group_get_position(pGroup: [*c]const ma_sound_group) ma_vec3f;
pub extern fn ma_sound_group_set_direction(pGroup: [*c]ma_sound_group, x: f32, y: f32, z: f32) void;
pub extern fn ma_sound_group_get_direction(pGroup: [*c]const ma_sound_group) ma_vec3f;
pub extern fn ma_sound_group_set_velocity(pGroup: [*c]ma_sound_group, x: f32, y: f32, z: f32) void;
pub extern fn ma_sound_group_get_velocity(pGroup: [*c]const ma_sound_group) ma_vec3f;
pub extern fn ma_sound_group_set_attenuation_model(pGroup: [*c]ma_sound_group, attenuationModel: ma_attenuation_model) void;
pub extern fn ma_sound_group_get_attenuation_model(pGroup: [*c]const ma_sound_group) ma_attenuation_model;
pub extern fn ma_sound_group_set_positioning(pGroup: [*c]ma_sound_group, positioning: ma_positioning) void;
pub extern fn ma_sound_group_get_positioning(pGroup: [*c]const ma_sound_group) ma_positioning;
pub extern fn ma_sound_group_set_rolloff(pGroup: [*c]ma_sound_group, rolloff: f32) void;
pub extern fn ma_sound_group_get_rolloff(pGroup: [*c]const ma_sound_group) f32;
pub extern fn ma_sound_group_set_min_gain(pGroup: [*c]ma_sound_group, minGain: f32) void;
pub extern fn ma_sound_group_get_min_gain(pGroup: [*c]const ma_sound_group) f32;
pub extern fn ma_sound_group_set_max_gain(pGroup: [*c]ma_sound_group, maxGain: f32) void;
pub extern fn ma_sound_group_get_max_gain(pGroup: [*c]const ma_sound_group) f32;
pub extern fn ma_sound_group_set_min_distance(pGroup: [*c]ma_sound_group, minDistance: f32) void;
pub extern fn ma_sound_group_get_min_distance(pGroup: [*c]const ma_sound_group) f32;
pub extern fn ma_sound_group_set_max_distance(pGroup: [*c]ma_sound_group, maxDistance: f32) void;
pub extern fn ma_sound_group_get_max_distance(pGroup: [*c]const ma_sound_group) f32;
pub extern fn ma_sound_group_set_cone(pGroup: [*c]ma_sound_group, innerAngleInRadians: f32, outerAngleInRadians: f32, outerGain: f32) void;
pub extern fn ma_sound_group_get_cone(pGroup: [*c]const ma_sound_group, pInnerAngleInRadians: [*c]f32, pOuterAngleInRadians: [*c]f32, pOuterGain: [*c]f32) void;
pub extern fn ma_sound_group_set_doppler_factor(pGroup: [*c]ma_sound_group, dopplerFactor: f32) void;
pub extern fn ma_sound_group_get_doppler_factor(pGroup: [*c]const ma_sound_group) f32;
pub extern fn ma_sound_group_set_directional_attenuation_factor(pGroup: [*c]ma_sound_group, directionalAttenuationFactor: f32) void;
pub extern fn ma_sound_group_get_directional_attenuation_factor(pGroup: [*c]const ma_sound_group) f32;
pub extern fn ma_sound_group_set_fade_in_pcm_frames(pGroup: [*c]ma_sound_group, volumeBeg: f32, volumeEnd: f32, fadeLengthInFrames: ma_uint64) void;
pub extern fn ma_sound_group_set_fade_in_milliseconds(pGroup: [*c]ma_sound_group, volumeBeg: f32, volumeEnd: f32, fadeLengthInMilliseconds: ma_uint64) void;
pub extern fn ma_sound_group_get_current_fade_volume(pGroup: [*c]ma_sound_group) f32;
pub extern fn ma_sound_group_set_start_time_in_pcm_frames(pGroup: [*c]ma_sound_group, absoluteGlobalTimeInFrames: ma_uint64) void;
pub extern fn ma_sound_group_set_start_time_in_milliseconds(pGroup: [*c]ma_sound_group, absoluteGlobalTimeInMilliseconds: ma_uint64) void;
pub extern fn ma_sound_group_set_stop_time_in_pcm_frames(pGroup: [*c]ma_sound_group, absoluteGlobalTimeInFrames: ma_uint64) void;
pub extern fn ma_sound_group_set_stop_time_in_milliseconds(pGroup: [*c]ma_sound_group, absoluteGlobalTimeInMilliseconds: ma_uint64) void;
pub extern fn ma_sound_group_is_playing(pGroup: [*c]const ma_sound_group) ma_bool32;
pub extern fn ma_sound_group_get_time_in_pcm_frames(pGroup: [*c]const ma_sound_group) ma_uint64;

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
pub const MA_NO_RUNTIME_LINKING = @as(c_int, 1);
pub const miniaudio_h = "";
pub const MA_STRINGIFY = @compileError("unable to translate C expr: unexpected token ''");
// opentui/packages/native/src/vendor/miniaudio/miniaudio.h:3748:9
pub inline fn MA_XSTRINGIFY(x: anytype) @TypeOf(MA_STRINGIFY(x)) {
    _ = &x;
    return MA_STRINGIFY(x);
}
pub const MA_VERSION_MAJOR = @as(c_int, 0);
pub const MA_VERSION_MINOR = @as(c_int, 11);
pub const MA_VERSION_REVISION = @as(c_int, 22);
pub const MA_VERSION_STRING = MA_XSTRINGIFY(MA_VERSION_MAJOR) ++ "." ++ MA_XSTRINGIFY(MA_VERSION_MINOR) ++ "." ++ MA_XSTRINGIFY(MA_VERSION_REVISION);
pub const MA_SIZEOF_PTR = @as(c_int, 8);
pub const _STDDEF_H_INCLUDED = "";
pub const _STDDEF_H_DECLARED = "";
pub const _YVALS = "";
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
pub const __INTPTR_T = _Intptrt;
pub const _LLONG_MAX = @as(c_longlong, 0x7fffffffffffffff);
pub const _ULLONG_MAX = @as(c_ulonglong, 0xffffffffffffffff);
pub const __PADDR_BITS__ = @as(c_int, 64);
pub const __TARGET_NTO_H_INCLUDED = "";
pub const _NULL = __helpers.cast(?*anyopaque, @as(c_int, 0));
pub const __PRIID = @compileError("unable to translate macro: undefined identifier `PRId32`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:45:9
pub const __PRICID = @compileError("unable to translate macro: undefined identifier `PRIu32`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:49:9
pub const __PRIPID = @compileError("unable to translate macro: undefined identifier `PRId32`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:53:9
pub const __PRIPID64 = @compileError("unable to translate macro: undefined identifier `PRId64`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:57:9
pub const __PRIUID = @compileError("unable to translate macro: undefined identifier `PRId32`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:61:9
pub const __PRIGID = @compileError("unable to translate macro: undefined identifier `PRId32`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:65:9
pub const __PRIOFF = @compileError("unable to translate macro: undefined identifier `PRId64`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:98:9
pub const __PRIINO = @compileError("unable to translate macro: undefined identifier `PRIu64`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:100:9
pub const __SOCKLEN_T = _Uint32t;
pub const __SA_FAMILY_T = _Uint8t;
pub const __PRIOFF64 = @compileError("unable to translate macro: undefined identifier `PRId64`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:124:9
pub const __PRIINO64 = @compileError("unable to translate macro: undefined identifier `PRIu64`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:128:9
pub const __BLKCNT64_T = _Uint64t;
pub const __FSBLKCNT64_T = _Uint64t;
pub const __FSFILCNT64_T = _Uint64t;
pub const __TIME32_MIN = @as(c_int, 0);
pub const __TIME32_MAX = __helpers.promoteIntLiteral(c_uint, 4294967295, .decimal);
pub const __TIME64_MIN = -@as(c_longlong, 9223372036854775807) - @as(c_int, 1);
pub const __TIME64_MAX = @as(c_longlong, 9223372036854775807);
pub const __PRITIME = @compileError("unable to translate macro: undefined identifier `PRId64`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:157:9
pub const __TIME_MIN = __TIME64_MIN;
pub const __TIME_MAX = __TIME64_MAX;
pub const __PRICLOCK = @compileError("unable to translate macro: undefined identifier `PRIu32`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:170:9
pub const __PRIMODE = @compileError("unable to translate macro: undefined identifier `PRIo32`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:174:9
pub const __PRIDEV = @compileError("unable to translate macro: undefined identifier `PRIu32`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:178:9
pub const __PRICLOCKID = "d";
pub const __PRIPTHREAD = @compileError("unable to translate macro: undefined identifier `PRId32`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:201:9
pub const __PRIPADDR = @compileError("unable to translate macro: undefined identifier `PRIx64`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:204:9
pub inline fn _FPOSOFF(fp: anytype) @TypeOf(fp._Off) {
    _ = &fp;
    return fp._Off;
}
pub const __TIMESPEC_DEF = @compileError("unable to translate macro: untranslatable usage of arg `__name`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:334:9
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
pub const __PTHREAD_ATTR_SIZED = @compileError("unable to translate macro: untranslatable usage of arg `__sname`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/target_nto.h:391:9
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
pub const __FPOS_T = _Fpost;
pub const __TIMER_INFO = @compileError("unable to translate macro: undefined identifier `itime`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/platform.h:497:9
pub const __PATH_MAX = @as(c_int, 1024);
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
pub const MA_TRUE = @as(c_int, 1);
pub const MA_FALSE = @as(c_int, 0);
pub const MA_SIZE_MAX = __helpers.promoteIntLiteral(c_int, 0xFFFFFFFF, .hex);
pub const MA_POSIX = "";
pub const _PTHREAD_H_INCLUDED = "";
pub const __CPUINLINE_H_INCLUDED = "";
pub const _AARCH64_CPUINLINE_INCLUDED = "";
pub const __cpu_membarrier = @compileError("unable to translate C expr: unexpected token '__extension__'");
// /Users/bitan/.qnx800/target/qnx/usr/include/aarch64/cpuinline.h:31:10
pub const __cpu_membarrier_wait = @compileError("unable to translate C expr: unexpected token '__extension__'");
// /Users/bitan/.qnx800/target/qnx/usr/include/aarch64/cpuinline.h:34:10
pub const __cpu_bus_backoff = @compileError("unable to translate C expr: unexpected token '__extension__'");
// /Users/bitan/.qnx800/target/qnx/usr/include/aarch64/cpuinline.h:37:10
pub const _TIME_H_INCLUDED = "";
pub const _TIME_H_DECLARED = "";
pub const __SYSCONF_DEFINED = "";
pub const CLOCKS_PER_SEC = __helpers.promoteIntLiteral(c_int, 1000000, .decimal);
pub const CLK_TCK = _sysconf(@as(c_int, 3));
pub const CLOCK_REALTIME = @as(c_int, 0);
pub const CLOCK_SOFTTIME = @as(c_int, 1);
pub const CLOCK_MONOTONIC = @as(c_int, 2);
pub const CLOCK_PROCESS_CPUTIME_ID = @as(c_int, 3);
pub const CLOCK_THREAD_CPUTIME_ID = @as(c_int, 4);
pub const TIMER_ABSTIME = __helpers.promoteIntLiteral(c_uint, 0x80000000, .hex);
pub const TIMER_TOLERANCE = __helpers.promoteIntLiteral(c_uint, 0x40000000, .hex);
pub const TIMER_PRECISE = __helpers.promoteIntLiteral(c_uint, 0x20000000, .hex);
pub const TIME_UTC = @as(c_int, 1);
pub inline fn TIMESPEC_VALID(__ts: anytype) @TypeOf((__ts.*.tv_nsec >= @as(c_int, 0)) and (__ts.*.tv_nsec < @as(c_long, 1000000000))) {
    _ = &__ts;
    return (__ts.*.tv_nsec >= @as(c_int, 0)) and (__ts.*.tv_nsec < @as(c_long, 1000000000));
}
pub inline fn __leap_year(__year: anytype) @TypeOf((__helpers.rem(__year, @as(c_int, 4)) == @as(c_int, 0)) and ((__helpers.rem(__year, @as(c_int, 100)) != @as(c_int, 0)) or (__helpers.rem(__year, @as(c_int, 400)) == @as(c_int, 100)))) {
    _ = &__year;
    return (__helpers.rem(__year, @as(c_int, 4)) == @as(c_int, 0)) and ((__helpers.rem(__year, @as(c_int, 100)) != @as(c_int, 0)) or (__helpers.rem(__year, @as(c_int, 400)) == @as(c_int, 100)));
}
pub const _SCHED_H_INCLUDED = "";
pub const __TYPES_H_INCLUDED = "";
pub const __TYPES_H_DECLARED = "";
pub inline fn SIZEOF32(x: anytype) _Uint32t {
    _ = &x;
    return __helpers.cast(_Uint32t, __helpers.sizeof(x));
}
pub inline fn minor(device: anytype) c_int {
    _ = &device;
    return __helpers.cast(c_int, device & @as(c_int, 0x3ff));
}
pub inline fn major(device: anytype) c_int {
    _ = &device;
    return __helpers.cast(c_int, (device >> @as(c_int, 10)) & @as(c_int, 0x3f));
}
pub inline fn makedev(node: anytype, major_1: anytype, minor_2: anytype) dev_t {
    _ = &node;
    _ = &major_1;
    _ = &minor_2;
    return __helpers.cast(dev_t, ((node << @as(c_int, 16)) | (major_1 << @as(c_int, 10))) | minor_2);
}
pub const _UCHAR_T_DEFINED = "";
pub const _USHORT_T_DEFINED = "";
pub const _UINT_T_DEFINED = "";
pub const _ULONG_T_DEFINED = "";
pub const _U_CHAR_DEFINED = "";
pub const _U_SHORT_DEFINED = "";
pub const _U_INT_DEFINED = "";
pub const _U_LONG_DEFINED = "";
pub const _FIXPT_T_DEFINED = "";
pub const _SEL_T_DEFINED = "";
pub const _USHORT_DEFINED = "";
pub const _UINT_DEFINED = "";
pub const _ULONG_DEFINED = "";
pub const SCHED_NOCHANGE = @as(c_int, 0);
pub const SCHED_FIFO = @as(c_int, 1);
pub const SCHED_RR = @as(c_int, 2);
pub const SCHED_OTHER = @as(c_int, 3);
pub const SCHED_SPORADIC = @as(c_int, 4);
pub const SCHED_ADJTOHEAD = @as(c_int, 5);
pub const SCHED_ADJTOTAIL = @as(c_int, 6);
pub const SCHED_SETPRIO = @as(c_int, 7);
pub const SCHED_HIGH_PRIORITY_IST = @as(c_int, 8);
pub const SCHED_OFFLINING = @as(c_int, 9);
pub const SCHED_MAXPOLICY = @as(c_int, 9);
pub const _PRIO_LIMIT_DEFAULT = @as(c_uint, 0x00000);
pub const _PRIO_LIMIT_SATURATE = __helpers.promoteIntLiteral(c_uint, 0x10000, .hex);
pub const _PRIO_LIMIT_ERROR = __helpers.promoteIntLiteral(c_uint, 0x20000, .hex);
pub const _PRIO_LIMIT_ILLEGAL = __helpers.promoteIntLiteral(c_uint, 0x30000, .hex);
pub const _PRIO_LIMIT_MASK = __helpers.promoteIntLiteral(c_uint, 0x30000, .hex);
pub inline fn SCHED_PRIO_LIMIT_SATURATE(p: anytype) c_int {
    _ = &p;
    return __helpers.cast(c_int, __helpers.cast(c_uint, p) | _PRIO_LIMIT_SATURATE);
}
pub inline fn SCHED_PRIO_LIMIT_ERROR(p: anytype) c_int {
    _ = &p;
    return __helpers.cast(c_int, __helpers.cast(c_uint, p) | _PRIO_LIMIT_ERROR);
}
pub inline fn SCHED_PRIO_EXTRACT(p: anytype) _Int16t {
    _ = &p;
    return __helpers.cast(_Int16t, p);
}
pub const SCHED_EXT_NONE = @as(c_int, 0);
pub const SCHED_EXT_APS = @as(c_int, 1);
pub const SCHED_EXT_CMD_BASE = @as(c_int, 0);
pub const SCHED_EXT_APS_CMD_BASE = @as(c_int, 200);
pub const sched_ss_low_priority = __sched_ss_low_priority;
pub const sched_ss_max_repl = __sched_ss_max_repl;
pub const sched_ss_repl_period = __sched_ss_repl_period;
pub const sched_ss_init_budget = __sched_ss_init_budget;
pub const __STORAGE_H_INCLUDED = "";
pub const __SIGINFO_H_INCLUDED = "";
pub const __SIGINFO_H_DECLARED = "";
pub const SIGEV_NONE = @as(c_int, 0);
pub const SIGEV_SIGNAL = @as(c_int, 1);
pub const SIGEV_SIGNAL_CODE = @as(c_int, 2);
pub const SIGEV_SIGNAL_THREAD = @as(c_int, 3);
pub const SIGEV_PULSE = @as(c_int, 4);
pub const SIGEV_UNBLOCK = @as(c_int, 5);
pub const SIGEV_INTR = @as(c_int, 6);
pub const SIGEV_THREAD = @as(c_int, 7);
pub const SIGEV_MEMORY = @as(c_int, 8);
pub const SIGEV_SEM = @as(c_int, 9);
pub const sigev_signo = @compileError("unable to translate macro: undefined identifier `__sigev_un1`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:105:10
pub const sigev_coid = @compileError("unable to translate macro: undefined identifier `__sigev_un1`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:106:10
pub const sigev_id = @compileError("unable to translate macro: undefined identifier `__sigev_un1`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:107:10
pub const sigev_notify_function = @compileError("unable to translate macro: undefined identifier `__sigev_un1`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:108:10
pub const sigev_addr = @compileError("unable to translate macro: undefined identifier `__sigev_un1`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:109:10
pub const sigev_handle = @compileError("unable to translate macro: undefined identifier `__sigev_un1`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:110:10
pub const sigev_notify_attributes = @compileError("unable to translate macro: undefined identifier `__sigev_un2`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:112:10
pub const sigev_code = @compileError("unable to translate macro: undefined identifier `__sigev_un2`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:113:10
pub const sigev_priority = @compileError("unable to translate macro: undefined identifier `__sigev_un2`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:114:10
pub const sigev_memop = @compileError("unable to translate macro: undefined identifier `__sigev_un2`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:115:10
pub const SIGEV_NONE_INIT = @compileError("unable to translate C expr: expected ')' instead got '='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:124:10
pub const SIGEV_SIGNAL_INIT = @compileError("unable to translate C expr: expected ')' instead got '='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:127:10
pub const SIGEV_SIGNAL_VALUE_INIT = @compileError("unable to translate C expr: expected ')' instead got '='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:131:10
pub const SIGEV_SIGNAL_VALUE_PTR_INIT = @compileError("unable to translate C expr: expected ')' instead got '='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:136:10
pub const SIGEV_SIGNAL_VALUE_INT_INIT = @compileError("unable to translate C expr: expected ')' instead got '='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:141:10
pub const SIGEV_SIGNAL_CODE_INIT = @compileError("unable to translate C expr: expected ')' instead got '='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:146:10
pub const SIGEV_SIGNAL_CODE_PTR_INIT = @compileError("unable to translate C expr: expected ')' instead got '='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:152:10
pub const SIGEV_SIGNAL_CODE_INT_INIT = @compileError("unable to translate C expr: expected ')' instead got '='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:158:10
pub const SIGEV_SIGNAL_THREAD_INIT = @compileError("unable to translate C expr: expected ')' instead got '='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:164:10
pub const SIGEV_PULSE_INIT = @compileError("unable to translate C expr: expected ')' instead got '='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:170:10
pub const SIGEV_PULSE_INT_INIT = @compileError("unable to translate C expr: expected ')' instead got '='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:177:10
pub const SIGEV_PULSE_PTR_INIT = @compileError("unable to translate C expr: expected ')' instead got '='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:184:10
pub const SIGEV_UNBLOCK_INIT = @compileError("unable to translate C expr: expected ')' instead got '='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:191:10
pub const SIGEV_INTR_INIT = @compileError("unable to translate C expr: expected ')' instead got '='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:194:10
pub const SIGEV_THREAD_INIT = @compileError("unable to translate C expr: expected ')' instead got '='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:197:10
pub const SIGEV_MEMORY_INIT = @compileError("unable to translate C expr: expected ')' instead got '='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:203:10
pub const SIGEV_SEM_INIT = @compileError("unable to translate C expr: expected ')' instead got '='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:209:10
pub const SIGEV_TYPE_MASK = @as(c_int, 0x000000ff);
pub const SIGEV_FLAG_OVERDRIVE = @as(c_int, 0x00000200);
pub const SIGEV_FLAG_UPDATEABLE = @as(c_int, 0x00000400);
pub const SIGEV_FLAG_SIVAL_INT = @as(c_int, 0x00000800);
pub const SIGEV_FLAG_NOQUEUE = @as(c_int, 0x00001000);
pub const SIGEV_FLAG_HANDLE = @as(c_int, 0x00002000);
pub const SIGEV_FLAG_CODE_UPDATEABLE = @as(c_int, 0x00004000);
pub const SIGEV_INVALID_HANDLE = __helpers.promoteIntLiteral(c_uint, 0xffffffff, .hex);
pub const SIGEV_SET_TYPE = @compileError("unable to translate C expr: expected ')' instead got '='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:227:10
pub inline fn SIGEV_GET_TYPE(__e: anytype) c_int {
    _ = &__e;
    return __helpers.cast(c_int, __helpers.cast(c_uint, __e.*.sigev_notify) & SIGEV_TYPE_MASK);
}
pub const SIGEV_MAKE_OVERDRIVE = @compileError("unable to translate C expr: expected ')' instead got '|='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:243:10
pub const SIGEV_CLEAR_OVERDRIVE = @compileError("unable to translate C expr: expected ')' instead got '&='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:245:10
pub const SIGEV_MAKE_UPDATEABLE = @compileError("unable to translate C expr: expected ')' instead got '|='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:252:10
pub const SIGEV_CLEAR_UPDATEABLE = @compileError("unable to translate C expr: expected ')' instead got '&='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:254:10
pub const SIGEV_MAKE_NOQUEUE = @compileError("unable to translate C expr: expected ')' instead got '|='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:260:10
pub const SIGEV_CLEAR_NOQUEUE = @compileError("unable to translate C expr: expected ')' instead got '&='");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:262:10
pub inline fn SIGEV_GET_SIZE(__e: anytype) @TypeOf(__helpers.sizeof(struct_sigevent)) {
    _ = &__e;
    return __helpers.sizeof(struct_sigevent);
}
pub const SIGEV_PULSE_PRIO_INHERIT = -@as(c_int, 1);
pub const SIGEV_MEM_ASSIGN = @as(c_int, 1);
pub const SIGEV_MEM_ADD = @as(c_int, 2);
pub const SIGEV_MEM_SUB = @as(c_int, 3);
pub const SIGEV_MEM_BITSET = @as(c_int, 4);
pub const SIGEV_MEM_BITCLR = @as(c_int, 5);
pub const SIGEV_MEM_BITTOGGLE = @as(c_int, 6);
pub inline fn SI_FROMUSER(__sip: anytype) @TypeOf(__sip.*.si_code <= @as(c_int, 0)) {
    _ = &__sip;
    return __sip.*.si_code <= @as(c_int, 0);
}
pub inline fn SI_FROMKERNEL(__sip: anytype) @TypeOf(__sip.*.si_code > @as(c_int, 0)) {
    _ = &__sip;
    return __sip.*.si_code > @as(c_int, 0);
}
pub const SI_USER = @as(c_int, 0);
pub const SI_RESERVED1 = -@as(c_int, 1);
pub const SI_QUEUE = -@as(c_int, 2);
pub const SI_TIMER = -@as(c_int, 3);
pub const SI_ASYNCIO = -@as(c_int, 4);
pub const SI_MESGQ = -@as(c_int, 5);
pub const SI_NOTIFY = -@as(c_int, 6);
pub const SI_IRQ = -@as(c_int, 7);
pub const SI_MINAVAIL = -@as(c_int, 128);
pub const SI_MAXAVAIL = -@as(c_int, 64);
pub const SI_NOINFO = @as(c_int, 127);
pub const SI_MAXSZ = @as(c_int, 126);
pub const ILL_ILLOPC = @as(c_int, 1);
pub const ILL_ILLOPN = @as(c_int, 2);
pub const ILL_ILLADR = @as(c_int, 3);
pub const ILL_ILLTRP = @as(c_int, 4);
pub const ILL_PRVOPC = @as(c_int, 5);
pub const ILL_PRVREG = @as(c_int, 6);
pub const ILL_COPROC = @as(c_int, 7);
pub const ILL_BADSTK = @as(c_int, 8);
pub const NSIGILL = @as(c_int, 8);
pub const SEGV_MAPERR = @as(c_int, 1);
pub const SEGV_ACCERR = @as(c_int, 2);
pub const SEGV_STKERR = @as(c_int, 3);
pub const SEGV_GPERR = @as(c_int, 4);
pub const SEGV_IRQERR = @as(c_int, 5);
pub const NSIGSEGV = @as(c_int, 5);
pub const BUS_ADRALN = @as(c_int, 1);
pub const BUS_ADRERR = @as(c_int, 2);
pub const BUS_OBJERR = @as(c_int, 3);
pub const BUS_BADPAGE = @as(c_int, 4);
pub const BUS_ENDOBJ = @as(c_int, 5);
pub const BUS_EOTHER = @as(c_int, 6);
pub const BUS_ENOENT = @as(c_int, 7);
pub const BUS_EAGAIN = @as(c_int, 8);
pub const BUS_ENOMEM = @as(c_int, 9);
pub const BUS_EFAULT = @as(c_int, 10);
pub const BUS_EINVAL = @as(c_int, 11);
pub const BUS_EACCES = @as(c_int, 12);
pub const BUS_EBADF = @as(c_int, 13);
pub const BUS_SRVERR = @as(c_int, 50);
pub const NSIGBUS = @as(c_int, 3);
pub const CLD_EXITED = @as(c_int, 1);
pub const CLD_KILLED = @as(c_int, 2);
pub const CLD_DUMPED = @as(c_int, 3);
pub const CLD_TRAPPED = @as(c_int, 4);
pub const CLD_STOPPED = @as(c_int, 5);
pub const CLD_CONTINUED = @as(c_int, 6);
pub const NSIGCLD = @as(c_int, 6);
pub const TRAP_BRKPT = @as(c_int, 1);
pub const TRAP_TRACE = @as(c_int, 2);
pub const TRAP_KDBRK = @as(c_int, 3);
pub const TRAP_CRASH = @as(c_int, 4);
pub const NSIGTRAP = @as(c_int, 4);
pub const FPE_INTDIV = @as(c_int, 1);
pub const FPE_INTOVF = @as(c_int, 2);
pub const FPE_FLTDIV = @as(c_int, 3);
pub const FPE_FLTOVF = @as(c_int, 4);
pub const FPE_FLTUND = @as(c_int, 5);
pub const FPE_FLTRES = @as(c_int, 6);
pub const FPE_FLTINV = @as(c_int, 7);
pub const FPE_FLTSUB = @as(c_int, 8);
pub const FPE_NOFPU = @as(c_int, 9);
pub const FPE_NOMEM = @as(c_int, 10);
pub const NSIGFPE = @as(c_int, 10);
pub const si_pid = @compileError("unable to translate macro: undefined identifier `__data`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:438:9
pub const si_value = @compileError("unable to translate macro: undefined identifier `__data`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:439:9
pub const si_uid = @compileError("unable to translate macro: undefined identifier `__data`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:440:9
pub const si_status = @compileError("unable to translate macro: undefined identifier `__data`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:441:9
pub const si_utime = @compileError("unable to translate macro: undefined identifier `__data`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:442:9
pub const si_stime = @compileError("unable to translate macro: undefined identifier `__data`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:443:9
pub const si_fltno = @compileError("unable to translate macro: undefined identifier `__data`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:444:9
pub const si_trapno = si_fltno;
pub const si_addr = @compileError("unable to translate macro: undefined identifier `__data`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:446:9
pub const si_fltip = @compileError("unable to translate macro: undefined identifier `__data`");
// /Users/bitan/.qnx800/target/qnx/usr/include/sys/siginfo.h:447:9
pub const PTHREAD_DETACHSTATE_MASK = @as(c_int, 0x01);
pub const PTHREAD_CREATE_JOINABLE = @as(c_int, 0x00);
pub const PTHREAD_CREATE_DETACHED = @as(c_int, 0x01);
pub const PTHREAD_INHERITSCHED_MASK = @as(c_int, 0x02);
pub const PTHREAD_INHERIT_SCHED = @as(c_int, 0x00);
pub const PTHREAD_EXPLICIT_SCHED = @as(c_int, 0x02);
pub const PTHREAD_CONTENTIONSCOPE_MASK = @as(c_int, 0x04);
pub const PTHREAD_SCOPE_SYSTEM = @as(c_int, 0x00);
pub const PTHREAD_SCOPE_PROCESS = @as(c_int, 0x04);
pub const PTHREAD_MULTISIG_MASK = @as(c_int, 0x08);
pub const PTHREAD_MULTISIG_ALLOW = @as(c_int, 0x00);
pub const PTHREAD_MULTISIG_DISALLOW = @as(c_int, 0x08);
pub const PTHREAD_CSTATE_MASK = @as(c_int, 0x10);
pub const PTHREAD_CANCEL_ENABLE = @as(c_int, 0x00);
pub const PTHREAD_CANCEL_DISABLE = @as(c_int, 0x10);
pub const PTHREAD_CTYPE_MASK = @as(c_int, 0x20);
pub const PTHREAD_CANCEL_DEFERRED = @as(c_int, 0x00);
pub const PTHREAD_CANCEL_ASYNCHRONOUS = @as(c_int, 0x20);
pub const PTHREAD_CANCEL_PENDING = @as(c_int, 0x40);
pub const PTHREAD_NOTLAZYSTACK_MASK = @as(c_int, 0x80);
pub const PTHREAD_STACK_LAZY = @as(c_int, 0x00);
pub const PTHREAD_STACK_NOTLAZY = @as(c_int, 0x80);
pub const PTHREAD_CREATE_SUSPENDED_MASK = @as(c_int, 0x200);
pub const PTHREAD_CREATE_NOT_SUSPENDED = @as(c_int, 0x00);
pub const PTHREAD_CREATE_SUSPENDED = @as(c_int, 0x200);
pub const PTHREAD_POOL_RECEIVE_BLOCK = @as(c_int, 0x400);
pub const PTHREAD_STACK_FREE = @as(c_int, 0x800);
pub const PTHREAD_CANCELED = __helpers.cast(?*anyopaque, -@as(c_int, 1));
pub const PTHREAD_DEFAULT_STACKSIZE = __helpers.promoteIntLiteral(c_uint, 0x40000, .hex);
pub const PTHREAD_PRIO_INHERIT = @as(c_int, 0);
pub const PTHREAD_PRIO_NONE = @as(c_int, 1);
pub const PTHREAD_PRIO_PROTECT = @as(c_int, 2);
pub const PTHREAD_PARENT_PRIORITY = -@as(c_int, 1);
pub const PTHREAD_PARENT_CURPRIORITY = -@as(c_int, 2);
pub const pthread_cleanup_push = @compileError("unable to translate C expr: unexpected token '{'");
// /Users/bitan/.qnx800/target/qnx/usr/include/pthread.h:273:9
pub const pthread_cleanup_pop = @compileError("unable to translate C expr: unexpected token '='");
// /Users/bitan/.qnx800/target/qnx/usr/include/pthread.h:281:9
pub const PTHREAD_MUTEX_INITIALIZER = @compileError("unable to translate C expr: unexpected token '{'");
// /Users/bitan/.qnx800/target/qnx/usr/include/pthread.h:293:9
pub const PTHREAD_MUTEX_DEFAULT = @as(c_int, 0);
pub const PTHREAD_MUTEX_ERRORCHECK = @as(c_int, 1);
pub const PTHREAD_MUTEX_RECURSIVE = @as(c_int, 2);
pub const PTHREAD_MUTEX_NORMAL = @as(c_int, 3);
pub const PTHREAD_RMUTEX_INITIALIZER = @compileError("unable to translate C expr: unexpected token '{'");
// /Users/bitan/.qnx800/target/qnx/usr/include/pthread.h:303:9
pub const PTHREAD_MUTEX_WAKEUP_INITIALIZER = @compileError("unable to translate C expr: unexpected token '{'");
// /Users/bitan/.qnx800/target/qnx/usr/include/pthread.h:305:9
pub const PTHREAD_RMUTEX_WAKEUP_INITIALIZER = @compileError("unable to translate C expr: unexpected token '{'");
// /Users/bitan/.qnx800/target/qnx/usr/include/pthread.h:308:9
pub const PTHREAD_COND_INITIALIZER = @compileError("unable to translate C expr: unexpected token '{'");
// /Users/bitan/.qnx800/target/qnx/usr/include/pthread.h:312:9
pub const PTHREAD_PROCESSSHARED_MASK = @as(c_int, 0x01);
pub const PTHREAD_PROCESS_PRIVATE = @as(c_int, 0x00);
pub const PTHREAD_PROCESS_SHARED = @as(c_int, 0x01);
pub const PTHREAD_RECURSIVE_MASK = @as(c_int, 0x02);
pub const PTHREAD_RECURSIVE_DISABLE = @as(c_int, 0x00);
pub const PTHREAD_RECURSIVE_ENABLE = @as(c_int, 0x02);
pub const PTHREAD_ERRORCHECK_MASK = @as(c_int, 0x04);
pub const PTHREAD_ERRORCHECK_ENABLE = @as(c_int, 0x00);
pub const PTHREAD_ERRORCHECK_DISABLE = @as(c_int, 0x04);
pub const PTHREAD_WAKEUP_MASK = @as(c_int, 0x08);
pub const PTHREAD_WAKEUP_DISABLE = @as(c_int, 0x00);
pub const PTHREAD_WAKEUP_ENABLE = @as(c_int, 0x08);
pub const PTHREAD_ROBUST_MASK = @as(c_int, 0x10);
pub const PTHREAD_MUTEX_STALLED = @as(c_int, 0x00);
pub const PTHREAD_MUTEX_ROBUST = @as(c_int, 0x10);
pub const _NTO_ATTR_FLAGS = __helpers.promoteIntLiteral(c_int, 0x0000ffff, .hex);
pub const _NTO_ATTR_MASK = __helpers.promoteIntLiteral(c_int, 0x000f0000, .hex);
pub const _NTO_ATTR_UNKNOWN = @as(c_int, 0x00000000);
pub const _NTO_ATTR_MUTEX = __helpers.promoteIntLiteral(c_int, 0x00010000, .hex);
pub const _NTO_ATTR_COND = __helpers.promoteIntLiteral(c_int, 0x00020000, .hex);
pub const _NTO_ATTR_RWLOCK = __helpers.promoteIntLiteral(c_int, 0x00030000, .hex);
pub const _NTO_ATTR_BARRIER = __helpers.promoteIntLiteral(c_int, 0x00040000, .hex);
pub const PTHREAD_MUTEX_TYPE = __helpers.promoteIntLiteral(c_int, 0x40000000, .hex);
pub const _NTO_ATTR_EXTRA_FLAG = __helpers.promoteIntLiteral(c_int, 0x80000000, .hex);
pub const PTHREAD_ONCE_INIT = @compileError("unable to translate C expr: unexpected token '{'");
// /Users/bitan/.qnx800/target/qnx/usr/include/pthread.h:422:9
pub const PTHREAD_BARRIER_SERIAL_THREAD = __helpers.cast(c_int, -@as(c_int, 1));
pub const PTHREAD_ABORTED = __helpers.cast(?*anyopaque, -@as(c_int, 2));
pub const PTHREAD_BARRIER_INITIALIZER = @compileError("unable to translate C expr: unexpected token '{'");
// /Users/bitan/.qnx800/target/qnx/usr/include/pthread.h:519:9
pub const PTHREAD_RWLOCK_INITIALIZER = @compileError("unable to translate C expr: unexpected token '{'");
// /Users/bitan/.qnx800/target/qnx/usr/include/pthread.h:523:9
pub const _INLINE_MUTEX_H_INCLUDED = "";
pub const _ERRNO_H_INCLUDED = "";
pub const _ERRNO_H_DECLARED = "";
pub const EOK = @as(c_int, 0);
pub const EPERM = @as(c_int, 1);
pub const ENOENT = @as(c_int, 2);
pub const ESRCH = @as(c_int, 3);
pub const EINTR = @as(c_int, 4);
pub const EIO = @as(c_int, 5);
pub const ENXIO = @as(c_int, 6);
pub const E2BIG = @as(c_int, 7);
pub const ENOEXEC = @as(c_int, 8);
pub const EBADF = @as(c_int, 9);
pub const ECHILD = @as(c_int, 10);
pub const EAGAIN = @as(c_int, 11);
pub const ENOMEM = @as(c_int, 12);
pub const EACCES = @as(c_int, 13);
pub const EFAULT = @as(c_int, 14);
pub const ENOTBLK = @as(c_int, 15);
pub const EBUSY = @as(c_int, 16);
pub const EEXIST = @as(c_int, 17);
pub const EXDEV = @as(c_int, 18);
pub const ENODEV = @as(c_int, 19);
pub const ENOTDIR = @as(c_int, 20);
pub const EISDIR = @as(c_int, 21);
pub const EINVAL = @as(c_int, 22);
pub const ENFILE = @as(c_int, 23);
pub const EMFILE = @as(c_int, 24);
pub const ENOTTY = @as(c_int, 25);
pub const ETXTBSY = @as(c_int, 26);
pub const EFBIG = @as(c_int, 27);
pub const ENOSPC = @as(c_int, 28);
pub const ESPIPE = @as(c_int, 29);
pub const EROFS = @as(c_int, 30);
pub const EMLINK = @as(c_int, 31);
pub const EPIPE = @as(c_int, 32);
pub const EDOM = @as(c_int, 33);
pub const ERANGE = @as(c_int, 34);
pub const ENOMSG = @as(c_int, 35);
pub const EIDRM = @as(c_int, 36);
pub const ECHRNG = @as(c_int, 37);
pub const EL2NSYNC = @as(c_int, 38);
pub const EL3HLT = @as(c_int, 39);
pub const EL3RST = @as(c_int, 40);
pub const ELNRNG = @as(c_int, 41);
pub const EUNATCH = @as(c_int, 42);
pub const ENOCSI = @as(c_int, 43);
pub const EL2HLT = @as(c_int, 44);
pub const EDEADLK = @as(c_int, 45);
pub const ENOLCK = @as(c_int, 46);
pub const ECANCELED = @as(c_int, 47);
pub const ENOTSUP = @as(c_int, 48);
pub const EDQUOT = @as(c_int, 49);
pub const EBADE = @as(c_int, 50);
pub const EBADR = @as(c_int, 51);
pub const EXFULL = @as(c_int, 52);
pub const ENOANO = @as(c_int, 53);
pub const EBADRQC = @as(c_int, 54);
pub const EBADSLT = @as(c_int, 55);
pub const EDEADLOCK = @as(c_int, 56);
pub const EBFONT = @as(c_int, 57);
pub const EOWNERDEAD = @as(c_int, 58);
pub const ENOSTR = @as(c_int, 60);
pub const ENODATA = @as(c_int, 61);
pub const ETIME = @as(c_int, 62);
pub const ENOSR = @as(c_int, 63);
pub const ENONET = @as(c_int, 64);
pub const ENOPKG = @as(c_int, 65);
pub const EREMOTE = @as(c_int, 66);
pub const ENOLINK = @as(c_int, 67);
pub const EADV = @as(c_int, 68);
pub const ESRMNT = @as(c_int, 69);
pub const ECOMM = @as(c_int, 70);
pub const EPROTO = @as(c_int, 71);
pub const EMULTIHOP = @as(c_int, 74);
pub const EBADMSG = @as(c_int, 77);
pub const ENAMETOOLONG = @as(c_int, 78);
pub const EOVERFLOW = @as(c_int, 79);
pub const ENOTUNIQ = @as(c_int, 80);
pub const EBADFD = @as(c_int, 81);
pub const EREMCHG = @as(c_int, 82);
pub const ELIBACC = @as(c_int, 83);
pub const ELIBBAD = @as(c_int, 84);
pub const ELIBSCN = @as(c_int, 85);
pub const ELIBMAX = @as(c_int, 86);
pub const ELIBEXEC = @as(c_int, 87);
pub const EILSEQ = @as(c_int, 88);
pub const ENOSYS = @as(c_int, 89);
pub const ELOOP = @as(c_int, 90);
pub const ERESTART = @as(c_int, 91);
pub const ESTRPIPE = @as(c_int, 92);
pub const ENOTEMPTY = @as(c_int, 93);
pub const EUSERS = @as(c_int, 94);
pub const ENOTRECOVERABLE = @as(c_int, 95);
pub const EOPNOTSUPP = @as(c_int, 103);
pub const EFPOS = @as(c_int, 110);
pub const ESTALE = @as(c_int, 122);
pub const EWOULDBLOCK = EAGAIN;
pub const EINPROGRESS = @as(c_int, 236);
pub const EALREADY = @as(c_int, 237);
pub const ENOTSOCK = @as(c_int, 238);
pub const EDESTADDRREQ = @as(c_int, 239);
pub const EMSGSIZE = @as(c_int, 240);
pub const EPROTOTYPE = @as(c_int, 241);
pub const ENOPROTOOPT = @as(c_int, 242);
pub const EPROTONOSUPPORT = @as(c_int, 243);
pub const ESOCKTNOSUPPORT = @as(c_int, 244);
pub const EPFNOSUPPORT = @as(c_int, 246);
pub const EAFNOSUPPORT = @as(c_int, 247);
pub const EADDRINUSE = @as(c_int, 248);
pub const EADDRNOTAVAIL = @as(c_int, 249);
pub const ENETDOWN = @as(c_int, 250);
pub const ENETUNREACH = @as(c_int, 251);
pub const ENETRESET = @as(c_int, 252);
pub const ECONNABORTED = @as(c_int, 253);
pub const ECONNRESET = @as(c_int, 254);
pub const ENOBUFS = @as(c_int, 255);
pub const EISCONN = @as(c_int, 256);
pub const ENOTCONN = @as(c_int, 257);
pub const ESHUTDOWN = @as(c_int, 258);
pub const ETOOMANYREFS = @as(c_int, 259);
pub const ETIMEDOUT = @as(c_int, 260);
pub const ECONNREFUSED = @as(c_int, 261);
pub const EHOSTDOWN = @as(c_int, 264);
pub const EHOSTUNREACH = @as(c_int, 265);
pub const EBADRPC = @as(c_int, 272);
pub const ERPCMISMATCH = @as(c_int, 273);
pub const EPROGUNAVAIL = @as(c_int, 274);
pub const EPROGMISMATCH = @as(c_int, 275);
pub const EPROCUNAVAIL = @as(c_int, 276);
pub const ENOREMOTE = @as(c_int, 300);
pub const ENONDP = @as(c_int, 301);
pub const EBADFSYS = @as(c_int, 302);
pub const EMORE = @as(c_int, 309);
pub const ECTRLTERM = @as(c_int, 310);
pub const ENOLIC = @as(c_int, 311);
pub const ESRVRFAULT = @as(c_int, 312);
pub const EENDIAN = @as(c_int, 313);
pub const ESECTYPEINVAL = @as(c_int, 314);
pub const EBADRUNMASK = @as(c_int, 315);
pub const ECTX = @as(c_int, 316);
pub const ENOERROR = -@as(c_int, 1);
pub const EKCALLRESTART = -@as(c_int, 2);
pub const __SMPXCHG_H_INCLUDED = "";
pub inline fn __mutex_smp_cmpxchg(_d: anytype, _c: anytype, _s: anytype) @TypeOf(_smp_cmpxchg(_d, _c, _s)) {
    _ = &_d;
    _ = &_c;
    _ = &_s;
    return _smp_cmpxchg(_d, _c, _s);
}
pub inline fn __mutex_smp_xchg(_d: anytype, _n: anytype) @TypeOf(_smp_xchg(_d, _n)) {
    _ = &_d;
    _ = &_n;
    return _smp_xchg(_d, _n);
}
pub const MA_UNIX = "";
pub const MA_FALLTHROUGH = @compileError("unable to translate macro: undefined identifier `fallthrough`");
// opentui/packages/native/src/vendor/miniaudio/miniaudio.h:3930:17
pub const MA_GNUC_INLINE_HINT = @compileError("unable to translate C expr: unexpected token 'inline'");
// opentui/packages/native/src/vendor/miniaudio/miniaudio.h:3962:17
pub const MA_INLINE = @compileError("unable to translate macro: undefined identifier `always_inline`");
// opentui/packages/native/src/vendor/miniaudio/miniaudio.h:3966:17
pub const MA_NO_INLINE = @compileError("unable to translate macro: undefined identifier `noinline`");
// opentui/packages/native/src/vendor/miniaudio/miniaudio.h:3967:17
pub const MA_API = @compileError("unable to translate C expr: unexpected token 'extern'");
// opentui/packages/native/src/vendor/miniaudio/miniaudio.h:4007:17
pub const MA_PRIVATE = @compileError("unable to translate C expr: unexpected token 'static'");
// opentui/packages/native/src/vendor/miniaudio/miniaudio.h:4015:17
pub const MA_SIMD_ALIGNMENT = @as(c_int, 32);
pub const alignas = @compileError("unable to translate C expr: unexpected token '_Alignas'");
// zig-lib/compiler/aro/include/stdalign.h:6:9
pub const alignof = @compileError("unable to translate C expr: expected '(' instead got ''");
// zig-lib/compiler/aro/include/stdalign.h:7:9
pub const __alignas_is_defined = @as(c_int, 1);
pub const __alignof_is_defined = @as(c_int, 1);
pub const MA_ATOMIC = @compileError("unable to translate C expr: unexpected token '_Alignas'");
// opentui/packages/native/src/vendor/miniaudio/miniaudio.h:4084:13
pub const MA_MIN_CHANNELS = @as(c_int, 1);
pub const MA_MAX_CHANNELS = @as(c_int, 254);
pub const MA_MAX_FILTER_ORDER = @as(c_int, 8);
pub const MA_ATOMIC_SAFE_TYPE_DECL = @compileError("unable to translate macro: undefined identifier `ma_`");
// opentui/packages/native/src/vendor/miniaudio/miniaudio.h:4395:9
pub const MA_ATOMIC_SAFE_TYPE_DECL_PTR = @compileError("unable to translate macro: undefined identifier `ma_`");
// opentui/packages/native/src/vendor/miniaudio/miniaudio.h:4401:9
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
pub const MA_ATTRIBUTE_FORMAT = @compileError("unable to translate macro: undefined identifier `format`");
// opentui/packages/native/src/vendor/miniaudio/miniaudio.h:4492:17
pub const MA_MAX_LOG_CALLBACKS = @as(c_int, 4);
pub const MA_CHANNEL_INDEX_NULL = @as(c_int, 255);
pub const MA_DATA_SOURCE_SELF_MANAGED_RANGE_AND_LOOP_POINT = @as(c_int, 0x00000001);
pub const MA_SUPPORT_PULSEAUDIO = "";
pub const MA_SUPPORT_JACK = "";
pub const MA_SUPPORT_CUSTOM = "";
pub const MA_SUPPORT_NULL = "";
pub const MA_HAS_PULSEAUDIO = "";
pub const MA_HAS_JACK = "";
pub const MA_HAS_CUSTOM = "";
pub const MA_HAS_NULL = "";
pub const MA_BACKEND_COUNT = ma_backend_null + @as(c_int, 1);
pub const MA_DATA_FORMAT_FLAG_EXCLUSIVE_MODE = @as(c_uint, 1) << @as(c_int, 1);
pub const MA_MAX_DEVICE_NAME_LENGTH = @as(c_int, 255);
pub const ma_resource_manager_job = ma_job;
pub const ma_resource_manager_job_init = ma_job_init;
pub const MA_JOB_TYPE_RESOURCE_MANAGER_QUEUE_FLAG_NON_BLOCKING = MA_JOB_QUEUE_FLAG_NON_BLOCKING;
pub const ma_resource_manager_job_queue_config = ma_job_queue_config;
pub const ma_resource_manager_job_queue_config_init = ma_job_queue_config_init;
pub const ma_resource_manager_job_queue = ma_job_queue;
pub const ma_resource_manager_job_queue_get_heap_size = ma_job_queue_get_heap_size;
pub const ma_resource_manager_job_queue_init_preallocated = ma_job_queue_init_preallocated;
pub const ma_resource_manager_job_queue_init = ma_job_queue_init;
pub const ma_resource_manager_job_queue_uninit = ma_job_queue_uninit;
pub const ma_resource_manager_job_queue_post = ma_job_queue_post;
pub const ma_resource_manager_job_queue_next = ma_job_queue_next;
pub const MA_RESOURCE_MANAGER_MAX_JOB_THREAD_COUNT = @as(c_int, 64);
pub const MA_MAX_NODE_BUS_COUNT = @as(c_int, 254);
pub const MA_MAX_NODE_LOCAL_BUS_COUNT = @as(c_int, 2);
pub const MA_NODE_BUS_COUNT_UNKNOWN = @as(c_int, 255);
pub const MA_ENGINE_MAX_LISTENERS = @as(c_int, 4);
pub const MA_LISTENER_INDEX_CLOSEST = __helpers.cast(ma_uint8, -@as(c_int, 1));
pub const MA_SOUND_SOURCE_CHANNEL_COUNT = __helpers.promoteIntLiteral(c_int, 0xFFFFFFFF, .hex);
pub const __iovec32 = struct___iovec32;
pub const __iovec64 = struct___iovec64;
pub const _sync_mutex = struct__sync_mutex;
pub const _sync_cond = struct__sync_cond;
pub const _sync_sem = struct__sync_sem;
pub const _sync_rwlock = struct__sync_rwlock;
pub const timespec = struct_timespec;
pub const itimerspec = struct_itimerspec;
pub const sigval = union_sigval;
pub const __timespec = struct___timespec;
pub const __sched_param = struct___sched_param;
pub const _thread_attr = struct__thread_attr;
pub const sigevent = struct_sigevent;
pub const tm = struct_tm;
pub const _sync = struct__sync;
pub const _sync_attr = struct__sync_attr;
pub const __timespec32 = struct___timespec32;
pub const __timespec64 = struct___timespec64;
pub const __sched_param32 = struct___sched_param32;
pub const __sched_param64 = struct___sched_param64;
pub const _pthread_once = struct__pthread_once;
pub const iovec = struct_iovec;
pub const _clockadjust = struct__clockadjust;
pub const _itimer = struct__itimer;
pub const _sched_processors_status = struct__sched_processors_status;
pub const sched_query = struct_sched_query;
pub const sched_config = struct_sched_config;
pub const sched_param = struct_sched_param;
pub const _siginfo = struct__siginfo;
pub const _thread_local_storage = struct__thread_local_storage;
pub const _process_local_storage = struct__process_local_storage;
pub const __cleanup_handler = struct___cleanup_handler;
pub const _sleepon_handle = struct__sleepon_handle;
