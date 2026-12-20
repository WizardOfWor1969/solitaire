/* indent:4  tabsize:8  font:fixed-width */

#import "Preferences.h"
#import <SolitaireKit/SmallCard.h>
#import <SolitaireKit/Card.h>
#import <sys/wait.h>

// Sizes of the custom card back, matching the built-in Back.tiff/sBack.tiff.
static const NSSize largeBackSize = {91.0, 153.0};
static const NSSize smallBackSize = {67.0, 114.0};

// The chosen picture is copied here, so moving or deleting the original
// does not lose it.
#define CUSTOM_BACK_NAME @"CustomCardBack"

@interface Preferences ()
- (BOOL) loadCustomImage:(NSString*)path;
- (NSString*) storeCustomImage:(NSString*)path;
- (void) updateCustomCell;
@end

@implementation Preferences

static NSString* customBackDirectory(void)
{
    NSArray* dirs = NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory,
        NSUserDomainMask, YES);

    if ([dirs count] == 0)
        return nil;
    return [[dirs objectAtIndex:0] stringByAppendingPathComponent:@"Solitaire"];
}

static NSArray* readableImageTypes(void)
{
#ifdef GNUSTEP
    return [NSImage imageFileTypes];
#else
    return [NSImage imageTypes];	// UTIs; NSOpenPanel accepts these
#endif
}

static BOOL isImageFile(NSString* path)
{
    NSString* extension = [[path pathExtension] lowercaseString];
#ifdef GNUSTEP
    return [[NSImage imageFileTypes] containsObject:extension];
#else
    NSString* type = [[NSWorkspace sharedWorkspace] typeOfFile:path error:NULL];
    NSEnumerator* e = [[NSImage imageTypes] objectEnumerator];
    NSString* imageType;

    while (type && (imageType = [e nextObject]))
        if ([[NSWorkspace sharedWorkspace] type:type conformsToType:imageType])
            return YES;
    return [extension length] && [[NSImage imageFileTypes] containsObject:extension];
#endif
}

/* Draw source into a new card back of the given size. The picture is
   scaled to cover the whole back and cropped to fit, rather than
   stretched out of shape. */
static NSImage* cardBackFromImage(NSImage* source, NSSize size)
{
    NSSize	sourceSize = [source size];
    CGFloat	scale = MAX(size.width / sourceSize.width, size.height / sourceSize.height);
    NSRect	fromRect, toRect = {{0, 0}, {size.width, size.height}};
    NSImage*	back = [[[NSImage alloc] initWithSize:size] autorelease];

    fromRect.size.width = size.width / scale;
    fromRect.size.height = size.height / scale;
    fromRect.origin.x = (sourceSize.width - fromRect.size.width) / 2.0;
    fromRect.origin.y = (sourceSize.height - fromRect.size.height) / 2.0;

#ifdef GNUSTEP
    {
        // An image drawn with lockFocus keeps its pixels in a cached rep,
        // which GNUstep drops when the image is copied (as Card does with
        // its back), leaving the cards blank. Keep a plain bitmap instead.
        NSImage*		canvas = [[[NSImage alloc] initWithSize:size] autorelease];
        NSBitmapImageRep*	rep;

        [canvas lockFocus];
        [[NSGraphicsContext currentContext] setImageInterpolation:NSImageInterpolationHigh];
        [source drawInRect:toRect fromRect:fromRect operation:NSCompositeCopy fraction:1.0];
        rep = [[[NSBitmapImageRep alloc] initWithFocusedViewRect:toRect] autorelease];
        [canvas unlockFocus];
        [back addRepresentation:rep];
    }
#else
    {
        // Twice the pixels, so the back stays sharp on Retina screens.
        NSBitmapImageRep* rep = [[[NSBitmapImageRep alloc]
            initWithBitmapDataPlanes:NULL
            pixelsWide:(NSInteger)(size.width * 2) pixelsHigh:(NSInteger)(size.height * 2)
            bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO
            colorSpaceName:NSCalibratedRGBColorSpace bytesPerRow:0 bitsPerPixel:0]
            autorelease];
        NSGraphicsContext* context;

        [rep setSize:size];	// before making the context, which takes its scale from this
        context = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
        [NSGraphicsContext saveGraphicsState];
        [NSGraphicsContext setCurrentContext:context];
        [context setImageInterpolation:NSImageInterpolationHigh];
        [source drawInRect:toRect fromRect:fromRect operation:NSCompositeCopy fraction:1.0];
        [NSGraphicsContext restoreGraphicsState];
        [back addRepresentation:rep];
    }
#endif
    return back;
}

