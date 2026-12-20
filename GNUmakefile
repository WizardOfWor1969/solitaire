#
# Top-level GNUstep build: SolitaireKit, then the games, then the app.
#   make            build everything in place
#                   (run with: openapp "Solitaire App/Solitaire.app")
#   make install    install Solitaire.app into GNUstep's Applications folder
#   make appimage   package the app as build/Solitaire-<version>-x86_64.AppImage
#   make clean
# macOS builds use Solitaire.xcworkspace instead.
#
# Plain make rather than gnustep-make's aggregate.make, which cannot cope
# with the space in "Solitaire App".
#

APP_DIR = Solitaire App

.PHONY: all install uninstall appimage clean distclean

all:
	$(MAKE) -C SolitaireKit
	$(MAKE) -C Games
	$(MAKE) -C "$(APP_DIR)"

# The app carries the framework and games inside it, so only it is installed.
install: all
	$(MAKE) -C "$(APP_DIR)" install

uninstall:
	$(MAKE) -C "$(APP_DIR)" uninstall

appimage: all
	GNUstep/make-appimage.sh

clean distclean:
	$(MAKE) -C SolitaireKit $@
	$(MAKE) -C Games $@
	$(MAKE) -C "$(APP_DIR)" $@
