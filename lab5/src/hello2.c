// SPDX-License-Identifier: GPL-2.0
#define pr_fmt(fmt) KBUILD_MODNAME ": " fmt

#include <linux/errno.h>
#include <linux/init.h>
#include <linux/module.h>
#include <linux/moduleparam.h>
#include <linux/printk.h>

#include "hello1.h"

static unsigned int count = 1;
module_param(count, uint, 0444);
MODULE_PARM_DESC(count, "Number of print_hello calls (0 through 10, default 1)");

static int __init hello2_init(void)
{
	unsigned int remaining;
	int ret;

	if (count > 10) {
		pr_err("Invalid count=%u (maximum is 10)\n", count);
		return -EINVAL;
	}
	if (!count || count >= 5)
		pr_warn("Unusual count=%u\n", count);

	for (remaining = count; remaining > 0; remaining--) {
		ret = print_hello();
		if (ret)
			return ret;
	}
	return 0;
}

static void __exit hello2_exit(void)
{
}

module_init(hello2_init);
module_exit(hello2_exit);

MODULE_AUTHOR("Dmytro Dubrov");
MODULE_DESCRIPTION("Calls the greeting function exported by hello1");
MODULE_LICENSE("GPL");
