/* indent:4  tabsize:8  font:fixed-width */

/*----------------------------------------------------------------------------
|-----------------------------------------------------------------------------
|
|    PyramidPrefs : GamePref
|
|-----------------------------------------------------------------------------
\----------------------------------------------------------------------------*/


#import <AppKit/AppKit.h>
#import <SolitaireKit/GamePref.h>
#import <SolitaireKit/CardSet.h>


@interface PyramidPrefs:GamePref
{
    id 	score;
    int theScore;
}

- (void) registerPrefs;
- (int) pyramidScore;
- (void) setPyramidScore:(int)aScore;
- (void) resetScore:sender;

@end
