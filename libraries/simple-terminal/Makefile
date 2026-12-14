# st - simple terminal
# See LICENSE file for copyright and license details.
.POSIX:

include config.mk

# not sure if we need this if there is no way to generate pinfo files
ifdef BUILD_QNX
ifndef BUILD_QNX_SELF_HOSTED
NAME=st
define PINFO
PINFO DESCRIPTION = Terminal emulator from suckless.org
PINFO INSTALLDIR=$(DESTDIR)$(PREFIX)/bin
PINFO NAME=$(NAME)
endef
endif
endif

SRC=st.c main.c
ifdef BUILD_LINUX
SRC += x.c
endif
ifdef BUILD_QNX
SRC += screen.c config.c
endif

OBJ = $(SRC:.c=.o)

all: st
ifdef BUILD_QNX
ifndef BUILD_QNX_SELF_HOSTED
all: st.pinfo
endif
endif

config.h:
	cp config.def.h config.h

.c.o:
	$(CC) $(STCFLAGS) -c $<

st.o: config.h st.h win.h
x.o: arg.h config.h st.h win.h
main.o: arg.h config.h st.h win.h
ifdef BUILD_QNX
screen.o: st.h win.h
ifndef BUILD_QNX_SELF_HOSTED
st.pinfo:
	$(ADD_PINFO)
	$(ATTACH_USE)
endif
endif

$(OBJ): config.h config.mk

st: $(OBJ)
	$(CC) -o $@ $(OBJ) $(STLDFLAGS)

clean:
	rm -f st $(OBJ) st-$(VERSION).tar.gz
ifdef BUILD_QNX
ifndef BUILD_QNX_SELF_HOSTED
	rm -f st.pinfo
endif
endif

dist: clean
	mkdir -p st-$(VERSION)
	cp -R FAQ LEGACY TODO LICENSE Makefile README config.mk\
		config.def.h st.info st.1 arg.h st.h win.h $(SRC)\
		st-$(VERSION)
	tar -cf - st-$(VERSION) | gzip > st-$(VERSION).tar.gz
	rm -rf st-$(VERSION)

install: st
	mkdir -p $(DESTDIR)$(PREFIX)/bin
	cp -f st $(DESTDIR)$(PREFIX)/bin
	chmod 755 $(DESTDIR)$(PREFIX)/bin/st
	mkdir -p $(DESTDIR)$(MANPREFIX)/man1
	sed "s/VERSION/$(VERSION)/g" < st.1 > $(DESTDIR)$(MANPREFIX)/man1/st.1
	chmod 644 $(DESTDIR)$(MANPREFIX)/man1/st.1
	tic -sx st.info
	@echo Please see the README file regarding the terminfo entry of st.
ifdef BUILD_QNX
ifndef BUILD_QNX_SELF_HOSTED
install: st.pinfo
endif
endif

uninstall:
	rm -f $(DESTDIR)$(PREFIX)/bin/st
	rm -f $(DESTDIR)$(MANPREFIX)/man1/st.1

.PHONY: all clean dist install uninstall
