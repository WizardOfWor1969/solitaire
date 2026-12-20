#
# Compiler flags shared by every GNUstep GNUmakefile in the project.
#

SOLITAIRE_GNUSTEP_DIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))

# gnu99 for the \u escapes in string literals; the Xcode-only
# "#pragma mark" lines are noise to gcc.
ADDITIONAL_OBJCFLAGS += -std=gnu99 -Wall -Wno-import -Wno-unknown-pragmas \
	-include $(SOLITAIRE_GNUSTEP_DIR)/GNUstepCompat.h
ADDITIONAL_CFLAGS += -Wall
