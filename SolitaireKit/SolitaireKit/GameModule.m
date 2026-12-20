/* indent:4  tabsize:8  font:fixed-width */

#import <SolitaireKit/GameModule.h>
#import <SolitaireKit/GamePref.h>
#import "localstrings.h"
#import <SolitaireKit/SmallCard.h>
#import <SolitaireKit/Card.h>

// Xcode compiles each .xib into a .nib; gnustep-make installs the .xib as is.
#ifdef GNUSTEP
#define NIB_TYPE @"xib"
#else
#define NIB_TYPE @"nib"
#endif


#ifdef GNUSTEP
/* A game's nibs name their pictures (e.g. image="Klondike"). macOS looks
   those up in the game's bundle, but GNUstep's xib loader only searches
   the app, so register the bundle's pictures under their names first. */
static void registerBundleImages(NSBundle* aBundle)
{
    NSEnumerator*	e = [[aBundle pathsForResourcesOfType:@"tiff"
				inDirectory:nil] objectEnumerator];
    NSString*		imagePath;

    while ((imagePath = [e nextObject]) != nil)
    {
        NSString* imageName = [[imagePath lastPathComponent]
				stringByDeletingPathExtension];

        if ([NSImage imageNamed:imageName] == nil)
        {
            NSImage* image = [[NSImage alloc] initWithContentsOfFile:imagePath];

            [image setName:imageName];	// the name keeps the image alive
        }
    }
}

/* GNUstep's loader for the newer xib format leaves out a text view's
   <attributedString>, so a rules window saved in that format comes up with
   an empty text view. Rebuild the text from the xib's <fragment> elements:
   their text, font and paragraph alignment. */

static NSTextView* findEmptyTextView(NSView* aView)
{
    NSEnumerator*	e;
    NSView*		subview;

    if ([aView isKindOfClass:[NSTextView class]])
        return [[(NSTextView*)aView string] length] == 0 ? (NSTextView*)aView : nil;

    e = [[aView subviews] objectEnumerator];
    while ((subview = [e nextObject]) != nil)
    {
        NSTextView* found = findEmptyTextView(subview);

        if (found)
            return found;
    }
    return nil;
}

static NSString* decodeXibBase64(NSString* encoded)
{
    // Interface Builder wraps the base64 over lines and drops the padding.
    NSMutableString*	clean = [NSMutableString string];
    NSData*		data;
    NSUInteger		i;

    for (i = 0; i < [encoded length]; i++)
    {
        unichar c = [encoded characterAtIndex:i];

        if (![[NSCharacterSet whitespaceAndNewlineCharacterSet] characterIsMember:c])
            [clean appendFormat:@"%C", c];
    }
    while ([clean length] % 4)
        [clean appendString:@"="];

    data = [[[NSData alloc] initWithBase64EncodedString:clean options:0] autorelease];
    return data ? [[[NSString alloc] initWithData:data
        encoding:NSUTF8StringEncoding] autorelease] : @"";
}

static NSFont* fontForXibElement(NSXMLElement* fontElement)
{
    NSString*	name = [[fontElement attributeForName:@"name"] stringValue];
    CGFloat	size = [[[fontElement attributeForName:@"size"] stringValue] doubleValue];
    NSFont*	font;

    if (size <= 0.0)
        size = [NSFont systemFontSize];
    if (name && (font = [NSFont fontWithName:name size:size]))
        return font;

    // The Mac fonts named in the xib may not exist here; keep their style.
    font = [NSFont userFontOfSize:size];
    if ([name rangeOfString:@"Bold"].location != NSNotFound)
        font = [[NSFontManager sharedFontManager] convertFont:font toHaveTrait:NSBoldFontMask];
    if ([name rangeOfString:@"Italic"].location != NSNotFound ||
        [name rangeOfString:@"Oblique"].location != NSNotFound)
        font = [[NSFontManager sharedFontManager] convertFont:font toHaveTrait:NSItalicFontMask];
    return font;
}

static NSAttributedString* textFromXib(NSString* xibPath)
{
    NSData*			data = [NSData dataWithContentsOfFile:xibPath];
    NSXMLDocument*		doc;
    NSMutableAttributedString*	text = [[[NSMutableAttributedString alloc] init] autorelease];
    NSEnumerator*		e;
    NSXMLElement*		fragment;

    if (data == nil)
        return text;
    doc = [[[NSXMLDocument alloc] initWithData:data options:0 error:NULL] autorelease];
    e = [[doc nodesForXPath:@"//textView/attributedString/fragment" error:NULL]
        objectEnumerator];
    while ((fragment = [e nextObject]) != nil)
    {
        NSString*		content = [[fragment attributeForName:@"content"] stringValue];
        NSMutableDictionary*	attributes = [NSMutableDictionary dictionary];
        NSArray*		nodes;

        if (content == nil)
        {
            NSXMLElement* stringElement = [[fragment elementsForName:@"string"] lastObject];

            content = [stringElement stringValue];
            if ([[[stringElement attributeForName:@"base64-UTF8"] stringValue]
                isEqualToString:@"YES"])
                content = decodeXibBase64(content);
        }
        if (content == nil)
            continue;

        nodes = [fragment nodesForXPath:@"attributes/font" error:NULL];
        if ([nodes count])
            [attributes setObject:fontForXibElement([nodes objectAtIndex:0])
                forKey:NSFontAttributeName];

        nodes = [fragment nodesForXPath:@"attributes/paragraphStyle" error:NULL];
        if ([nodes count] && [[[[nodes objectAtIndex:0] attributeForName:@"alignment"]
            stringValue] isEqualToString:@"center"])
        {
            NSMutableParagraphStyle* style =
                [[[NSParagraphStyle defaultParagraphStyle] mutableCopy] autorelease];

            [style setAlignment:NSCenterTextAlignment];
            [attributes setObject:style forKey:NSParagraphStyleAttributeName];
        }

        [text appendAttributedString:[[[NSAttributedString alloc]
            initWithString:content attributes:attributes] autorelease]];
    }
    return text;
}

