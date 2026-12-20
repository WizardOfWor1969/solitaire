/* indent:4  tabsize:8  font:fixed-width */

#import "InfoView.h"

#define FADE_STEPS	15		/* same number of steps as the original */
#define FADE_INTERVAL	(1.0/30.0)	/* seconds per step: about half a second */

@implementation InfoView

static NSImage* _infoImage;

+ (void) initialize
{
    if (self == [InfoView class])
    {
        _infoImage = [[NSImage imageNamed:@"Info"] retain];
    }
}

- (void) dealloc
{
    [fadeTimer invalidate];
    [super dealloc];
}

- (BOOL) acceptsFirstMouse:(NSEvent*)theEvent
{
    // Let the first click on an inactive Info panel toggle the picture too.
    return YES;
}

- (void) fadeStep:(NSTimer*)timer
{
    fadeFraction += 1.0 / FADE_STEPS;
    if (fadeFraction >= 1.0)
    {
        fadeFraction = 1.0;
        [fadeTimer invalidate];
        fadeTimer = nil;
    }
    [self setNeedsDisplay:YES];
}

- (void) mouseDown:(NSEvent*)theEvent 
{
    // Switch between showing the background picture and not. The original
    // faded it in by calling -display in a tight loop; modern AppKit
    // coalesces those, so the fade is now driven by a timer.
    showBackground = showBackground ? NO : YES;

    [fadeTimer invalidate];
    fadeTimer = nil;

    if (showBackground)
    {
        fadeFraction = 0.0;
        fadeTimer = [NSTimer timerWithTimeInterval:FADE_INTERVAL target:self
            selector:@selector(fadeStep:) userInfo:nil repeats:YES];
#ifdef GNUSTEP
        // GNUstep accepts NSRunLoopCommonModes but never fires timers
        // added to it, so name the modes the panel actually runs in.
        [[NSRunLoop currentRunLoop] addTimer:fadeTimer forMode:NSDefaultRunLoopMode];
        [[NSRunLoop currentRunLoop] addTimer:fadeTimer forMode:NSEventTrackingRunLoopMode];
#else
        [[NSRunLoop currentRunLoop] addTimer:fadeTimer forMode:NSRunLoopCommonModes];
#endif
    }
    [self setNeedsDisplay:YES];
}

- (void) drawRect:(NSRect)aRect
{
    NSRect	bounds = [self bounds];
    NSSize	size = [_infoImage size];
    NSRect	picture;

    if (!showBackground || fadeFraction <= 0.0) return;

    // The picture has a white background and is shorter than the panel:
    // fade in a white backdrop with it and centre the picture on it.
    [[[NSColor whiteColor] colorWithAlphaComponent:fadeFraction] set];
    NSRectFillUsingOperation(bounds, NSCompositingOperationSourceOver);

    picture.size = size;
    picture.origin.x = floor(NSMidX(bounds) - size.width / 2.0);
    picture.origin.y = floor(NSMidY(bounds) - size.height / 2.0);
    [_infoImage drawInRect:picture fromRect:NSZeroRect
        operation:NSCompositingOperationSourceOver fraction:fadeFraction
        respectFlipped:YES hints:nil];
}    

@end
