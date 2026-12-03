// Diagnostico (LD_PRELOAD): registra cada reserva ION del proceso y, con HY300_ION_CACHED puesta,
// la pide con cache (ION_FLAG_CACHED). No cambia nada fuera del proceso que la carga.
#include <stdarg.h>

extern char *getenv(const char *);
extern long syscall(long, ...);
extern int dprintf(int, const char *, ...);

#define NR_IOCTL_ARM 54
#define ION_ALLOC_REQ 0xC0184900u  // _IOWR('I', 0, struct ion_allocation_data), ABI de 24 bytes
#define ION_CACHED 1u

struct ion_alloc {
    unsigned long long len;
    unsigned int heap_id_mask;
    unsigned int flags;
    unsigned int fd;
    unsigned int unused;
};

int ioctl(int fd, int req, ...) {
    va_list ap;
    va_start(ap, req);
    void *arg = va_arg(ap, void *);
    va_end(ap);
    if ((unsigned int)req != ION_ALLOC_REQ) return syscall(NR_IOCTL_ARM, fd, req, arg);

    struct ion_alloc *a = arg;
    unsigned int pedidos = a->flags;
    if (getenv("HY300_ION_CACHED")) a->flags |= ION_CACHED;
    unsigned int usados = a->flags;
    int rc = syscall(NR_IOCTL_ARM, fd, req, arg);
    dprintf(2, "ionshim: len=%llu mask=0x%x flags=%u->%u rc=%d\n", a->len, a->heap_id_mask, pedidos, usados, rc);
    return rc;
}
