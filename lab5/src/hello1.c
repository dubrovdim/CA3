// SPDX-License-Identifier: GPL-2.0
#define pr_fmt(fmt) KBUILD_MODNAME ": " fmt

#include <linux/errno.h>
#include <linux/init.h>
#include <linux/ktime.h>
#include <linux/list.h>
#include <linux/module.h>
#include <linux/mutex.h>
#include <linux/printk.h>
#include <linux/slab.h>

#include "hello1.h"

struct greeting {
	struct list_head link;
	ktime_t started;
	ktime_t finished;
};

static LIST_HEAD(greetings);
static DEFINE_MUTEX(greetings_lock);

int print_hello(void)
{
	struct greeting *item;

	item = kmalloc(sizeof(*item), GFP_KERNEL);
	if (!item)
		return -ENOMEM;

	mutex_lock(&greetings_lock);
	item->started = ktime_get();
	pr_info("Hello, world!\n");
	item->finished = ktime_get();
	list_add_tail(&item->link, &greetings);
	mutex_unlock(&greetings_lock);
	return 0;
}
EXPORT_SYMBOL_GPL(print_hello);

static int __init hello1_init(void)
{
	return 0;
}

static void __exit hello1_exit(void)
{
	struct greeting *item;
	struct greeting *next;
	ktime_t elapsed;

	list_for_each_entry_safe(item, next, &greetings, link) {
		elapsed = ktime_sub(item->finished, item->started);
		pr_info("Print duration: %lld ns\n",
			(long long)ktime_to_ns(elapsed));
		list_del(&item->link);
		kfree(item);
	}
}

module_init(hello1_init);
module_exit(hello1_exit);

MODULE_AUTHOR("Dmytro Dubrov");
MODULE_DESCRIPTION("Exports print_hello and records kernel log call durations");
MODULE_LICENSE("GPL");