static NSString* convertColorToString(NSColor * aColor)
{
    CGFloat r,g,b;	// getRed:green:blue:alpha: writes CGFloats (double on 64-bit)

    [[aColor colorUsingColorSpaceName:NSCalibratedRGBColorSpace] getRed:&r 
	green:&g blue:&b alpha:NULL];

    return [NSString stringWithFormat:@"%6.4f %6.4f %6.4f", r, g, b];
}

static NSColor * convertStringToColor(NSString *aString)
{
    float r, g, b;

    r = g = b = 0;

    if (aString != nil) {
        NSScanner* scanner = [NSScanner scannerWithString:aString];

        [scanner scanFloat:&r];
        [scanner scanFloat:&g];
        [scanner scanFloat:&b];
    }
  
    return [NSColor colorWithCalibratedRed:r green:g blue:b alpha:1.0];
}


- init
{
    BOOL statusPanelUp=NO;
    NSUserDefaults* userDefaults = [NSUserDefaults	standardUserDefaults];
    NSDictionary* defaultsDictionary;
    NSArray* values;
    NSArray* keys;

    // Large cards by default: small ones are too small on modern high-resolution displays.
    values = [NSArray arrayWithObjects:@"0.0 0.2 0.1333", [NSString stringWithFormat:@"%d", CS_LARGE], @"0", @"1", @"", nil];
    keys = [NSArray arrayWithObjects:@"backgroundColor", @"cardSize", @"cardBack", @"preDrawCards", @"imageFileName", nil];
    defaultsDictionary = [NSDictionary dictionaryWithObjects:values forKeys:keys];

    [userDefaults registerDefaults:defaultsDictionary];

    backgroundColor = convertStringToColor([userDefaults objectForKey:@"backgroundColor"]);
    [backgroundColor retain];
    cardSize = [userDefaults integerForKey:@"cardSize"];
    cardBack = [userDefaults integerForKey:@"cardBack"];
    preDrawCards = [userDefaults integerForKey:@"preDrawCards"];

    [self showPreferences:self];

    if ([[userDefaults stringForKey:@"imageFileName"] length]) {
    	imageFileName = [[userDefaults stringForKey:@"imageFileName"] retain];
        if (![self loadCustomImage:imageFileName]) {
            // The picture has gone; quietly fall back to the standard back.
            NSLog(@"Custom card back %@ could not be read", imageFileName);
            [imageFileName release];
            imageFileName = nil;
            [userDefaults setObject:@"" forKey:@"imageFileName"];
            if (cardBack == CS_CUSTOM) {
                [cardBackMatrix selectCellWithTag:CS_DEFAULT];
                [self saveCardBack:self];
            }
        }
    }
    else if (cardBack == CS_CUSTOM) {
        [cardBackMatrix selectCellWithTag:CS_DEFAULT];
        [self saveCardBack:self];
    }
    
    if(preDrawCards){
        statusPanelUp = YES;
    	[messageField setStringValue:@"Pre-Drawing Cards..."];
    	[statusPanel makeKeyAndOrderFront:nil];
        wait(0);

    	if(cardSize == CS_SMALL)
            [[SmallCard class] drawCardImages];	
        else
       	    [[Card class] drawCardImages];
    }

    if(statusPanelUp) [statusPanel close];
    return self;
}


