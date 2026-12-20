# GNUstep build for all game bundles; macOS uses the Xcode projects.
ifeq ($(GNUSTEP_MAKEFILES),)
  GNUSTEP_MAKEFILES := $(shell gnustep-config --variable=GNUSTEP_MAKEFILES 2>/dev/null)
endif

include $(GNUSTEP_MAKEFILES)/common.make

SUBPROJECTS = FortyThieves FreezeL Klondike Pyramid Spider Tenpile

include $(GNUSTEP_MAKEFILES)/aggregate.make
