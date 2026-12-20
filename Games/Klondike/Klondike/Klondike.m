/* indent:4  tabsize:8  font:fixed-width */

#import "Klondike.h"
#import "localstrings.h"
#import "KlondikePrefs.h"
#import "DrawPileDelegate.h"
#import "GamePileDelegate.h"
#import "SuitPileDelegate.h"
#import "DiscardPileDelegate.h"
#import <SolitaireKit/CardPileView.h>

/*---------------------------------------------------------------------------
|
|    KlondikeHintView
|
|----------------------------------------------------------------------------
|
|    A transparent view laid over the game window that outlines the cards
|    of a suggested move in yellow and shows a line of text describing it.
|    It ignores the mouse, so the cards underneath can still be played.
|
\----------------------------------------------------------------------------*/

@interface KlondikeHintView : NSView
{
    NSArray*	rects;		/* NSValue-wrapped NSRects, our coordinates */
    NSString*	message;
}
- (void) setRects:(NSArray*)theRects message:(NSString*)theMessage;
@end

@implementation KlondikeHintView

- (void) dealloc
{
    [rects release];
    [message release];
    [super dealloc];
}

- (NSView*) hitTest:(NSPoint)aPoint
{
    return nil;		// let clicks through to the cards
}

- (void) setRects:(NSArray*)theRects message:(NSString*)theMessage
{
    [rects release];
    rects = [theRects copy];
    [message release];
    message = [theMessage copy];
    [self setNeedsDisplay:YES];
}

- (void) drawRect:(NSRect)aRect
{
    NSColor*	yellow = [NSColor colorWithCalibratedRed:1.0 green:0.85 blue:0.0 alpha:1.0];
    NSValue*	value;

    for (value in rects)
    {
        NSRect		box = NSInsetRect([value rectValue], -4.0, -4.0);
        NSBezierPath*	path = [NSBezierPath bezierPathWithRoundedRect:box
                                    xRadius:8.0 yRadius:8.0];

        [[yellow colorWithAlphaComponent:0.25] set];
        [path fill];
        [yellow set];
        [path setLineWidth:4.0];
        [path stroke];
    }

    if (message)
    {
        NSDictionary* attributes = [NSDictionary dictionaryWithObjectsAndKeys:
            [NSFont boldSystemFontOfSize:13.0], NSFontAttributeName,
            yellow, NSForegroundColorAttributeName, nil];
        [message drawAtPoint:NSMakePoint(10.0, 7.0) withAttributes:attributes];
    }
}

@end


static id _klondikeSharedInstance = nil;


@implementation Klondike

+ (Klondike*) sharedInstance
/*"
 Instead of the old method of calling SolGameController when
 you wanted to message the Klondike game module, you now
 call [Klondike sharedInstance] and direct messages to
 the returned instance. You can use this to check if the game
 has been won, among other things.
"*/
{
    return _klondikeSharedInstance;
}

- initFromBundle:(NSBundle*)aBundle withName:(NSString*)name
/*"
 Extends our superclass method in order to set our shared
 instance variable.
"*/
{
    [super initFromBundle:aBundle withName:name];

    // This is used instead of having a global SolGameController()
    // function. It is assumed that this method will be called
    // only once and that our +sharedInstance method will return
    // the single instance.
    _klondikeSharedInstance = self;
    
    return self;
}


/*---------------------------------------------------------------------------
|
|    - startGame:
|
|----------------------------------------------------------------------------
|
|    Start a new game.
|			
\----------------------------------------------------------------------------*/

- (void) startGame:sender
{
    [super startGame:sender];
    [self setupGame:YES];
}


/*---------------------------------------------------------------------------
|
|    - restartGame:
|
|----------------------------------------------------------------------------
|
|    Restart the game in progress (i.e. don't shuffle the cards).
|			
\----------------------------------------------------------------------------*/

- (void) restartGame:sender
{
    [super restartGame:sender];
    [self setupGame:NO];    
}


