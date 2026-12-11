/* SPDX-License-Identifier: GPL-2.0 */
#ifndef _LINUX_MODULE_SECTIONS_H
#define _LINUX_MODULE_SECTIONS_H

#include <linux/kconfig.h>

struct module;

#if IS_ENABLED(CONFIG_MODULES) && IS_ENABLED(CONFIG_SYSFS) && IS_ENABLED(CONFIG_KALLSYMS)
unsigned long module_section_address(const struct module *mod, const char *name);
#else
static inline unsigned long module_section_address(const struct module *mod,
						 const char *name)
{
	return 0;
}
#endif

#endif /* _LINUX_MODULE_SECTIONS_H */
