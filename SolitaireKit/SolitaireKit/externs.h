
/*
** 	externs.h
**
** $Id: externs.h,v 1.1 1998/01/04 18:46:12 tthomas Exp $
*/

/*
** Make sure we do these definitions only once per compile... No
** matter if it's #imported or #included (NeXT's suggestion)
*/
#ifndef SOLFRAMEKWORK_H
#define SOLFRAMEKWORK_H


/*
** In the event that this is being compiled, or used, on Mach, we
** have to be sure to have similar definitions so that the functions
** and variables used in this Framework don't error out.
*/

#ifdef __cplusplus
#define SOLFRAMEWORK_EXTERN			extern
#define SOLFRAMEWORK_PRIVATE_EXTERN	__private_extern
#else
#define SOLFRAMEWORK_EXTERN			extern
#define SOLFRAMEWORK_PRIVATE_EXTERN	__private_extern
#endif // __cplusplus



#endif // SOLFRAMEKWORK_H