- (void) defaults:sender
{
    [backgroundColorWell setColor:[NSColor colorWithCalibratedRed:0.0
       	green:51.0/255.0 blue:34.0/255.0 alpha:1.0]];
    [cardSizeMatrix selectCellWithTag:CS_LARGE];
    [cardBackMatrix selectCellWithTag:CS_DEFAULT];
    [self saveColor:self];
    [self saveCardSize:self];
    [self saveCardBack:self]; 
}


- (void) saveColor:sender
{
    NSString *buffer;
    
    backgroundColor = [backgroundColorWell color];

    buffer = convertColorToString(backgroundColor);
    [[NSUserDefaults standardUserDefaults] setObject:buffer 
	forKey:@"backgroundColor"]; 
}


- (void) saveCardSize:sender
{
    NSString *buffer;

    cardSize = [cardSizeMatrix selectedTag];
    buffer = [NSString stringWithFormat:@"%d", cardSize];
    [[NSUserDefaults standardUserDefaults] setObject:buffer 
	forKey:@"cardSize"];
    
    if(preDrawCards){
    	if(cardSize == CS_SMALL)
	    [[SmallCard class] drawCardImages];	
	else
       	    [[Card class] drawCardImages];
    } 
}


- (void) saveCardBack:sender
{
    NSString *buffer;
    CardBack chosen = (CardBack)[cardBackMatrix selectedTag];

    // Custom Image asks for a picture when there isn't one yet, and
    // clicking it again once it is chosen picks a different picture.
    if (sender != self && chosen == CS_CUSTOM &&
        (sCardBackImage == nil || cardBack == CS_CUSTOM))
    {
        [cardBackMatrix selectCellWithTag:cardBack];	// until one is chosen
        [self chooseCustomImage:sender];
        return;
    }

    cardBack = chosen;
    buffer = [NSString stringWithFormat:@"%d", cardBack];
    [[NSUserDefaults standardUserDefaults] setObject:buffer 
	forKey:@"cardBack"]; 
}


- (void) savePreDrawState:sender
{
    NSString *buffer;
    
    preDrawCards = [preDrawSwitch state];
    buffer = [NSString stringWithFormat:@"%d", preDrawCards];
    [[NSUserDefaults standardUserDefaults] setObject:buffer 
	forKey:@"preDrawCards"];

    if(preDrawCards){
    	if(cardSize == CS_SMALL)
	    [[SmallCard class] drawCardImages];	
	else
       	    [[Card class] drawCardImages];
    }
    else{
    	[[Card class] freeCardImages];
	[[SmallCard class] freeCardImages];
    } 
}


/* Make the large and small card backs from the picture at path. */
- (BOOL) loadCustomImage:(NSString*)path
{
    NSImage* source = [[[NSImage alloc] initWithContentsOfFile:path] autorelease];

    if (source == nil || [source size].width <= 0 || [source size].height <= 0)
        return NO;

    [cardBackImage release];
    [sCardBackImage release];
    cardBackImage = [cardBackFromImage(source, largeBackSize) retain];
    sCardBackImage = [cardBackFromImage(source, smallBackSize) retain];
    [self updateCustomCell];
    return YES;
}


/* Copy the picture to Application Support, replacing any earlier one.
   Returns the copy's path, or the original's if it can't be copied. */
