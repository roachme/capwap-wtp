#include <stdio.h>
#include <string.h>

#include "platform.h"

int wtp_platform_init(void) {
    /* Standard Linux initialization (config file / CLI args) */
    return 0;
}

void wtp_platform_cleanup(void) {
}

/* No radios on a plain Linux host: report a fixed stand-in so the protocol
 * path still runs. */
int wtp_radio_get_tx_power(const char *ifname, wtp_radio_tx_power_t *out)
{
    static const uint16_t levels[] = { 10, 15, 20 };

    if (!ifname || !out)
        return -1;

    memset(out, 0, sizeof(*out));
    out->tx_power = 20;
    out->num_levels = sizeof(levels) / sizeof(levels[0]);
    memcpy(out->levels, levels, sizeof(levels));
    return 0;
}

int wtp_radio_get_ifname(uint8_t radio_id, char *ifname, size_t len)
{
    if (!ifname || len == 0 || radio_id == 0)
        return -1;
    snprintf(ifname, len, "wlan%u", (unsigned)(radio_id - 1));
    return 0;
}
