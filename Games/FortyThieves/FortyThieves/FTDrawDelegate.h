/* indent:4  tabsize:8  font:fixed-width */


/*---------------------------------------------------------------------------
| ---------------------------------------------------------------------------
|
|    FTDrawDelegate : NSObject
|
| ----------------------------------------------------------------------------
\----------------------------------------------------------------------------*/

#import <AppKit/AppKit.h>

@class CardPileView;
@class Card;


@interface FTDrawDelegate : NSObject
{
    CardPileView* discardPileView;
}

/*----------------------------------------------------------------------------
|
|    CardPileView delegation methods
|
\---------------------------------------------------------------------------*/

- (void) setDiscardCardPileView:(CardPileView*) theView;
- (void)clickedCard:(Card*)aCard in:(CardPileView*)drawCardPileView;

@end