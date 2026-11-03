/* indent:4  tabsize:8  font:fixed-width */

/*----------------------------------------------------------------------------
|-----------------------------------------------------------------------------
|
|    KlondikePrefs : GamePref
|
|-----------------------------------------------------------------------------
\----------------------------------------------------------------------------*/


#import <AppKit/AppKit.h>
#import <SolitaireKit/GamePref.h>
#import <SolitaireKit/CardSet.h>


@interface KlondikePrefs:GamePref
{
    id cardsToDrawMatrix;
    int cardsToDraw;
}

- (void) saveCardsToDraw:sender;
- (int) cardsToDraw;

@end
