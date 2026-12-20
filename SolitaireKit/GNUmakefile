#
# GNUmakefile for building SolitaireKit with GNUstep.
# The Xcode project is used on macOS; this file is only read by gnustep-make.
#

ifeq ($(GNUSTEP_MAKEFILES),)
  GNUSTEP_MAKEFILES := $(shell gnustep-config --variable=GNUSTEP_MAKEFILES 2>/dev/null)
endif
ifeq ($(GNUSTEP_MAKEFILES),)
  $(error GNUSTEP_MAKEFILES is not set; source GNUstep.sh first)
endif

include $(GNUSTEP_MAKEFILES)/common.make

FRAMEWORK_NAME = SolitaireKit
SolitaireKit_CURRENT_VERSION_NAME = A

SRC        = SolitaireKit
CARDSET    = $(SRC)/CardSet.subproj
UNDO       = $(SRC)/undo.subproj
RDEGLUE    = ../RDECocoaGlue
RDEUTILS   = ../RDEUtilities

SolitaireKit_OBJC_FILES = \
	$(wildcard $(SRC)/*.m) \
	$(wildcard $(CARDSET)/*.m) \
	$(wildcard $(UNDO)/*.m) \
	$(wildcard $(RDEGLUE)/*.m) \
	$(wildcard $(RDEUTILS)/*.m)

PUBLIC_HEADERS = \
	$(wildcard $(SRC)/*.h) \
	$(wildcard $(CARDSET)/*.h) \
	$(wildcard $(UNDO)/*.h) \
	$(wildcard $(RDEGLUE)/*.h) \
	$(wildcard $(RDEUTILS)/*.h)

SolitaireKit_RESOURCE_FILES = \
	$(wildcard $(CARDSET)/*.tiff)

SolitaireKit_LOCALIZED_RESOURCE_FILES =
SolitaireKit_LANGUAGES = English
SolitaireKit_RESOURCE_FILES += $(SRC)/Localizable.strings

include GNUmakefile.preamble
include $(GNUSTEP_MAKEFILES)/framework.make
include GNUmakefile.postamble
