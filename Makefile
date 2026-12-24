-include ../version.mk

export BUILD_DIR := $(CURDIR)/build

CC=gcc
MAKE=make
BUILD_TYPE ?= debug
BUILD_DIR := $(CURDIR)/build
PROGRAM=wtp
LIBCAPWAP=$(BUILD_DIR)/libcapwap.a
LIBCOMMON_OS=$(BUILD_DIR)/libcommon.a

DEPS=$(wildcard src/*.h common/*.h)
SRCS=$(wildcard src/*.c common/*.c)
OBJS=$(patsubst %.c, %.o, $(SRCS))
#LFLAGS=-lconfig
CFLAGS=-I libcapwap/src -I libcapwap/include/capwap -Wall -fbounds-check -Wpedantic -Wextra

all: $(PROGRAM)

init:
	mkdir -p build

libcapwap: init
	$(MAKE) -C libcapwap

%.o: %.c $(DEPS)
	$(CC) -c -o $@ $< $(CFLAGS) -DVERSION=\"$(VERSION)\" -DPWDFILE=\"$(PWDFILE)\"

$(PROGRAM): libcapwap $(OBJS)
	echo $(OBJS)
	$(CC) -o $(BUILD_DIR)/$@ $^ $(LFLAGS) $(LIBCAPWAP) $(LIBCOMMON_OS)

