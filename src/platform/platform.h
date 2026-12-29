#ifndef WTP_PLATFORM_H
#define WTP_PLATFORM_H

#include <stdint.h>

#define WTP_TX_POWER_LEVELS_MAX 32

/* Current transmit power and supported power levels of one radio, in dBm. */
typedef struct wtp_radio_tx_power {
    uint16_t tx_power;
    uint16_t num_levels;
    uint16_t levels[WTP_TX_POWER_LEVELS_MAX];
} wtp_radio_tx_power_t;

int wtp_platform_init(void);
void wtp_platform_cleanup(void);

/* Reads the current TX power and power levels of the radio behind ifname.
 * Returns 0 on success, -1 if the radio can't be queried. */
int wtp_radio_get_tx_power(const char *ifname, wtp_radio_tx_power_t *out);

#endif /* WTP_PLATFORM_H */
