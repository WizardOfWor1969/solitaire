/* indent:4  tabsize:8  font:fixed-width */

/*---------------------------------------------------------------------------
|
|    KlondikeSolver
|
|----------------------------------------------------------------------------
|
|    Decides whether a Klondike position can still be won, knowing every
|    card (face-down cards and the stock order included), and if so returns
|    a winning sequence of moves. Plain C so it can run off the main thread
|    and be tested outside the app.
|
|    The rules mirror this Klondike: columns build down in alternating
|    colours, only Kings go into empty columns, foundations build up by suit
|    from the Ace, nothing comes back off a foundation, the stock deals 1 or
|    3 cards at a time, and the waste can be turned back over without limit.
|    A face-down card left on top of a column is turned over automatically.
|
\----------------------------------------------------------------------------*/

#ifndef KLONDIKE_SOLVER_H
#define KLONDIKE_SOLVER_H

#define KS_MAXCOL	20	/* 6 face-down + 13 face-up, plus one spare */
#define KS_MAXPATH	2000	/* longest winning line we keep */

/* Card codes are suit * 13 + value, using SolitaireKit's order:
   suits clubs, spades, diamonds, hearts (clubs and spades are black);
   values Ace = 0 ... King = 12. */

typedef struct
{
    unsigned char col[7][KS_MAXCOL];	/* bottom card first */
    unsigned char colLen[7];
    unsigned char colDown[7];		/* face-down cards at the bottom */
    unsigned char found[4];		/* cards on each suit's foundation */
    unsigned char stock[24];		/* top card last */
    unsigned char nStock;
    unsigned char waste[24];		/* top card last */
    unsigned char nWaste;
} KSState;

typedef enum
{
    KS_COL_TO_FOUND,	/* from = column */
    KS_WASTE_TO_FOUND,
    KS_WASTE_TO_COL,	/* to = column */
    KS_COL_TO_COL,	/* from, to = columns; count = cards moved */
    KS_DRAW,		/* deal 1 or 3 cards from the stock to the waste */
    KS_REDEAL		/* turn the waste back over into the stock */
} KSMoveKind;

typedef struct
{
    unsigned char kind, from, to, count;
} KSMove;

typedef enum
{
    KS_WIN,		/* path holds a winning line */
    KS_LOST,		/* every possibility tried: it can't be won */
    KS_UNKNOWN		/* gave up (time, memory or depth limit) */
} KSResult;

/* Solve from start with the given draw count (1 or 3), within about
   `seconds`. On KS_WIN, path[0..*pathLen-1] is the winning line; path
   must have room for KS_MAXPATH moves. Needs a deep stack (a few MB). */
KSResult KSSolve(const KSState* start, int drawCount, double seconds,
                 KSMove* path, int* pathLen);

/* Apply one move (assumed legal), turning over any newly exposed card. */
void KSApplyMove(KSState* s, int drawCount, KSMove m);

/* Replay a path from start, checking each move is legal; returns 1 if it
   ends with all 52 cards on the foundations. */
int KSVerifyPath(const KSState* start, int drawCount, const KSMove* path, int n);

#endif