- (NSString*) storeCustomImage:(NSString*)path
{
    NSFileManager*	fileManager = [NSFileManager defaultManager];
    NSString*		dir = customBackDirectory();
    NSString*		extension = [[path pathExtension] lowercaseString];
    NSString*		dest;
    NSEnumerator*	e;
    NSString*		file;

    if (dir == nil || ![fileManager createDirectoryAtPath:dir
        withIntermediateDirectories:YES attributes:nil error:NULL])
        return path;

    dest = [dir stringByAppendingPathComponent:[extension length] ?
        [CUSTOM_BACK_NAME stringByAppendingPathExtension:extension] : CUSTOM_BACK_NAME];
    if ([[path stringByStandardizingPath] isEqualToString:dest])
        return path;	// already the stored copy

    e = [[fileManager contentsOfDirectoryAtPath:dir error:NULL] objectEnumerator];
    while ((file = [e nextObject]))
        if ([[file stringByDeletingPathExtension] isEqualToString:CUSTOM_BACK_NAME])
            [fileManager removeItemAtPath:[dir stringByAppendingPathComponent:file] error:NULL];

    return [fileManager copyItemAtPath:path toPath:dest error:NULL] ? dest : path;
}


/* Use the picture at path as the custom card back, and select it. */
- (BOOL) useCustomImageFile:(NSString*)path
{
    if (![self loadCustomImage:path])
    {
        NSRunAlertPanel(@"Custom Image",
            @"Solitaire can't read %@ as a picture. Try a PNG, JPEG or TIFF file.",
            @"OK", nil, nil, [path lastPathComponent]);
        return NO;
    }

    path = [self storeCustomImage:path];
    [imageFileName autorelease];
    imageFileName = [path copy];
    [[NSUserDefaults standardUserDefaults] setObject:imageFileName forKey:@"imageFileName"];

    [cardBackMatrix selectCellWithTag:CS_CUSTOM];
    [self saveCardBack:self];
    return YES;
}


- (void) chooseCustomImage:sender
{
    NSOpenPanel* panel = [NSOpenPanel openPanel];

    [panel setTitle:@"Choose a Card Back Picture"];
    [panel setPrompt:@"Choose"];
    [panel setCanChooseDirectories:NO];
    [panel setAllowsMultipleSelection:NO];
    [panel setAllowedFileTypes:readableImageTypes()];

#ifdef GNUSTEP
    if ([panel runModal] == NSOKButton)
#else
    if ([panel runModal] == NSModalResponseOK)
#endif
        [self useCustomImageFile:[[[panel URLs] objectAtIndex:0] path]];
}


/* The Custom Image cell: a button like the other card backs, showing the
   picture once there is one. */
- (void) updateCustomCell
{
    NSButtonCell* cell = [cardBackMatrix cellWithTag:CS_CUSTOM];

    if (cell == nil)
        return;		// Preferences panel not loaded yet

    [cell setEnabled:YES];
    if (sCardBackImage)
    {
        [cell setImage:sCardBackImage];
        [cell setImagePosition:NSImageOnly];
    }
    else
    {
        [cell setImage:nil];
        [cell setTitle:@"Custom\nImage\u2026"];
        [cell setImagePosition:NSNoImage];
    }
#ifndef GNUSTEP
    [cardBackMatrix setToolTip:sCardBackImage ?
        @"Your picture. Click again to choose a different one, or drag a picture onto this window."
        : @"Choose a picture for the card backs, or drag one onto this window."
        forCell:cell];
#endif
}


