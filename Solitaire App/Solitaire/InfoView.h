/* indent:4  tabsize:8  font:fixed-width */


#import <AppKit/AppKit.h>

@interface InfoView:NSView
{
    BOOL 		showBackground;
    float		fadeFraction;	/* 0 = hidden .. 1 = fully shown */
    NSTimer*		fadeTimer;	/* runs while fading in */
    NSPanel*	infoPanel;
}

+ (void)  initialize;
- (void) mouseDown:(NSEvent*)theEvent;
- (void) drawRect:(NSRect)aRect;

@end
