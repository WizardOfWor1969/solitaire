/* indent:4  tabsize:8  font:fixed-width */

/*----------------------------------------------------------------------------
|-----------------------------------------------------------------------------
|
|    GamePref : NSObject
|
|-----------------------------------------------------------------------------
\----------------------------------------------------------------------------*/


#import <AppKit/AppKit.h>
#import <SolitaireKit/CardSet.h>


@interface GamePref:NSObject
{
    NSString *gameName;
}

- (void) setGameName:(NSString*)name;
- (void) registerPrefs;

@end
