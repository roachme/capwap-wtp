-include ../version.mk

export BUILD_DIR := $(CURDIR)/build

CC ?= gcc
BUILD_TYPE ?= debug
PROGRAM = wtp
LIBCAPWAP = $(BUILD_DIR)/libcapwap.a
LIBCOMMON = $(BUILD_DIR)/libcommon.a


PLATFORM ?= linux

DEPS = $(wildcard src/*.h) $(wildcard src/platform/*.h)
SRCS = $(wildcard src/*.c) src/platform/$(PLATFORM).c
OBJS = $(SRCS:.c=.o)

LDLIBS = -luci
ifeq ($(PLATFORM),openwrt)
LDLIBS += -lubus -lubox
endif
CFLAGS = -I libcapwap/include/capwap -I../libcapwap/include/capwap -Wall -fbounds-check -Wpedantic -Wextra


.PHONY: all clean libcapwap common re

all: $(BUILD_DIR)/$(PROGRAM)

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

$(LIBCAPWAP): | $(BUILD_DIR)
	$(MAKE) -C libcapwap

$(LIBCOMMON): | $(BUILD_DIR)
	$(MAKE) -C common

%.o: %.c $(DEPS)
	$(CC) $(CFLAGS) -DVERSION=\"$(VERSION)\" -DPWDFILE=\"$(PWDFILE)\" -c -o $@ $<

$(BUILD_DIR)/$(PROGRAM): $(OBJS) $(LIBCAPWAP) $(LIBCOMMON) | $(BUILD_DIR)
	$(CC) $(LDFLAGS) -o $@ $(OBJS) $(LIBCAPWAP) $(LIBCOMMON) $(LDLIBS)

clean:
	rm -rf $(OBJS) $(BUILD_DIR)
	$(MAKE) -C libcapwap clean
	$(MAKE) -C common clean

re: clean $(BUILD_DIR)/$(PROGRAM)
