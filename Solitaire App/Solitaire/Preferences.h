/* indent:4  tabsize:8  font:fixed-width */

/*---------------------------------------------------------------------------
|----------------------------------------------------------------------------
|
|    Preferences : NSObject
|
|----------------------------------------------------------------------------
\---------------------------------------------------------------------------*/


#import <AppKit/AppKit.h>
#import <SolitaireKit/CardSet.h>

#define IBOutlet

@interface Preferences:NSObject
{
    IBOutlet NSColorWell*	backgroundColorWell;
    IBOutlet NSMatrix*		cardBackMatrix;
    IBOutlet NSMatrix*		cardSizeMatrix;
    IBOutlet NSButton*     	preDrawSwitch;
    IBOutlet NSPanel*		preferencesPanel;
    IBOutlet NSPanel*		statusPanel;
    IBOutlet NSTextField*	messageField;

    NSImage*	cardBackImage;
    NSImage*	sCardBackImage;
    NSColor* 	backgroundColor;
    CardSize 	cardSize;
    CardBack 	cardBack;
    BOOL 		preDrawCards;
    NSString*	imageFileName;	// the custom card back picture, if any
}

- init;
- (void) defaults:sender;
- (void) saveColor:sender;
- (void) saveCardSize:sender;
- (void) saveCardBack:sender;
- (void) savePreDrawState:sender;
- (void) chooseCustomImage:sender;
- (BOOL) useCustomImageFile:(NSString*)path;
- (void) showPreferences:sender;
- (CardSize) cardSize;
- (CardBack) cardBack;
- (NSColor *) backgroundColor;
- (NSImage*) imageForSize:(CardSize)aSize;
- (NSDragOperation) draggingEntered:(id <NSDraggingInfo>)sender;
- (NSDragOperation) draggingUpdated:(id <NSDraggingInfo>)sender;
- (BOOL) performDragOperation:(id <NSDraggingInfo>)sender;

@end
