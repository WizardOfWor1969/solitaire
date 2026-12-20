/* indent:4  tabsize:8  font:fixed-width */

#include "KlondikeSolver.h"

#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#define SUIT(c)		((c) / 13)
#define RANK(c)		((c) % 13)
#define RED(c)		(SUIT(c) >= 2)
#define KING		12

#define MAXMOVES	400		/* per position: column moves + stock plays */
#define MAXDEPTH	(KS_MAXPATH - 64)
#define TABLE_BITS	22		/* 4M positions, 32 MB */


/*---------------------------------------------------------------------------
|    Moves
\---------------------------------------------------------------------------*/

static void flipTop(KSState* s, int c)
{
    if (s->colDown[c] > 0 && s->colLen[c] == s->colDown[c])
        s->colDown[c]--;
}

void KSApplyMove(KSState* s, int drawCount, KSMove m)
{
    int i, n;

    switch (m.kind)
    {
    case KS_COL_TO_FOUND:
        s->found[SUIT(s->col[m.from][--s->colLen[m.from]])]++;
        flipTop(s, m.from);
        break;
    case KS_WASTE_TO_FOUND:
        s->found[SUIT(s->waste[--s->nWaste])]++;
        break;
    case KS_WASTE_TO_COL:
        s->col[m.to][s->colLen[m.to]++] = s->waste[--s->nWaste];
        break;
    case KS_COL_TO_COL:
        memcpy(&s->col[m.to][s->colLen[m.to]],
               &s->col[m.from][s->colLen[m.from] - m.count], m.count);
        s->colLen[m.to] += m.count;
        s->colLen[m.from] -= m.count;
        flipTop(s, m.from);
        break;
    case KS_DRAW:
        n = drawCount < s->nStock ? drawCount : s->nStock;
        for (i = 0; i < n; i++)
            s->waste[s->nWaste++] = s->stock[--s->nStock];
        break;
    case KS_REDEAL:
        while (s->nWaste)
            s->stock[s->nStock++] = s->waste[--s->nWaste];
        break;
    }
}

static int canFound(const KSState* s, int card)
{
    return s->found[SUIT(card)] == RANK(card);
}

static int canCol(const KSState* s, int card, int c)
{
    int top;

    if (s->colLen[c] == 0)
        return RANK(card) == KING;
    if (s->colLen[c] == s->colDown[c])
        return 0;			/* top is face-down */
    top = s->col[c][s->colLen[c] - 1];
    return RED(top) != RED(card) && RANK(top) == RANK(card) + 1;
}

/* A card is safe to play to its foundation once both foundations of the
   other colour hold every card below it: nothing could ever be built on
   it again, so keeping it in play can't help. Aces and twos always are. */
static int isSafe(const KSState* s, int card)
{
    int r = RANK(card);

    if (r <= 1) return 1;
    if (RED(card))
        return s->found[0] >= r && s->found[1] >= r;
    return s->found[2] >= r && s->found[3] >= r;
}

static int isLegal(const KSState* s, KSMove m)
{
    int c;

    switch (m.kind)
    {
    case KS_COL_TO_FOUND:
        return m.from < 7 && s->colLen[m.from] > s->colDown[m.from] &&
               canFound(s, s->col[m.from][s->colLen[m.from] - 1]);
    case KS_WASTE_TO_FOUND:
        return s->nWaste && canFound(s, s->waste[s->nWaste - 1]);
    case KS_WASTE_TO_COL:
        return m.to < 7 && s->nWaste && canCol(s, s->waste[s->nWaste - 1], m.to);
    case KS_COL_TO_COL:
        if (m.from >= 7 || m.to >= 7 || m.from == m.to || m.count == 0) return 0;
        if (m.count > s->colLen[m.from] - s->colDown[m.from]) return 0;
        c = s->col[m.from][s->colLen[m.from] - m.count];
        return canCol(s, c, m.to);
    case KS_DRAW:
        return s->nStock > 0;
    case KS_REDEAL:
        return s->nStock == 0 && s->nWaste > 0;
    }
    return 0;
}

static int foundationTotal(const KSState* s)
{
    return s->found[0] + s->found[1] + s->found[2] + s->found[3];
}

int KSVerifyPath(const KSState* start, int drawCount, const KSMove* path, int n)
{
    KSState	s = *start;
    int		i;

    for (i = 0; i < 7; i++) flipTop(&s, i);
    for (i = 0; i < n; i++)
    {
        if (!isLegal(&s, path[i])) return 0;
        KSApplyMove(&s, drawCount, path[i]);
    }
    return foundationTotal(&s) == 52;
}


/*---------------------------------------------------------------------------
|    Search
\---------------------------------------------------------------------------*/

