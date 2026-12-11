#include <config.h>

/* Address map and interrupt IDs shared with linux.dts - keep the two files
 * in sync when changing any of these. */
#define LINUX_BASE      0x60000000      /* Linux guest RAM base and entry point */
#define LINUX_SIZE      0x40000000      /* 1 GiB of RAM for the Linux guest */
#define FREERTOS_SIZE   0x8000000       /* 128 MiB of RAM for the FreeRTOS guest */

#define SHMEM_BASE      0xf0000000      /* bao-ipc shared memory region */
#define SHMEM_SIZE      0x00010000

#define TIMER_IRQ       27              /* arch timer (SPI) */
#define PL011_IRQ       33              /* PL011 UART, FreeRTOS console */
#define IPC_IRQ         52              /* bao-ipc doorbell */

#define VIRTIO_BASE     0xa003000       /* virtio-mmio block, 8 devices */
#define VIRTIO_SIZE     0x1000
#define VIRTIO_IRQS     {72, 73, 74, 75, 76, 77, 78, 79}

#define GICD_ADDR       0x08000000      /* physical GICv3 distributor/redistributor */
#define GICR_ADDR       0x080a0000
#define FREERTOS_GICD   0xf9010000      /* virtual GICv3 exposed to FreeRTOS */
#define FREERTOS_GICR   0xf9020000

#define PL011_PA        0x09000000
#define PL011_VA        0xff000000
#define PL011_SIZE      0x10000

VM_IMAGE(linux_image, XSTR(LINUX_BIN))
VM_IMAGE(freertos_image, XSTR(FREERTOS_BIN))

struct config config = {

    CONFIG_HEADER

    .shmemlist_size = 1,
    .shmemlist = (struct shmem[]) {
        [0] = { .size = SHMEM_SIZE, }
    },

    .vmlist_size = 2,
    .vmlist = (struct vm_config[]) {
        {
            .image = {
                .base_addr = LINUX_BASE,
                .load_addr = VM_IMAGE_OFFSET(linux_image),
                .size = VM_IMAGE_SIZE(linux_image)
            },

            .entry = LINUX_BASE,

            .platform = {
                .cpu_num = 3,

                .region_num = 1,
                .regions =  (struct vm_mem_region[]) {
                    {
                        .base = LINUX_BASE,
                        .size = LINUX_SIZE,
                        .place_phys = true,
                        .phys = LINUX_BASE
                    }
                },

                .ipc_num = 1,
                .ipcs = (struct ipc[]) {
                    {
                        .base = SHMEM_BASE,
                        .size = SHMEM_SIZE,
                        .shmem_id = 0,
                        .interrupt_num = 1,
                        .interrupts = (irqid_t[]) {IPC_IRQ}
                    }
                },

                .dev_num = 2,
                .devs =  (struct vm_dev_region[]) {
                    {
                        /* Arch timer interrupt */
                        .interrupt_num = 1,
                        .interrupts = (irqid_t[]) {TIMER_IRQ}
                    },
                    {
                        /* virtio devices */
                        .pa = VIRTIO_BASE,
                        .va = VIRTIO_BASE,
                        .size = VIRTIO_SIZE,
                        .interrupt_num = 8,
                        .interrupts = (irqid_t[]) VIRTIO_IRQS
                    },
                },

                .arch = {
                    .gic = {
                       .gicd_addr = GICD_ADDR,
                       .gicr_addr = GICR_ADDR
                    }
                }
            },
        },
        {
            .image = {
                .base_addr = 0x0,
                .load_addr = VM_IMAGE_OFFSET(freertos_image),
                .size = VM_IMAGE_SIZE(freertos_image)
            },

            .entry = 0x0,

            .platform = {
                .cpu_num = 1,

                .region_num = 1,
                .regions =  (struct vm_mem_region[]) {
                    {
                        .base = 0x0,
                        .size = FREERTOS_SIZE
                    }
                },

               .ipc_num = 1,
                .ipcs = (struct ipc[]) {
                    {
                        .base = SHMEM_BASE,
                        .size = SHMEM_SIZE,
                        .shmem_id = 0,
                        .interrupt_num = 1,
                        .interrupts = (irqid_t[]) {IPC_IRQ}
                    }
                },

                .dev_num = 2,
                .devs =  (struct vm_dev_region[]) {
                    {
                        /* PL011 */
                        .pa = PL011_PA,
                        .va = PL011_VA,
                        .size = PL011_SIZE,
                        .interrupt_num = 1,
                        .interrupts = (irqid_t[]) {PL011_IRQ}
                    },
                    {
                        /* Arch timer interrupt */
                        .interrupt_num = 1,
                        .interrupts = (irqid_t[]) {TIMER_IRQ}
                    }
               },

                .arch = {
                    .gic = {
                        .gicd_addr = FREERTOS_GICD,
                        .gicr_addr = FREERTOS_GICR,
                    }
                }
            },
        }

    },
};
