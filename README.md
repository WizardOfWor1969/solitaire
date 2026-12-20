# Solitaire 4.0

A collection of solitaire card games for macOS, descended from the classic
NeXTSTEP / OpenStep Solitaire. Each game is a plug-in "game module" bundle
that the Solitaire app loads at launch.

Games included: **Forty Thieves**, **FreezeL** (FreeCell), **Klondike**,
**Pyramid**, **Spider** and **Tenpile**.

For how to play, see **Help ▸ Solitaire Help** in the app and each game's
rules (**Game ▸ Game Rules…**).

## What's new in 4.0

4.0 brings Solitaire to current macOS:

- Builds with Xcode 14 as a universal app (Intel and Apple Silicon), with the
  card framework and all six games bundled inside the app.
- Game selection: picking a game in the Game Selection window shows its
  options; nothing is dealt until you click **New Deal**. The window also has a
  **Rules…** button for the selected game.
- A modern menu bar with Quit, Preferences and the Game menu, and a Help window.
- Fixes for dragging cards (the dragged cards, and the pile they came from,
  used to vanish during a drag), for 64-bit issues in the card framework, and
  for the old 4-bit NeXT images, which newer macOS versions showed with
  inverted colours.
- Restored the app icon, the game pictures in Game Selection and the hidden
  picture in the About window.
- Version 4.0 with a build number that goes up on every build.

## History

The first release of Solitaire was written by Blake Stone around 1991 for
NeXTSTEP. Gary Ritchie added the game bundle concept and the Forty Thieves,
Pyramid, Spider and Tenpile games. When OpenStep arrived, Todd Thomas and
Bill Chin each converted it separately and then merged their work. Doug
Dickinson wrote FreezeL for release 3.2, and Erik Kay, Matt Ash, Erik Kraft
and David Fedchenko contributed fixes and enhancements. Version 3.2 was
released in September 1998.

Adam Hall carried it forward through later macOS versions and to 4.0.

The original 3.2 README, including its OpenStep build instructions, is kept
unchanged in [Documentation/Solitaire.3.2.README](Documentation/Solitaire.3.2.README).

## Building

Built and tested with Xcode 14.2 on macOS 12.

1. Open `Solitaire.xcworkspace`.
2. Choose the **Solitaire All** scheme. It builds the SolitaireKit framework,
   then the games, then the app.
3. Build (⌘B) or Run (⌘R).

From the command line:

```sh
xcodebuild -workspace Solitaire.xcworkspace -scheme "Solitaire All" \
    -configuration Release build
```

The app is signed for local use only ("Sign to Run Locally"). On another Mac,
open it the first time with right-click ▸ Open, or on macOS 15 and later with
**Open Anyway** in System Settings ▸ Privacy & Security.

### Build numbers

Every build of the app increments the number in
`Solitaire App/BuildNumber.txt` and stamps it into the app's Info.plist as
`CFBundleVersion`. The About window shows it as "Version 4.0 (build N)".
Commit the file whenever you want to keep the count.

### Linux with GNUstep

Solitaire also builds with GNUstep, from GNUmakefiles that sit beside the
Xcode projects (Xcode ignores them). Tested on Debian 12 with gcc,
gnustep-make 2.9, gnustep-base 1.30 and gnustep-gui 0.31.

Install the GNUstep development packages:

```sh
sudo apt install gnustep-make libgnustep-base-dev libgnustep-gui-dev
```

Then, from the top of the project:

```sh
. /usr/share/GNUstep/Makefiles/GNUstep.sh
make
openapp "Solitaire App/Solitaire.app"
```

`make` builds SolitaireKit.framework, the six game bundles and then
`Solitaire.app`, with the framework and the games copied inside the app as
on macOS. `make install` installs the app into GNUstep's Applications folder;
`make clean` removes the build products. The version and build number come
from the same `BuildNumber.txt`, but a GNUstep build does not increment it.