static void fillEmptyRulesText(NSWindow* window, NSString* xibPath)
{
    NSTextView* textView = findEmptyTextView([window contentView]);

    if (textView)
        [[textView textStorage] setAttributedString:textFromXib(xibPath)];
}
#endif

//static id _SolEngine;
#if 0
id SolEngine(void)
/*
 * called by game modules to get access to game engine
 */
{
    return nil; //_SolEngine;
}


void setSolEngine(id engine)
{
//    _SolEngine = engine;
}


id SolGameController(void)
/*
 * shortcut to current game controller
 */
{
    return [_SolEngine gameController];
}
#endif

@implementation GameModule

/*"
	GameModule is an abstract superclass providing a generic framework for 
	#{.solitaire} game modules.  It contains a number of methods which can be 
	overridden to provide game-specific behavior.

	The methods #startGame:, #restartGame:, and #checkForWin: should always be 
	overridden.
"*/


- initFromBundle:(NSBundle*)aBundle withName:(NSString*)name
/*"
	Designated initializer for the GameModule class.  If this method is 
	overridden in a subclass, always pass message back to this class via super.
"*/
{
    NSString* path;

    [super init];

    bundle = aBundle;
    gameName = [name copy];

#ifdef GNUSTEP
    registerBundleImages(bundle);
#endif
    if ((path = [bundle pathForResource:@"Engine" ofType:NIB_TYPE]))
    {
		[NSBundle loadNibFile:path externalNameTable:
			[NSDictionary dictionaryWithObjectsAndKeys:self, 
			@"NSOwner", nil] withZone:[self zone]];
    }
    [prefs setGameName:gameName];
    
    return self;
}


- (NSView*) inspector:sender
/*"
	Returns the module's inspector view.
"*/
{
    return inspector;
}


- (void) inspectorWillBeRemoved
/*"	
	Sent just before the module's inspector is removed; i.e. before switching 
	to a new game. The default implementation does nothing.
"*/
{
     
}


- (void) inspectorInstalled
/*"
	Sent immediately after this module's inspector view has been installed in
	the Game Selection Panel.  Override as needed. The default implementation
	does nothing.
"*/
{
     
}


- (void) showRules:(id)sender
/*"
	Displays the rules panel.
"*/
{
    if (!rulesWindow)
    {
        NSString* path;
	
	if ((path = [bundle pathForResource:@"Rules" ofType:NIB_TYPE]))
	{
	    [NSBundle loadNibFile:path externalNameTable:
	    	[NSDictionary dictionaryWithObjectsAndKeys:self, 
		@"NSOwner", nil] withZone:[self zone]];
#ifdef GNUSTEP
	    fillEmptyRulesText(rulesWindow, path);
#endif
	}
	path = [NSString stringWithFormat:@"%@Rules",gameName];
	[rulesWindow setFrameAutosaveName:path];
    }
    [rulesWindow makeKeyAndOrderFront:sender]; 
}


- (void) startGame:(id)sender
/*"
	Start a new game; i.e. shuffle the deck and deal.  If overridden, always 
	send the message back to the GameModule class via super.
"*/
{
    [self commonGameSetup]; 
}


- (void) restartGame:(id)sender
/*"
	Sent when user selects "Restart Game" option.  The game should start over, 	
	without shuffling the deck.  If overridden, always send the message back to 
	the GameModule class via super.
"*/
{
    [self commonGameSetup]; 
}


- (void) endGame:(id)sender
/*"
	Sent when the game engine is about to switch to a different game.  Default 
	implementation hides the game window and rules window.
"*/
{
    if (gameWindow) [gameWindow performClose:self];
    if (rulesWindow) [rulesWindow performClose:self]; 
}


- (void) win
/*"
	Called when the game has been won.  By default, invokes the generic "win" 
	routine.  Override to create custom "game won" behaviour.
"*/
{
// This is currently declared in a category in the Solitaire app, though it 
// probably doesn't need to be since I moved SolEngine to the framework.
//    [SolEngine() win]; 
}