/*---------------------------------------------------------------------------
|
|    - setupGame:(BOOL)redeal
|
|----------------------------------------------------------------------------
|
|    Setup a new game.  If "redeal" is true, deal a new deck, otherwise
|    use the same cards as the previous game.
|			
\----------------------------------------------------------------------------*/

- (void) setupGame:(BOOL)redeal
{
    int 			pileIndex, cardIndex , i;
    CardPileView*  	suitCardPiles[4];
    CardPileView*  	gameCardPiles[7];
    CardPile*  		drawCardPile;

    [self clearHint];
    [gameWindow disableFlushWindow];

    [drawPileDelegate setDrawCardCount:[(KlondikePrefs*)prefs cardsToDraw]];
    [discardPileDelegate setDrawCardCount:[(KlondikePrefs*)prefs cardsToDraw]];
    
    //----------------------------------------------------------------
    //    Sync pile id's with current game window and set 
    //    preferences and delegates
    //----------------------------------------------------------------
    
    suitCardPiles[0] = suitPileView1;
    suitCardPiles[1] = suitPileView2;
    suitCardPiles[2] = suitPileView3;
    suitCardPiles[3] = suitPileView4;
    for (i = 0; i < 4; i++)
    {
        [suitCardPiles[i] setBackgroundColor:desktopColor];
        [suitCardPiles[i] setCardSize:cardSize];
        [suitCardPiles[i] setDelegate:suitPileDelegate];
    }
    
    gameCardPiles[0] = gamePileView1;
    gameCardPiles[1] = gamePileView2;
    gameCardPiles[2] = gamePileView3;
    gameCardPiles[3] = gamePileView4;
    gameCardPiles[4] = gamePileView5;
    gameCardPiles[5] = gamePileView6;
    gameCardPiles[6] = gamePileView7;
    for (i = 0; i < 7; i++)
    {
        [gameCardPiles[i] setBackgroundColor:desktopColor];
        [gameCardPiles[i] setCardSize:cardSize];
        [gameCardPiles[i] setDelegate:gamePileDelegate];
    }
    
    [gamePileDelegate setSuitCardPileViews:suitCardPiles];
    
    [drawPileView setBackgroundColor:desktopColor];
    [drawPileView setCardSize:cardSize];
    drawCardPile = [drawPileView cardPile];
    [drawPileDelegate setDiscardCardPileView:discardPileView];
    [drawPileView setDelegate:drawPileDelegate];
    
    [discardPileView setBackgroundColor:desktopColor];
    [discardPileView setCardSize:cardSize];
    [discardPileView setDelegate:discardPileDelegate];
    [discardPileDelegate setSuitCardPileViews:suitCardPiles];

    [gameWindow display];
    [gameWindow enableFlushWindow];
    [gameWindow flushWindow];


    //-----------------------------------------------------------------------
    //    Empty the recycle pile
    //-----------------------------------------------------------------------
    
    [recycleCardPile empty];

    //-----------------------------------------------------------------------
    //    Initialize the drawPileView to have a shuffled
    //    deck
    //-----------------------------------------------------------------------
    [drawCardPile empty];
    if (redeal)
    {
        [drawCardPile addDeck];
        [drawCardPile shuffle];
	
	// make a copy of the CardPile for restart option
	if (!prevDeck)
	{
	    prevDeck = [[CardPile allocWithZone:[self zone]]
	                           initForCardSize:cardSize];
	}
	else
	{
	    [prevDeck empty];
	    [prevDeck setCardSize:cardSize];
	}
    [prevDeck addCopyOfPile:drawCardPile];
    }
    else
    {
        if (prevDeck)
	{
	    // copy the saved deck back to the game deck
	    [prevDeck setCardSize:cardSize];
	    [drawCardPile addCopyOfPile:prevDeck];
	}
	else
	{
	    // this shouldn't happen, but just in case...
	    [drawCardPile empty];
	    [drawCardPile addDeck];
	    [drawCardPile shuffle];
	}
    }

    
    //----------------------------------------------------------------------
    //    Initialize the discardPileView as empty
    //----------------------------------------------------------------------

    [[discardPileView cardPile] empty];
    [discardPileView display];

    //-----------------------------------------------------------------------
    //    Initialize the four "suit piles" as empty
    //-----------------------------------------------------------------------

    for (pileIndex = 0; pileIndex < 4; pileIndex++)
    {
        [[suitCardPiles[pileIndex] cardPile] empty];
        [suitCardPiles[pileIndex] display];
    }

    //-----------------------------------------------------------------------
    //    Initialize and deal cards to the seven "user piles"
    //-----------------------------------------------------------------------

    for (pileIndex = 0; pileIndex < 7; pileIndex++)
    {
        CardPile* userPile = [gameCardPiles[pileIndex] cardPile];
        
        [userPile empty];
        [gameCardPiles[pileIndex] display];
    }

    for (pileIndex = 0; pileIndex < 7; pileIndex++)
    {
        CardPile* userPile = [gameCardPiles[pileIndex] cardPile];
        
        for (cardIndex = 0; cardIndex <= pileIndex; cardIndex++)
        {
            Card* tempCard = [drawCardPile dealTopCard];

            [userPile insertCard:tempCard at:CS_TOP];
            [gameCardPiles[pileIndex] display];
        }
        [[userPile topCard] flip];
        [gameCardPiles[pileIndex] display];
    }

    //-----------------------------------------------------------------------
    //    Draw the remaining cards on the
    //    drawPileView
    //-----------------------------------------------------------------------

    //[drawPileView display];
    
    [gameWindow display];

    [gameWindow makeKeyAndOrderFront:self]; 
}


