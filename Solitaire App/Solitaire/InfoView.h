/* indent:4  tabsize:8  font:fixed-width */


#import <AppKit/AppKit.h>

@interface InfoView:NSView
{
    BOOL 		showBackground;
    NSPanel*	infoPanel;
}

+ (void)  initialize;
- (void) mouseDown:(NSEvent*)theEvent;
- (void) drawRect:(NSRect)aRect;

@end
