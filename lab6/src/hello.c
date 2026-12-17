// SPDX-License-Identifier: GPL-2.0
#define pr_fmt(fmt) KBUILD_MODNAME ": " fmt

#include <linux/bug.h>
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
static unsigned int fail_at;

module_param(count, uint, 0444);
MODULE_PARM_DESC(count, "Number of greetings (0 through 10, default 1)");
module_param(fail_at, uint, 0444);
MODULE_PARM_DESC(fail_at, "Greeting allocation to fail (1-based, 0 disables)");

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
	struct greeting *item;
	unsigned int number;

	BUG_ON(count > 10);
	if (!count || count >= 5)
		pr_warn("Unusual count=%u\n", count);

	for (number = 1; number <= count; number++) {
		if (number == fail_at) {
			pr_info("Injecting allocation failure at greeting %u\n",
				number);
			item = NULL;
		} else {
			item = kmalloc(sizeof(*item), GFP_KERNEL);
		}
		if (!item) {
			clear_greetings(false);
			return -ENOMEM;
		}

		item->time = ktime_get();
		list_add_tail(&item->link, &greetings);
		pr_info("Hello, world!\n");
	}
	return 0;
}

static void __exit hello_exit(void)
{
	clear_greetings(true);
}

module_init(greetings_init);
module_exit(hello_exit);

MODULE_AUTHOR("Dmytro Dubrov");
MODULE_DESCRIPTION("Greeting module for kernel fault diagnosis in QEMU");
MODULE_LICENSE("GPL");