`make appimage` packages the app as `build/Solitaire-4.0-x86_64.AppImage`, a
single file that runs on Linux systems without GNUstep installed. It carries
the GNUstep libraries, display backend and resources, and its launcher points
GNUstep only at those, so a GNUstep on the host is not used. The first run
downloads `linuxdeploy` and `appimagetool` into `build/tools`. The AppImage
needs a C library at least as new as the bundled libraries were built for:
built on Debian 12 that is glibc 2.35, so it runs on Ubuntu 22.04, Debian 12
and newer, but not on Ubuntu 20.04. Build on an older system to reach older
ones.

If you have more than one GNUstep installed, make sure the environment
(`GNUSTEP_MAKEFILES`, `PATH`, `LD_LIBRARY_PATH`) points at only the one you
are building with.

Differences on GNUstep:

- Game windows are loaded from the `.xib` files themselves, as GNUstep has
  no compiled `.nib`s.
- The rules for Forty Thieves, Klondike, Pyramid, Spider and Tenpile lack the
  small picture in their text: those xibs are in the older format, whose
  embedded pictures GNUstep cannot read, so the build leaves them out of its
  copy (`GNUstep/strip-text-attachments.awk`).
- A Klondike hint is cleared by the hint overlay itself catching the click,
  as GNUstep has no event monitors.

Code that differs between the platforms is marked `#ifdef GNUSTEP`; newer
AppKit names missing from GNUstep are supplied by `GNUstep/GNUstepCompat.h`.

## Project layout

| Path | What it is |
|---|---|
| `Solitaire App/` | The application: game selection, preferences, About and Help windows |
| `SolitaireKit/` | Framework shared by the app and the games: cards, piles, `GameModule` |
| `Games/<Name>/` | One project per game, each building `<Name>.bundle` |
| `Games/Template/` | A starting point for writing a new game (not bundled in the app) |
| `Documentation/` | The 1998 developer documentation and the original README |
| `GNUstep/` | Shared pieces of the GNUstep build: compiler flags, compatibility header |

## Writing a game

A game is a bundle whose principal class (named after the bundle) subclasses
`GameModule`. It provides `Engine.nib` (the options shown in Game Selection),
`Rules.nib`, and `SmallGame.nib` / `LargeGame.nib` for the two card sizes.
Start from `Games/Template`, and see `Documentation/WritingSolitaireGames.rtfd`
and `Documentation/GameModule.rtf`.

The app looks for game bundles in its own Resources folder,
`~/Library/Solitaire`, `/LocalLibrary/Solitaire`, and any folders listed in
the `SolitaireBundlePaths` default.

## License

Solitaire 4.0 is distributed under the GNU Affero General Public License,
version 3 or later; see [LICENSE](LICENSE). This is required by the
`RDECocoaGlue` and `RDEUtilities` code, Copyright 2013–2019 Josh Freeman
(from ReDoomEd and PikoPixel), which is licensed under the AGPLv3.

The original Solitaire and its CardSet were placed in the public domain by
their authors. The legal note from the Solitaire 2.1 credits reads:

> This program and source code have been placed in the public domain to
> encourage the creation of new card games for NEXTSTEP. Please give credit
> where credit is due when reusing portions of this code. Do not sell this
> application under any circumstances, however, you may create new games for
> resale using the CardSet. If you reuse the CardSet, please place the
> following note somewhere in your application:
>
> "This software is based in part on the public domain CardSet for NEXTSTEP."

In keeping with that request, this software is based in part on the public
domain CardSet for NEXTSTEP, and it is not to be sold.

The `AlertPanel` sources in Forty Thieves and Pyramid come from a NeXT
example, which states: "You may freely copy, distribute, and reuse the code
in this example."

### Provenance

This code descends from Solitaire 2.1 (1994), whose credits carry the public
domain notice above. The OpenStep conversion and later work that became
release 3.2 (1995–1998) were published as source on the NeXT community FTP
archives, such as ftp.next.peak.org, without terms of their own; the 3.2 and
4.0 beta source releases contain no license beyond the notices quoted here.

The 1998 developer documentation in `Documentation/` is kept as it was
released. Its "All Rights Reserved" copyright footers come from the
documentation template and name no copyright holder.

If you contributed to an earlier release and have a concern about how your
work is credited or licensed here, please open an issue.
