#include "platform.h"
#include <uci.h>
#include <libubox/uloop.h>

int wtp_platform_init(void) {
    /* Load /etc/config/capwap-wtp via libuci */
    return 0;
}

void wtp_platform_cleanup(void) {
}
