#ifndef CW_WTP_CONFIG_H
#define CW_WTP_CONFIG_H

#include <stdbool.h>
#include <stdint.h>
#include <net/if.h>

typedef struct wtp_cfg {
    char     ac_ip[64];
    int      ctrl_port;
    int      data_port;
    char     wtp_name[32];
    uint8_t  wtp_id;
    char     tap[IFNAMSIZ];
    bool     debug;
} wtp_cfg_t;

/* Fills cfg with built-in defaults, then overrides them from the "main"
 * section of the UCI package "capwap-wtp" (/etc/config/capwap-wtp). Returns 0
 * on success, -1 if the file could not be loaded (cfg still holds the defaults). */
int wtp_config_load(wtp_cfg_t *cfg);

#endif /* CW_WTP_CONFIG_H */