typedef struct
{
    int		draw;
    uint64_t*	table;
    size_t	mask, used;
    double	deadline;
    long	nodes;
    int		aborted;	/* any limit hit: a failure proves nothing */
    KSMove*	path;
    int		len;
} Search;

/* A move preceded by `steps` draws/redeals (0 for column moves). Draws
   never affect the columns, so they can always wait until just before the
   waste card they turn up is played: searching "draw to card X, then play
   it" covers every line of play without a separate state for each draw. */
typedef struct
{
    unsigned char	steps;
    KSMove		m;
} Macro;

static double now(void)
{
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec + t.tv_nsec * 1e-9;
}

static uint64_t mix(uint64_t h)
{
    h ^= h >> 33; h *= 0xff51afd7ed558ccdULL;
    h ^= h >> 33; h *= 0xc4ceb9fe1a85ec53ULL;
    h ^= h >> 33;
    return h;
}

static uint64_t fnv(uint64_t h, const unsigned char* p, int n)
{
    while (n-- > 0) { h ^= *p++; h *= 0x100000001b3ULL; }
    return h;
}

/* Columns are combined order-independently, so positions that differ only
   by which column is which count as the same. */
static uint64_t hashState(const KSState* s)
{
    uint64_t	h = 0xcbf29ce484222325ULL, cols = 0;
    int		c;

    h = fnv(h, s->found, 4);
    h = fnv(h, &s->nStock, 1);
    h = fnv(h, s->stock, s->nStock);
    h = fnv(h, &s->nWaste, 1);
    h = fnv(h, s->waste, s->nWaste);
    for (c = 0; c < 7; c++)
    {
        uint64_t ch = 0xcbf29ce484222325ULL;
        ch = fnv(ch, &s->colDown[c], 1);
        ch = fnv(ch, &s->colLen[c], 1);
        ch = fnv(ch, s->col[c], s->colLen[c]);
        cols += mix(ch);
    }
    h = mix(h ^ mix(cols));
    return h ? h : 1;
}

/* Returns 1 if newly added, 0 if already seen (or the table is full). */
static int remember(Search* S, uint64_t h)
{
    size_t i = (size_t)h & S->mask;

    while (S->table[i])
    {
        if (S->table[i] == h) return 0;
        i = (i + 1) & S->mask;
    }
    if (S->used > S->mask - (S->mask >> 2))	/* 75% full */
    {
        S->aborted = 1;
        return 0;
    }
    S->table[i] = h;
    S->used++;
    return 1;
}

static int push(Search* S, KSMove m)
{
    if (S->len >= MAXDEPTH) { S->aborted = 1; return 0; }
    S->path[S->len++] = m;
    return 1;
}

/* Play safe foundation moves without branching. From the waste only with
   Draw 1: with Draw 3, taking a card out changes which cards later deals
   turn up, so there it stays a choice. */
static int autoplay(Search* S, KSState* s)
{
    int again = 1, c;

    while (again)
    {
        again = 0;
        for (c = 0; c < 7; c++)
        {
            if (s->colLen[c] > s->colDown[c])
            {
                int card = s->col[c][s->colLen[c] - 1];
                if (canFound(s, card) && isSafe(s, card))
                {
                    KSMove m = { KS_COL_TO_FOUND, (unsigned char)c, 0, 1 };
                    if (!push(S, m)) return 0;
                    KSApplyMove(s, S->draw, m);
                    again = 1;
                }
            }
        }
        if (S->draw == 1 && s->nWaste)
        {
            int card = s->waste[s->nWaste - 1];
            if (canFound(s, card) && isSafe(s, card))
            {
                KSMove m = { KS_WASTE_TO_FOUND, 0, 0, 1 };
                if (!push(S, m)) return 0;
                KSApplyMove(s, S->draw, m);
                again = 1;
            }
        }
    }
    return 1;
}

static void addColMoves(const KSState* s, int c, int i, Macro* moves, int* n)
{
    int t, triedEmpty = 0, card = s->col[c][i];

    for (t = 0; t < 7; t++)
    {
        if (t == c || !canCol(s, card, t)) continue;
        if (s->colLen[t] == 0)
        {
            if (triedEmpty) continue;	/* empty columns are interchangeable */
            triedEmpty = 1;
        }
        moves[*n].steps = 0;
        moves[*n].m.kind = KS_COL_TO_COL;
        moves[*n].m.from = (unsigned char)c;
        moves[*n].m.to = (unsigned char)t;
        moves[*n].m.count = (unsigned char)(s->colLen[c] - i);
        (*n)++;
    }
}

static void addMacro(Macro* moves, int* n, int steps, int kind, int from, int to)
{
    moves[*n].steps = (unsigned char)steps;
    moves[*n].m.kind = (unsigned char)kind;
    moves[*n].m.from = (unsigned char)from;
    moves[*n].m.to = (unsigned char)to;
    moves[*n].m.count = 1;
    (*n)++;
}

