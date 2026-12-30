/* Shared Linux SCSI tape minor-number definitions from
   linux/drivers/scsi/st.[ch].

   Maintained by Iustin Pop (iustin@k1024.org).
   Copyright 1996-2008 by Kai Mäkisara (Kai.Makisara@kolumbus.fi).
   Distribution of this program is allowed according to the
   GNU Public Licence.
*/

#ifndef ST_DEFS_H
#define ST_DEFS_H

/* From linux/drivers/scsi/st.[ch] */
#define ST_NBR_MODE_BITS 2
#define ST_NBR_MODES (1 << ST_NBR_MODE_BITS)
#define ST_MODE_SHIFT (7 - ST_NBR_MODE_BITS)
#define ST_MODE_MASK ((ST_NBR_MODES - 1) << ST_MODE_SHIFT)
#define ST_MAX_TAPES (1 << (20 - (ST_NBR_MODE_BITS + 1)))
#define TAPE_NR(minor)                                                   \
    ((int)((((unsigned int)(minor) & ~255U) >> (ST_NBR_MODE_BITS + 1)) | \
           ((unsigned int)(minor) & ((1U << ST_MODE_SHIFT) - 1))))
#define TAPE_MODE(minor) \
    ((int)(((unsigned int)(minor) & ST_MODE_MASK) >> ST_MODE_SHIFT))

#endif /* ST_DEFS_H */
