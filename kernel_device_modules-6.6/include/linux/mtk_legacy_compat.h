/* SPDX-License-Identifier: GPL-2.0 */
#ifndef _MTK_LEGACY_COMPAT_H
#define _MTK_LEGACY_COMPAT_H
#include <linux/dma-mapping.h>
/* The new setter cannot fail once the device DMA parameters exist. */
static inline int mtk_legacy_dma_set_max_seg_size(struct device *dev,
					       unsigned int size)
{
	dma_set_max_seg_size(dev, size);
	return 0;
}
#endif
