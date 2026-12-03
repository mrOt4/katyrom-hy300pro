// Modo raton del mando del HY300. multi_ir del vendor solo emite la tecla (KEY_REPLY); en la ROM de fabrica
// el raton lo hacia un servicio de system que aqui no existe. Al pulsarla se toma el mando en exclusiva:
// las flechas mueven un puntero, OK es el clic y el resto de teclas se reenvia sin cambios. Otra pulsacion
// vuelve a dejar el mando como estaba. En reposo solo espera la lectura (no despierta la CPU).
#include <dirent.h>
#include <fcntl.h>
#include <linux/input.h>
#include <linux/uinput.h>
#include <poll.h>
#include <stdio.h>
#include <string.h>
#include <sys/ioctl.h>
#include <unistd.h>

#define SOURCE_NAME "sunxi-ir-vendor"
// Codigos que emite multi_ir_vendor (indices de sunxi-ir-vendor.kl).
#define IR_UP 19
#define IR_DOWN 20
#define IR_LEFT 21
#define IR_RIGHT 22
#define IR_OK 23
#define IR_MOUSE KEY_REPLY

#define TICK_MS 16
#define STEP_MIN 6
#define STEP_MAX 28

static int open_source(void) {
    char path[300], name[80];
    DIR *dir = opendir("/dev/input");
    if (!dir) return -1;
    struct dirent *e;
    int found = -1;
    while (found < 0 && (e = readdir(dir))) {
        if (strncmp(e->d_name, "event", 5)) continue;
        snprintf(path, sizeof(path), "/dev/input/%s", e->d_name);
        int fd = open(path, O_RDONLY | O_CLOEXEC);
        if (fd < 0) continue;
        memset(name, 0, sizeof(name));
        if (ioctl(fd, EVIOCGNAME(sizeof(name) - 1), name) >= 0 && !strcmp(name, SOURCE_NAME)) found = fd;
        else close(fd);
    }
    closedir(dir);
    return found;
}

static void emit(int fd, int type, int code, int value) {
    struct input_event ev;
    memset(&ev, 0, sizeof(ev));
    ev.type = type;
    ev.code = code;
    ev.value = value;
    if (write(fd, &ev, sizeof(ev)) != sizeof(ev)) perror("uinput write");
}

static int create_device(const char *name, int mouse) {
    int fd = open("/dev/uinput", O_WRONLY | O_CLOEXEC);
    if (fd < 0) return -1;
    ioctl(fd, UI_SET_EVBIT, EV_KEY);
    if (mouse) {
        ioctl(fd, UI_SET_KEYBIT, BTN_LEFT);
        ioctl(fd, UI_SET_EVBIT, EV_REL);
        ioctl(fd, UI_SET_RELBIT, REL_X);
        ioctl(fd, UI_SET_RELBIT, REL_Y);
    } else {
        for (int code = 1; code < 256; code++) ioctl(fd, UI_SET_KEYBIT, code);
    }
    struct uinput_user_dev dev;
    memset(&dev, 0, sizeof(dev));
    snprintf(dev.name, sizeof(dev.name), "%s", name);
    dev.id.bustype = BUS_VIRTUAL;
    if (write(fd, &dev, sizeof(dev)) != sizeof(dev) || ioctl(fd, UI_DEV_CREATE) < 0) {
        close(fd);
        return -1;
    }
    return fd;
}

static void destroy_device(int *fd) {
    if (*fd < 0) return;
    ioctl(*fd, UI_DEV_DESTROY);
    close(*fd);
    *fd = -1;
}

int main(void) {
    int source = -1;
    for (int i = 0; i < 60 && (source = open_source()) < 0; i++) sleep(1);
    if (source < 0) {
        fprintf(stderr, "no existe " SOURCE_NAME "\n");
        return 1;
    }
    int mouse = -1, keys = -1;
    int held = 0, step = STEP_MIN;
    for (;;) {
        struct pollfd p = {.fd = source, .events = POLLIN};
        int n = poll(&p, 1, held ? TICK_MS : -1);
        if (n < 0) continue;
        if (n == 0) {  // flecha mantenida: el puntero acelera
            int dx = held == IR_LEFT ? -step : held == IR_RIGHT ? step : 0;
            int dy = held == IR_UP ? -step : held == IR_DOWN ? step : 0;
            if (dx) emit(mouse, EV_REL, REL_X, dx);
            if (dy) emit(mouse, EV_REL, REL_Y, dy);
            emit(mouse, EV_SYN, SYN_REPORT, 0);
            if (step < STEP_MAX) step++;
            continue;
        }
        struct input_event ev;
        if (read(source, &ev, sizeof(ev)) != sizeof(ev)) return 1;  // init lo vuelve a arrancar
        if (ev.type != EV_KEY) continue;
        if (ev.code == IR_MOUSE) {
            if (ev.value != 0) continue;  // se cambia al soltar, sin teclas a medias
            held = 0;
            if (mouse < 0) {
                mouse = create_device("hy300-ir-mouse", 1);
                keys = create_device(SOURCE_NAME, 0);
                if (mouse < 0 || keys < 0 || ioctl(source, EVIOCGRAB, 1) < 0) {
                    perror("modo raton");
                    destroy_device(&mouse);
                    destroy_device(&keys);
                }
            } else {
                ioctl(source, EVIOCGRAB, 0);
                destroy_device(&mouse);
                destroy_device(&keys);
            }
            continue;
        }
        if (mouse < 0) continue;  // modo normal: Android lee el mando directamente
        if (ev.code >= IR_UP && ev.code <= IR_RIGHT) {
            if (ev.value == 1) {
                held = ev.code;
                step = STEP_MIN;
                int axis = held == IR_LEFT || held == IR_RIGHT ? REL_X : REL_Y;
                emit(mouse, EV_REL, axis, held == IR_LEFT || held == IR_UP ? -STEP_MIN * 2 : STEP_MIN * 2);
                emit(mouse, EV_SYN, SYN_REPORT, 0);
            } else if (ev.value == 0 && held == ev.code) {
                held = 0;
            }
        } else if (ev.value != 2) {
            int out = ev.code == IR_OK ? mouse : keys;
            emit(out, EV_KEY, ev.code == IR_OK ? BTN_LEFT : ev.code, ev.value);
            emit(out, EV_SYN, SYN_REPORT, 0);
        }
    }
}
