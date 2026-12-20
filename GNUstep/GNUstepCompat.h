/*
    GNUstepCompat.h

    Force-included into every GNUstep compile by the GNUmakefiles (never by
    Xcode). It supplies newer AppKit names that this GNUstep gui lacks, so
    the shared sources need no #ifdefs for them.
*/

#ifndef GNUSTEP_COMPAT_H
#define GNUSTEP_COMPAT_H

#if defined(GNUSTEP) && defined(__OBJC__)

#import <AppKit/AppKit.h>

// macOS 10.12 renamed the compositing operations.
#ifndef NSCompositingOperationSourceOver
#define NSCompositingOperationSourceOver NSCompositeSourceOver
#endif

#endif // GNUSTEP && __OBJC__

#endif // GNUSTEP_COMPAT_H
