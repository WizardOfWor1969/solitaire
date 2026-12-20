/* indent:4  tabsize:8  font:fixed-width */

/*----------------------------------------------------------------------------
|-----------------------------------------------------------------------------
|
|    TenpilePrefs : GamePref
|
|-----------------------------------------------------------------------------
\----------------------------------------------------------------------------*/


#import <AppKit/AppKit.h>
#import <SolitaireKit/GamePref.h>
#import <SolitaireKit/CardSet.h>


@interface TenpilePrefs : GamePref
{
  int hiddenCards;
  id hiddenCardsMatrix;
}

- (void) registerPrefs;
- (void) saveHiddenCards:sender;
- (int) hiddenCards;

@end