/*---------------------------------------------------------------------------
|
|    Hints
|
|----------------------------------------------------------------------------
|
|    -hint: looks for a useful move, in this order:
|
|      1. turn over a face-down card at the top of a column
|      2. play a card (waste or column top) onto a suit pile
|      3. move a column's face-up run elsewhere to uncover a face-down card
|      4. play the waste card onto a column
|      5. draw from the stock, or turn the waste pile back over
|
|    and outlines it in the game window for a few seconds.
|
\----------------------------------------------------------------------------*/

#define HINT_SECONDS	3.0

static NSString* cardName(Card* aCard)
{
    static NSString* values[] = { @"A", @"2", @"3", @"4", @"5", @"6", @"7",
                                  @"8", @"9", @"10", @"J", @"Q", @"K" };
    static NSString* suits[] = { @"\u2663", @"\u2660", @"\u2666", @"\u2665" };
                                 /* clubs, spades, diamonds, hearts */

    return [NSString stringWithFormat:@"%@%@",
        values[[aCard value]], suits[[aCard suit]]];
}

static BOOL canPlayOnSuitPile(Card* aCard, CardPileView* suitView)
{
    Card* top = [[suitView cardPile] topCard];

    if (top)
        return ([aCard suit] == [top suit]) && ([aCard value] == [top value] + 1);
    return [aCard value] == CS_ACE;
}

static BOOL canPlayOnColumn(Card* aCard, CardPileView* columnView)
{
    Card* top = [[columnView cardPile] topCard];

    if (top)
        return [top isFaceUp] && ([top cardColor] != [aCard cardColor]) &&
               ([top value] == [aCard value] + 1);
    return [aCard value] == CS_KING;
}

- (void) clearHint
{
    [NSObject cancelPreviousPerformRequestsWithTarget:self
        selector:@selector(clearHint) object:nil];
    if (hintMonitor)
    {
        [NSEvent removeMonitor:hintMonitor];
        hintMonitor = nil;
    }
    if (hintView)
    {
        [hintView removeFromSuperview];
        [hintView release];
        hintView = nil;
    }
}