- (void) lose
/*"
	Called when the game has been lost.  Override to create new "lost" 
	behaviour.  Most games will not bother to detect losing situations.
"*/
{
     
}


- (void) checkForWin
/*"
	Determine if the game has been won.  Always override (unless your game is 
	impossible to win). If you determine that the game has been won, then
	call [self win].
"*/
{
    
}


- (BOOL) windowShouldClose:(id)sender
/*"
	If the closing window is the game window we set our outlet to
	nil and set it's delegate to nil too.
"*/
{
    if (sender == gameWindow)
    {
        gameWindow = nil;
        [sender setDelegate:nil];
    }
    return YES;
}


- (NSString*) nibPathForCardSize:(CardSize)aCardSize realSize:(CardSize *)realSize
/*"
	Attempt to find the NIB containing the indicated CardSize.  If not
	found, try to find *any* game NIB.  Returns the actual size found in
	'realSize'.
"*/
{
    NSString *path;
    NSString *nibname;
    *realSize = aCardSize;
    
    if (aCardSize == CS_SMALL)
	nibname = @"SmallGame";
    else
	nibname = @"LargeGame";

    if ((path = [bundle pathForResource:nibname ofType:NIB_TYPE]) == nil)
    {
        if (aCardSize == CS_SMALL)
	{
	    nibname = @"LargeGame";
	    *realSize = CS_LARGE;
	}
	else
	{
	    nibname = @"SmallGame";
	    *realSize = CS_SMALL;
	}
	
	if ((path = [bundle pathForResource:nibname ofType:NIB_TYPE]) == nil)
        {
	    NSRunAlertPanel(gameName,LOCALIZED_NONIB_MSG, @"", 
		nil, nil);
	    return nil;
	}
    }
    return path;
}


- (void) loadGameWindow:(NSString*)path ofSize:(CardSize)size
/*"
	Load the specified NIB file containing the game window.
"*/
{
    [NSBundle loadNibFile:path externalNameTable:
	[NSDictionary dictionaryWithObjectsAndKeys:self, @"NSOwner", nil] 
	withZone:[self zone]];

    frameName = [[NSString alloc] initWithFormat:@"%@%@Window",	gameName,                ((size == CS_SMALL) ? @"Small" : @"Large")];
    [gameWindow setFrameAutosaveName:frameName]; 
}


- (void) commonGameSetup
/*"
	HELPER METHOD. DO NOT OVERRIDE. We load the correct game nib after
	rescanning our generic preferences.
"*/
{
// This is currently declared in a categpry in the Soltiare app.
#if 0
    int depth;
    CardSize lastCardSize = cardSize;
    
    // if game only supports one size of card, don't bother trying to
    // load the missing size
    if (!ignoreSizePref)
        cardSize = [SolEngine() cardSize];

    // generic information used in all games
    desktopColor = [SolEngine() backgroundColor];
    cardBack = [SolEngine() cardBack];

    // load the preferred card size
    if ((cardSize != lastCardSize) || !gameWindow)
    {
        NSString* path = nil;
        CardSize realSize;

        if ((path = [self nibPathForCardSize:cardSize realSize:&realSize]) == nil)
          {
            NSRunAlertPanel(gameName,LOCALIZED_NIBGONE_MSG,
                            @"", nil, nil);
            return;
          }

        if (realSize != cardSize)
          {
            cardSize = realSize;
            ignoreSizePref = YES;
          }
        if (cardSize != lastCardSize || !gameWindow)
          {
            if (gameWindow) [gameWindow performClose:self];

            [self loadGameWindow:path ofSize:cardSize];
          }
    }  

    // Cards need to know what background to use
    if (cardSize == CS_SMALL){
    	if(cardBack == CS_CUSTOM)
	    [[SmallCard class] setCardBackImage:
		[SolEngine() imageForSize:cardSize]];
	else
            [[SmallCard class] setCardBack:cardBack];
    }
    else{
    	if(cardBack == CS_CUSTOM)
	    [[Card class] setCardBackImage:
		[SolEngine() imageForSize:cardSize]];
	else
            [[Card class] setCardBack:cardBack];
    }

    // Support added for a color background if using a 
    // color or 8-bit gray machine
    if ((depth = [gameWindow depthLimit]) == 0)
    {
        depth = [NSWindow defaultDepthLimit];
    }
    if (depth != NSBestDepth(NSCalibratedWhiteColorSpace, 2, 2, YES, NULL))
    {
        if (depth == NSBestDepth(NSCalibratedWhiteColorSpace, 8, 8, YES, NULL))
        {
            float grayLevel;
            [[desktopColor colorUsingColorSpaceName:NSCalibratedWhiteColorSpace] getWhite:&grayLevel alpha:NULL];
            [gameWindow setBackgroundColor:[NSColor colorWithCalibratedWhite:grayLevel alpha:1.0]];
        }
        else
        {
            [gameWindow setBackgroundColor:desktopColor];
        }
    }
#endif
}

@end

