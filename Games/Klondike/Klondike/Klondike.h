/* indent:4  tabsize:8  font:fixed-width */

/*---------------------------------------------------------------------------
|----------------------------------------------------------------------------
|
|    Klondike : GameModule
|
|    Klondike game controller.
|
|
|  CREDITS
|
|    Gary Ritchie<gary@uaneuro.uah.ualberta.ca>
|        -- conversion to dynamic loading, minor tweaking
|
|    Michael McCulloch<michael@hsv.tybrin.com>
|        -- preferences, artwork
|
|    Blake Stone<bstone@acs.ucalgary.ca>
|        -- original concept and implementation
|
|----------------------------------------------------------------------------
\---------------------------------------------------------------------------*/


#import <AppKit/AppKit.h>
#import <SolitaireKit/GameModule.h>

@class CardPile;
@class CardPileView;

#ifndef IBOutlet
#define IBOutlet
#endif

@interface Klondike : GameModule
{
    IBOutlet CardPileView* 	drawPileView;
    IBOutlet CardPileView* 	discardPileView;

    IBOutlet CardPileView* 	gamePileView1;
    IBOutlet CardPileView* 	gamePileView2;
    IBOutlet CardPileView* 	gamePileView3;
    IBOutlet CardPileView* 	gamePileView4;
    IBOutlet CardPileView* 	gamePileView5;
    IBOutlet CardPileView* 	gamePileView6;
    IBOutlet CardPileView* 	gamePileView7;

    IBOutlet CardPileView* 	suitPileView1;
    IBOutlet CardPileView* 	suitPileView2;
    IBOutlet CardPileView* 	suitPileView3;
    IBOutlet CardPileView* 	suitPileView4;
    
    CardPile* 		recycleCardPile;
    
    id 				suitPileDelegate;
    id 				drawPileDelegate;
    id 				gamePileDelegate;
    id 				discardPileDelegate;

    CardPile* 		prevDeck;

    NSView*		hintView;	/* yellow outlines shown by -hint: */
    id			hintMonitor;	/* clears the hint on the next click */
    BOOL		hintSolving;	/* the solver is working on a hint */
    unsigned int	hintGeneration;	/* bumped whenever a hint is cleared */
    unsigned int	solveGeneration; /* the hint the running solve will fill */
    NSData*		solvingState;	/* the position being solved */
    int			activeDrawCount; /* 1 or 3, as dealt */
}

/*" Our single instance "*/
+ (Klondike*) sharedInstance;

/*" Initialization/deallocation "*/
- initFromBundle:(NSBundle*)aBundle withName:(NSString*)name;

- (void) setupGame:(BOOL)redeal;

/*" Suggest a move: outline it in the game window for a moment. "*/
- (void) hint:sender;

@end