/* The rect, in the game window's content view, of a card, of the run from
   aCard to the top of its pile, or of the empty slot of a pile. */
- (NSValue*) hintRectForCard:(Card*)aCard run:(BOOL)wholeRun in:(CardPileView*)pileView
{
    NSView*	contentView = [gameWindow contentView];
    NSRect	rect;

    if (aCard)
    {
        rect = [pileView getRectForCard:aCard];
        if (wholeRun)
            rect = NSUnionRect(rect, [pileView getRectForCard:[[pileView cardPile] topCard]]);
    }
    else
    {
        NSSize size = (cardSize == CS_SMALL) ?
            NSMakeSize(CS_SMALLCARDWIDTH, CS_SMALLCARDHEIGHT) :
            NSMakeSize(CS_CARDWIDTH, CS_CARDHEIGHT);
        NSRect bounds = [pileView bounds];

        rect = NSMakeRect(0.0, NSMaxY(bounds) - size.height, size.width, size.height);
    }
    return [NSValue valueWithRect:[pileView convertRect:rect toView:contentView]];
}

- (void) showHint:(NSString*)theMessage rects:(NSArray*)theRects
{
    NSView* contentView = [gameWindow contentView];

    [self clearHint];
    hintView = [[KlondikeHintView alloc] initWithFrame:[contentView bounds]];
    [hintView setAutoresizingMask:NSViewWidthSizable | NSViewHeightSizable];
    [(KlondikeHintView*)hintView setRects:theRects message:theMessage];
    [contentView addSubview:hintView positioned:NSWindowAbove relativeTo:nil];
    [self performSelector:@selector(clearHint) withObject:nil afterDelay:HINT_SECONDS];

    // Any click in the game window (playing a card, the stock, Hint
    // again...) clears the hint at once. The click itself carries on as
    // normal; Hint simply shows a fresh one.
    hintMonitor = [NSEvent addLocalMonitorForEventsMatchingMask:
            (NSEventMaskLeftMouseDown | NSEventMaskRightMouseDown)
        handler:^NSEvent* (NSEvent* event) {
            if ([event window] == gameWindow)
                [self clearHint];
            return event;
        }];
}

