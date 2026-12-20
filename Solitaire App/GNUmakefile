#
# GNUmakefile for building Solitaire.app with GNUstep.
# The Xcode project is used on macOS; this file is only read by gnustep-make.
# Build SolitaireKit and the games first (the top-level GNUmakefile does).
#

ifeq ($(GNUSTEP_MAKEFILES),)
  GNUSTEP_MAKEFILES := $(shell gnustep-config --variable=GNUSTEP_MAKEFILES 2>/dev/null)
endif
ifeq ($(GNUSTEP_MAKEFILES),)
  $(error GNUSTEP_MAKEFILES is not set; source GNUstep.sh first)
endif

include $(GNUSTEP_MAKEFILES)/common.make

APP_NAME = Solitaire

SRC              = Solitaire
SOLITAIREKIT_DIR = $(abspath ../SolitaireKit)
GAMES_DIR        = ../Games
GAMES            = FortyThieves FreezeL Klondike Pyramid Spider Tenpile

Solitaire_OBJC_FILES = $(wildcard $(SRC)/*.m)

Solitaire_MAIN_MODEL_FILE = Solitaire
# The Mac icon; this GNUstep gui reads .icns through libicns.
Solitaire_APPLICATION_ICON = Solitaire.icns
Solitaire_RESOURCE_FILES = \
	$(SRC)/English.lproj \
	$(wildcard $(SRC)/*.tiff) \
	$(SRC)/Help.rtf \
	$(SRC)/Solitaire.icns \
	$(SRC)/Trumpet.snd \
	$(SRC)/Localizable.strings \
	$(foreach g,$(GAMES),$(GAMES_DIR)/$(g)/$(g).bundle)

include GNUmakefile.preamble
include $(GNUSTEP_MAKEFILES)/application.make
include GNUmakefile.postamble
