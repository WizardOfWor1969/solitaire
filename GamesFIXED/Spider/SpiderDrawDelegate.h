/* indent:4  tabsize:8  font:fixed-width */


/*---------------------------------------------------------------------------
| ---------------------------------------------------------------------------
|
|    SpiderDrawDelegate : Object
|
| ----------------------------------------------------------------------------
\----------------------------------------------------------------------------*/

#import <AppKit/AppKit.h>

@class CardPileView;
@class Card;


@interface SpiderDrawDelegate : NSObject
{
    CardPileView* gameCardPiles[10];
}

/*----------------------------------------------------------------------------
|
|    CardPileView delegation methods
|
\---------------------------------------------------------------------------*/

- (void) setGameCardPileViews:(id *)theViews;
- (void) clickedCard:(Card*)aCard in:(CardPileView*)drawCardPileView;

@end