- (void) hint:sender
{
    CardPileView*	columns[7];
    CardPileView*	suitPiles[4];
    CardPile*		discardPile = [discardPileView cardPile];
    Card*		wasteCard = [discardPile topCard];
    int			i, j, k;

    columns[0] = gamePileView1; columns[1] = gamePileView2;
    columns[2] = gamePileView3; columns[3] = gamePileView4;
    columns[4] = gamePileView5; columns[5] = gamePileView6;
    columns[6] = gamePileView7;
    suitPiles[0] = suitPileView1; suitPiles[1] = suitPileView2;
    suitPiles[2] = suitPileView3; suitPiles[3] = suitPileView4;

    if (!gameWindow || ![gameWindow isVisible]) return;

    // 1. A face-down card on top of a column: turn it over.
    for (i = 0; i < 7; i++)
    {
        Card* top = [[columns[i] cardPile] topCard];

        if (top && ![top isFaceUp])
        {
            [self showHint:@"Click the face-down card to turn it over."
                     rects:[NSArray arrayWithObject:
                        [self hintRectForCard:top run:NO in:columns[i]]]];
            return;
        }
    }

    // 2. A card that can go onto a suit pile: the waste card, then column tops.
    for (i = -1; i < 7; i++)
    {
        CardPileView*	from = (i < 0) ? discardPileView : columns[i];
        Card*		card = (i < 0) ? wasteCard : [[columns[i] cardPile] topCard];

        if (!card || ![card isFaceUp]) continue;
        for (j = 0; j < 4; j++)
        {
            if (canPlayOnSuitPile(card, suitPiles[j]))
            {
                Card* target = [[suitPiles[j] cardPile] topCard];

                [self showHint:[NSString stringWithFormat:@"Move the %@ to the suit pile%@.",
                        cardName(card), target ? [NSString stringWithFormat:@" on the %@", cardName(target)] : @""]
                         rects:[NSArray arrayWithObjects:
                            [self hintRectForCard:card run:NO in:from],
                            [self hintRectForCard:target run:NO in:suitPiles[j]], nil]];
                return;
            }
        }
    }

    // 3. Move a column's face-up run to uncover a face-down card.
    for (i = 0; i < 7; i++)
    {
        CardPile*	pile = [columns[i] cardPile];
        int		first = -1;

        for (k = 0; k < [pile cardCount]; k++)
        {
            if ([[pile cardAtIndex:k] isFaceUp]) { first = k; break; }
        }
        if (first <= 0) continue;	// nothing face-down underneath

        for (j = 0; j < 7; j++)
        {
            Card* base = [pile cardAtIndex:first];

            if (j == i || !canPlayOnColumn(base, columns[j])) continue;
            {
                Card*		target = [[columns[j] cardPile] topCard];
                NSString*	what = (first == [pile cardCount] - 1) ?
                    [NSString stringWithFormat:@"the %@", cardName(base)] :
                    [NSString stringWithFormat:@"the cards from the %@ down", cardName(base)];
                NSString*	where = target ?
                    [NSString stringWithFormat:@"onto the %@", cardName(target)] :
                    @"into the empty column";

                [self showHint:[NSString stringWithFormat:@"Move %@ %@.", what, where]
                         rects:[NSArray arrayWithObjects:
                            [self hintRectForCard:base run:YES in:columns[i]],
                            [self hintRectForCard:target run:NO in:columns[j]], nil]];
                return;
            }
        }
    }

    // 4. The waste card onto a column.
    if (wasteCard)
    {
        for (j = 0; j < 7; j++)
        {
            if (canPlayOnColumn(wasteCard, columns[j]))
            {
                Card* target = [[columns[j] cardPile] topCard];

                [self showHint:[NSString stringWithFormat:@"Move the %@ %@.", cardName(wasteCard),
                        target ? [NSString stringWithFormat:@"onto the %@", cardName(target)] :
                                 @"into the empty column"]
                         rects:[NSArray arrayWithObjects:
                            [self hintRectForCard:wasteCard run:NO in:discardPileView],
                            [self hintRectForCard:target run:NO in:columns[j]], nil]];
                return;
            }
        }
    }

    // 5. Draw from the stock, or turn the waste pile back over.
    if ([[drawPileView cardPile] cardCount] > 0)
    {
        [self showHint:@"Click the stock to turn over more cards."
                 rects:[NSArray arrayWithObject:
                    [self hintRectForCard:[[drawPileView cardPile] topCard] run:NO in:drawPileView]]];
        return;
    }
    if ([discardPile cardCount] > 0)
    {
        [self showHint:@"Click the empty stock to turn the waste pile back over."
                 rects:[NSArray arrayWithObject:
                    [self hintRectForCard:nil run:NO in:drawPileView]]];
        return;
    }

    [self showHint:@"No more moves. Try Restart or New Deal." rects:[NSArray array]];
}


/*---------------------------------------------------------------------------
|
|    - endGame:sender
|
|----------------------------------------------------------------------------
|
|    End the game in progress.  Discard the game window.
|			
\----------------------------------------------------------------------------*/

- (void) endGame:sender
{
    [self clearHint];
    [super endGame:sender];

    // ****custom code here****
}


/*---------------------------------------------------------------------------
|
|    - checkForWin
|
|----------------------------------------------------------------------------
|
|    Called to check the state of the game.
|
\----------------------------------------------------------------------------*/

- (void) checkForWin
{
    if ([[suitPileView1 cardPile] cardCount] +
            [[suitPileView2 cardPile] cardCount] +
            [[suitPileView3 cardPile] cardCount] +
            [[suitPileView4 cardPile] cardCount] == 52)
    {
    	[self win];
    }
}

@end

