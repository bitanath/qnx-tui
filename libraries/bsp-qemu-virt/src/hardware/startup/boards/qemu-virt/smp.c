/*
 * Copyright (c) 2024, Joe Xue(lgxue@hotmail.com)
 *
 * qnx-tui: SMP support for QEMU virt.
 *
 * Upstream this board left board_smp_start() as a stub that returned success without
 * starting anything, so any -smp > 1 made QNX abort with
 *     gic_v3.c: ** CPU %d PE is not awake
 *     ap_fail.c: CPU %d start failure
 *
 * QEMU virt describes PSCI in the device tree (method = "hvc" or "smc") and QNX's
 * libstartup already ships the pieces we need, so wire them up:
 *   fdt_psci_configure()  - pick the invocation mechanism from the fdt
 *   psci_cpu_id(cpu)      - the target MPIDR for a cpu index
 *   psci_cpu_on(mpidr, entry, context) - PSCI CPU_ON
 */

#include <startup.h>
#include <arm/armboth_startup.h>
#include <aarch64/psci.h>

unsigned board_smp_num_cpu(void)
{
    return fdt_num_cpu();
}

void board_smp_init(struct smp_entry *smp, const unsigned num_cpus)
{
    (void)num_cpus;
    /* Runtime-select psci_hvc vs psci_smc from the fdt /psci node. */
    fdt_psci_configure();
    smp->send_ipi = (void *)&sendipi_gic_v3_sr;
}

int board_smp_start(const unsigned cpu, void (*start)(void))
{
    const _Uint64t mpidr = psci_cpu_id(cpu);
    const _Uint64t entry = (_Uint64t)(uintptr_t)start;
    return psci_cpu_on(mpidr, entry, 0) == PSCI_SUCCESS;
}

unsigned board_smp_adjust_num(const unsigned cpu)
{
    return cpu;
}