/* Plays of each card the stock can bring to the top of the waste, going
   once round the stock (turning the waste back over as needed). The stock
   and waste always keep the same combined order, so the waste size alone
   says where we are in the cycle. */
static void addStockPlays(const KSState* s, int draw, int toFoundation,
                          Macro* moves, int* n)
{
    KSState	w = *s;
    int		steps = 0, t, triedEmpty;

    do
    {
        if (w.nWaste)
        {
            int card = w.waste[w.nWaste - 1];

            if (toFoundation)
            {
                if (canFound(&w, card))
                    addMacro(moves, n, steps, KS_WASTE_TO_FOUND, 0, 0);
            }
            else
            {
                for (t = 0, triedEmpty = 0; t < 7; t++)
                {
                    if (!canCol(&w, card, t)) continue;
                    if (w.colLen[t] == 0)
                    {
                        if (triedEmpty) continue;
                        triedEmpty = 1;
                    }
                    addMacro(moves, n, steps, KS_WASTE_TO_COL, 0, t);
                }
            }
        }
        if (w.nStock)
        {
            KSMove m = { KS_DRAW, 0, 0, 0 };
            KSApplyMove(&w, draw, m);
        }
        else if (w.nWaste)
        {
            KSMove m = { KS_REDEAL, 0, 0, 0 };
            KSApplyMove(&w, draw, m);
        }
        else
            break;
        steps++;
    } while (w.nWaste != s->nWaste && steps < 200);
}

/* Every legal move, best first. */
static int generate(const KSState* s, int draw, Macro* moves)
{
    int n = 0, c, i;

    // 1. To the foundations: column tops, then cards from the stock.
    for (c = 0; c < 7; c++)
        if (s->colLen[c] > s->colDown[c] && canFound(s, s->col[c][s->colLen[c] - 1]))
            addMacro(moves, &n, 0, KS_COL_TO_FOUND, c, 0);
    addStockPlays(s, draw, 1, moves, &n);

    // 2. Whole face-up runs that uncover a face-down card.
    for (c = 0; c < 7; c++)
        if (s->colDown[c] > 0 && s->colLen[c] > s->colDown[c])
            addColMoves(s, c, s->colDown[c], moves, &n);

    // 3. Cards from the stock onto a column.
    addStockPlays(s, draw, 0, moves, &n);

    // 4. Every other column move: partial runs, and runs that empty a column
    //    (except a King already at the bottom: moving it gains nothing).
    for (c = 0; c < 7; c++)
    {
        int first = s->colDown[c] > 0 ? s->colDown[c] + 1 : 0;
        for (i = first; i < s->colLen[c]; i++)
        {
            if (i == 0 && RANK(s->col[c][0]) == KING) continue;
            addColMoves(s, c, i, moves, &n);
        }
    }
    return n;
}

static int dfs(Search* S, KSState* s)
{
    Macro	moves[MAXMOVES];
    int		base = S->len, n, i, k;

    if (!autoplay(S, s)) { S->len = base; return 0; }
    if (foundationTotal(s) == 52) return 1;

    if ((++S->nodes & 4095) == 0 && now() > S->deadline)
        S->aborted = 1;
    if (S->aborted || !remember(S, hashState(s)))
    {
        S->len = base;
        return 0;
    }

    n = generate(s, S->draw, moves);
    for (i = 0; i < n && !S->aborted; i++)
    {
        KSState	child = *s;
        int	mark = S->len, ok = 1;

        for (k = 0; k < moves[i].steps && ok; k++)
        {
            KSMove step = { child.nStock ? KS_DRAW : KS_REDEAL, 0, 0, 0 };
            ok = push(S, step);
            KSApplyMove(&child, S->draw, step);
        }
        if (!ok || !push(S, moves[i].m)) break;
        KSApplyMove(&child, S->draw, moves[i].m);
        if (dfs(S, &child)) return 1;
        S->len = mark;
    }
    S->len = base;
    return 0;
}

KSResult KSSolve(const KSState* start, int drawCount, double seconds,
                 KSMove* path, int* pathLen)
{
    Search	S;
    KSState	s = *start;
    int		c, won;

    *pathLen = 0;
    memset(&S, 0, sizeof S);
    S.draw = (drawCount == 3) ? 3 : 1;
    S.mask = ((size_t)1 << TABLE_BITS) - 1;
    S.table = calloc(S.mask + 1, sizeof(uint64_t));
    if (!S.table) return KS_UNKNOWN;
    S.deadline = now() + seconds;
    S.path = path;

    for (c = 0; c < 7; c++) flipTop(&s, c);
    won = dfs(&S, &s);
    free(S.table);

    if (won)
    {
        *pathLen = S.len;
        return KS_WIN;
    }
    return S.aborted ? KS_UNKNOWN : KS_LOST;
}
