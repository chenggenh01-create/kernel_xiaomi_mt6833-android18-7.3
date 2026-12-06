/* SPDX-License-Identifier: GPL-2.0 */
#ifndef _MTK_LEGACY_STRING_H
#define _MTK_LEGACY_STRING_H
#include <linux/types.h>
/* Preserve fixed-width vendor fields: strncpy pads short sources and allows
 * a full-width field without a trailing NUL.  strscpy_pad has a different ABI.
 * Keep this forced header independent of printk and driver pr_fmt definitions.
 */
static inline char *mtk_legacy_strncpy(char *dst, const char *src, size_t count)
{
	size_t i;

	for (i = 0; i < count && src[i]; i++)
		dst[i] = src[i];
	for (; i < count; i++)
		dst[i] = '\0';
	return dst;
}
#endif
