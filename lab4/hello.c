// SPDX-License-Identifier: GPL-2.0
#define pr_fmt(fmt) KBUILD_MODNAME ": " fmt

#include <linux/errno.h>
#include <linux/init.h>
#include <linux/ktime.h>
#include <linux/list.h>
#include <linux/module.h>
#include <linux/moduleparam.h>
#include <linux/printk.h>
#include <linux/slab.h>

struct greeting {
	ktime_t time;
	struct list_head link;
};

static LIST_HEAD(greetings);
static unsigned int count = 1;
module_param(count, uint, 0444);
MODULE_PARM_DESC(count, "Number of greetings (0 through 10, default 1)");

static void clear_greetings(bool report_time)
{
	struct greeting *item;
	struct greeting *next;

	list_for_each_entry_safe(item, next, &greetings, link) {
		if (report_time)
			pr_info("Greeting time: %lld ns\n",
				(long long)ktime_to_ns(item->time));
		list_del(&item->link);
		kfree(item);
	}
}

static int __init greetings_init(void)
{
	unsigned int remaining;
	struct greeting *item;

	if (count > 10) {
		pr_err("Invalid count=%u (maximum is 10)\n", count);
		return -EINVAL;
	}
	if (!count || count >= 5)
		pr_warn("Unusual count=%u\n", count);

	for (remaining = count; remaining > 0; remaining--) {
		item = kmalloc(sizeof(*item), GFP_KERNEL);
		if (!item)
			goto out_no_memory;

		item->time = ktime_get();
		list_add_tail(&item->link, &greetings);
		pr_info("Hello, world!\n");
	}
	return 0;

out_no_memory:
	clear_greetings(false);
	return -ENOMEM;
}

static void __exit hello_exit(void)
{
	clear_greetings(true);
}

module_init(greetings_init);
module_exit(hello_exit);

MODULE_AUTHOR("Dmytro Dubrov");
MODULE_DESCRIPTION("Hello module with a kernel list of greeting times");
MODULE_LICENSE("GPL");