- (void) showPreferences:sender
{
    if (!preferencesPanel)
    {
        int depth;
    	NSArray *types = [NSArray arrayWithObject:NSFilenamesPboardType];
	
/*
    NSString *path = [[NSBundle bundleForClass:[self class]] 
	pathForResource:@"Preferences.nib" ofType:@"nib"];
    [NSBundle loadNibFile:path externalNameTable:[NSDictionary 
	dictionaryWithObjectsAndKeys:self, @"NSOwner", nil] 
	withZone:[self zone]];
*/

	[NSBundle loadNibNamed:@"Preferences" owner:self];

	// The small card-back images live in SolitaireKit.framework, not
	// in the app, so the nib's by-name image lookups can't find them.
	{
	    NSBundle *kit = [NSBundle bundleForClass:[Card class]];
	    NSString *names[] = { @"sBack", @"sTradBack", @"sShip" };
	    int tag;
	    for (tag = 0; tag < 3; tag++)
	    {
#ifdef GNUSTEP
		// -[NSBundle imageForResource:] is newer than this GNUstep.
		NSString *imagePath = [kit pathForImageResource:names[tag]];
		NSImage *image = imagePath ? [[[NSImage alloc]
		    initWithContentsOfFile:imagePath] autorelease] : nil;
#else
		NSImage *image = [kit imageForResource:names[tag]];
#endif
		if (image)
		    [[cardBackMatrix cellWithTag:tag] setImage:image];
	    }
	}

    [preferencesPanel setFrameAutosaveName:@"PrefPanel"];
	[preferencesPanel registerForDraggedTypes:types];
	[backgroundColorWell setColor:backgroundColor];
	[cardSizeMatrix selectCellWithTag:cardSize];
	[cardBackMatrix selectCellWithTag:cardBack];
	[preDrawSwitch setState:preDrawCards];
	
	if ((depth = [preferencesPanel depthLimit]) == 0)
	    depth = [NSWindow defaultDepthLimit];
	    
	if (depth == 
		NSBestDepth(NSCalibratedWhiteColorSpace, 2, 2, YES, NULL))
	    [backgroundColorWell setEnabled:NO];
	else
	    [backgroundColorWell setEnabled:YES];
    
	{
	    NSButtonCell* oldCell = [cardBackMatrix cellWithTag:CS_CUSTOM];
	    NSButtonCell* newCell = [[[cardBackMatrix cellWithTag:CS_DEFAULT] copy] autorelease];
	    NSInteger row, column;

	    if (oldCell && [cardBackMatrix getRow:&row column:&column ofCell:oldCell])
	    {
		[newCell setTag:CS_CUSTOM];
		[newCell setState:NSOffState];
		[newCell setFont:[oldCell font]];
		[cardBackMatrix putCell:newCell atRow:row column:column];
		[cardBackMatrix selectCellWithTag:cardBack];
	    }
	    [self updateCustomCell];
	}
    }
    
    if(sender != self) [preferencesPanel makeKeyAndOrderFront:nil]; 
}


- (CardSize) cardSize
{
    return cardSize;
}


- (CardBack) cardBack
{
    return cardBack;
}


- (NSColor *) backgroundColor
{
    return backgroundColor;
}


- (NSImage*) imageForSize:(CardSize)aSize
{
    if(aSize == CS_SMALL)
    	return sCardBackImage;
    	
    return cardBackImage;
}


/* Dragging a picture onto the Preferences window uses it as the custom
   card back. */

static NSString* imageFileOnPasteboard(NSPasteboard* pboard)
{
    NSEnumerator* e;
    NSString* path;

    if (![[pboard types] containsObject:NSFilenamesPboardType])
        return nil;
    e = [[pboard propertyListForType:NSFilenamesPboardType] objectEnumerator];
    while ((path = [e nextObject]))
        if (isImageFile(path))
            return path;
    return nil;
}


- (NSDragOperation) draggingEntered:(id <NSDraggingInfo>)sender
{
    return [self draggingUpdated:sender];
}


- (NSDragOperation) draggingUpdated:(id <NSDraggingInfo>)sender
{
    return imageFileOnPasteboard([sender draggingPasteboard]) ?
        NSDragOperationCopy : NSDragOperationNone;
}


- (BOOL) performDragOperation:(id <NSDraggingInfo>)sender
{
    NSString* path = imageFileOnPasteboard([sender draggingPasteboard]);

    if (path == nil)
        return NO;
    [NSApp activateIgnoringOtherApps:YES];
    // Load it once the drag is over, so an error alert doesn't hold up Finder.
    [self performSelector:@selector(useCustomImageFile:) withObject:path afterDelay:0.0];
    return YES;
}

@end

