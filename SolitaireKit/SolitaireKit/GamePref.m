/* indent:4  tabsize:8  font:fixed-width */

#import "GamePref.h"

@implementation GamePref


/*---------------------------------------------------------------------------
|
|    - setGameName:(NSString *)name
|
|----------------------------------------------------------------------------
|
|    Set the name used to register preferences.
|			
\---------------------------------------------------------------------------*/

- (void) setGameName:(NSString*)name
{
    [gameName autorelease];
    gameName = [[NSString alloc] initWithFormat:@"Solitaire%@", name];

    [self registerPrefs]; 
}

/*---------------------------------------------------------------------------
|
|    - registerPrefs
|
|----------------------------------------------------------------------------
|
|    Register the preferences for this game.  Override this if the game
|    has preferences to register.
|			
\---------------------------------------------------------------------------*/

- (void) registerPrefs
{
     
}

@end

