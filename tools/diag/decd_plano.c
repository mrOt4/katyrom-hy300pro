/* decd_plano 0|1 : apaga o enciende el plano de video con DEC_ENABLE (0x40046401),
 * la misma llamada que usa hwcomposer (DecoderDisplay::enable). ARM EABI sin libc. */
static long sys(long n, long a, long b, long c) {
    register long r7 __asm__("r7") = n, r0 __asm__("r0") = a, r1 __asm__("r1") = b, r2 __asm__("r2") = c;
    __asm__ volatile("svc 0" : "+r"(r0) : "r"(r7), "r"(r1), "r"(r2) : "memory");
    return r0;
}
static void di(const char *s) { long n = 0; while (s[n]) n++; sys(4, 1, (long)s, n); }
__attribute__((used)) static void principal(long *sp) {
    long argc = sp[0]; char **argv = (char **)(sp + 1);
    if (argc != 2 || (argv[1][0] != 48 && argv[1][0] != 49) || argv[1][1]) { di("uso: decd_plano 0|1\n"); sys(1, 2, 0, 0); }
    long long arg[4] = { argv[1][0] - 48, 0, 0, 0 };
    long fd = sys(322, -100, (long)"/dev/decd", 2);
    if (fd < 0) { di("no puedo abrir /dev/decd\n"); sys(1, 1, 0, 0); }
    long r = sys(54, fd, 0x40046401, (long)arg);
    di(r ? "ioctl fallo\n" : "ioctl ok\n");
    sys(1, r ? 1 : 0, 0, 0);
}
__attribute__((naked)) void _start(void) { __asm__("mov r0, sp\n bic sp, sp, #7\n bl principal\n"); }
