# src/test/modules/pg_cron/Makefile

EXTENSION = pg_cron

DATA_built = $(EXTENSION)--1.0.sql
DATA = $(wildcard $(EXTENSION)--*--*.sql)

REGRESS_OPTS =--temp-config=./pg_cron.conf --temp-instance=./tmp_check
REGRESS = pg_cron-test 
PG_CONFIG ?= pg_config

# compilation configuration
MODULE_big = $(EXTENSION)
OBJS = $(patsubst %.c,%.o,$(wildcard src/*.c))
CC := $(shell $(PG_CONFIG) --cc)
ifeq ($(CC),gcc)
    PG_CPPFLAGS = -std=c99 -Wall -Wextra -Werror -Wno-unused-parameter -Wno-uninitialized -Wno-implicit-fallthrough -Iinclude -I$(libpq_srcdir)
else ifeq ($(CC),cl)
    PG_CPPFLAGS = -Iinclude -I$(libpq_srcdir) -IC:/PROGRA~1/POSTGR~1/17/include/server/port/win32_msvc
else
    PG_CPPFLAGS = -std=c99 -Wall -Wextra -Werror -Wno-missing-variable-declarations -Wno-unused-parameter -Wno-implicit-fallthrough -Iinclude -I$(libpq_srcdir)
endif
ifeq ($(shell uname -s),SunOS)
    PG_CPPFLAGS += -Wno-sign-compare -D__EXTENSIONS__
endif
SHLIB_LINK = $(libpq)
EXTRA_CLEAN += $(addprefix src/,*.gcno *.gcda) # clean up after profiling runs

PGXS := $(shell $(PG_CONFIG) --pgxs)
include $(PGXS)

# cl.exe compatibility
ifeq ($(CC),cl)
%.o: %.c
	$(CC) $(CFLAGS) $(CPPFLAGS) $< /Fo:$@ /c

LDFLAGS := $(foreach f,$(LDFLAGS),$(if $(filter -L%,$(f)),/LIBPATH:$(patsubst -L%,%,$(f)),$(f)))
SHLIB_LINK := $(foreach f,$(SHLIB_LINK), \
  $(if $(filter -L%,$(f)), \
    /LIBPATH:$(patsubst -L%,%,$(f)), \
  $(if $(filter -l%,$(f)), \
    $(eval _lib := $(patsubst -l%,%.lib,$(f)))$(if $(filter pq.lib,$(_lib)),libpq.lib,$(_lib)), \
    $(f) \
  )))

LIBS := $(foreach lib,$(filter -l%,$(LIBS)), \
  $(if $(filter pgcommon pgport,$(patsubst -l%,%,$(lib))), \
    lib$(patsubst -l%,%,$(lib)).a, \
    $(patsubst -l%,%.lib,$(lib)) \
  ))

$(shlib): $(OBJS) | $(SHLIB_PREREQS)
	$(CC) $(CFLAGS) /LD /Fe:$@  $(OBJS) /link $(LDFLAGS) $(LDFLAGS_SL) $(SHLIB_LINK) $(LIBS)

endif

$(EXTENSION)--1.0.sql: $(EXTENSION).sql
	cat $^ > $@
