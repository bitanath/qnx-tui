# st version
VERSION = 0.9.3

# check the host platform and build environment
ifneq ("$(findstring linux,$(MAKE_HOST))", "")
BUILD_LINUX := true
$(info Detected Linux host. Build for Linux by default.)
endif
ifneq ("$(findstring bsd,$(MAKE_HOST))", "")
BUILD_BSD := true
$(info Detected BSD host. Build for BSD by default.)
endif
ifneq ("$(findstring windows,$(MAKE_HOST))", "")
$(info Detected Windows host. Build QNX-cross-compile by default.)
BUILD_QNX := true
BUILD_QNX_SELF_HOSTED :=
endif
ifneq ("$(findstring qnx,$(MAKE_HOST))", "")
$(info Detected QNX host. Build for QNX self-hosted by default.)
BUILD_QNX := true
BUILD_QNX_SELF_HOSTED := true
endif

# abort build for unsupported build environment
ifndef BUILD_LINUX
ifndef BSD
ifndef BUILD_QNX
  $(error Unknown build environment)
endif
endif
endif

ifeq ($(origin QNX_HOST), environment)
$(info Detected QNX SDP environment.  Build QNX cross-compile.)
BUILD_LINUX :=
BUILD_QNX := true
BUILD_QNX_SELF_HOSTED :=
endif

# Customize below to fit your system

# paths
PREFIX ?= /usr/local
ifdef BUILD_QNX
ifdef BUILD_QNX_SELF_HOSTED
  PREFIX = /usr
else
ifdef MY_STAGE
  PREFIX = $(MY_STAGE)/$(PLATFORM)/usr
else
  PREFIX = $(QNX_TARGET)/$(PLATFORM)/usr
endif
endif
endif


MANPREFIX = $(PREFIX)/share/man

# X11 support is not available on QNX
ifdef BUILD_QNX
else
X11INC = /usr/X11R6/include
X11LIB = /usr/X11R6/lib
endif

PKG_CONFIG = pkg-config

# includes and libs
INCS = -I$(X11INC) \
       `$(PKG_CONFIG) --cflags fontconfig` \
       `$(PKG_CONFIG) --cflags freetype2`
LIBS = -L$(X11LIB) -lm -lX11 -lutil -lXft \
       `$(PKG_CONFIG) --libs fontconfig` \
       `$(PKG_CONFIG) --libs freetype2`

ifdef BUILD_LINUX
LIBS += -lrt
endif

ifdef BUILD_QNX
LIBS = -lm -rdynamic -lscreen -lcairo
ifdef BUILD_QNX_SELF_HOSTED
INCS =  \
       `$(PKG_CONFIG) --cflags fontconfig` \
       `$(PKG_CONFIG) --cflags freetype2`
LIBS += -lncurses -lz `$(PKG_CONFIG) --libs fontconfig`
else
INCS = -I$(QNX_TARGET)/usr/include
ifdef MY_STAGE
INCS += -I$(MY_STAGE)/usr/include
endif
LIBS += -L$(QNX_TARGET)/$(PLATFORM)/usr/lib
ifdef MY_STAGE
LIBS += -L$(MY_STAGE)/$(PLATFORM)/usr/lib
endif
LIBS += -lpixman-1 -lfontconfig -lfreetype -ltermcap -lz
endif
endif

# flags
STCPPFLAGS = -DVERSION=\"$(VERSION)\" -D_XOPEN_SOURCE=600
ifdef BUILD_QNX
STCPPFLAGS += -D_POSIX_C_SOURCE=200112L -D_QNX_SOURCE
endif
STCFLAGS = $(INCS) $(STCPPFLAGS) $(CPPFLAGS) $(CFLAGS)
STLDFLAGS = $(LDFLAGS) $(LIBS)

# OpenBSD:
ifdef BUILD_BSD
CPPFLAGS = -DVERSION=\"$(VERSION)\" -D_BSD_SOURCE
MANPREFIX = ${PREFIX}/man
endif

# compiler and linker
ifdef BUILD_QNX
ifdef BUILD_QNX_SELF_HOSTED
CC = gcc
else
CC = qcc -Vgcc_nto$(PLATFORM)
endif
else
ifdef BUILD_BSD
CC = c99
else
CC = gcc
endif
endif

# pinfo information
ifdef BUILD_QNX
ifndef BUILD_QNX_SELF_HOSTED
define ADD_PINFO
	@$(subst PINFO, @echo >>$(patsubst %$(IMAGE_SUFF_EX),%,$(@F)), $(PINFO))
endef
define ATTACH_USE
  @$(QNX_HOST)/usr/bin/usemsg \
    -s __USAGENTO \
    -s __USAGE \
    -iVERSION \
    -iTAGID \
    -iDESCRIPTION \
    -f $(NAME).pinfo \
    "$(NAME)"
endef
endif
endif
