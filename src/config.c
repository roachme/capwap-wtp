#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <uci.h>

#include "config.h"
#include "../libcapwap/include/capwap/capwap.h"

#define CW_CTRL_PORT    5246
#define CW_UCI_PACKAGE "capwap-wtp"
#define CW_UCI_SECTION "main"

static const char *opt_str(struct uci_context *ctx, struct uci_section *s, const char *name)
{
    const char *v = s ? uci_lookup_option_string(ctx, s, name) : NULL;
    return (v && *v) ? v : NULL;
}

static void opt_copy(struct uci_context *ctx, struct uci_section *s, const char *name,
                     char *dst, size_t dstlen)
{
    const char *v = opt_str(ctx, s, name);
    if (v)
        snprintf(dst, dstlen, "%s", v);
}

static long opt_long(struct uci_context *ctx, struct uci_section *s, const char *name, long def)
{
    const char *v = opt_str(ctx, s, name);
    return v ? strtol(v, NULL, 10) : def;
}

static bool opt_bool(struct uci_context *ctx, struct uci_section *s, const char *name)
{
    const char *v = opt_str(ctx, s, name);
    return v && (strcmp(v, "1") == 0 || strcmp(v, "on") == 0 || strcmp(v, "true") == 0);
}

int wtp_config_load(wtp_cfg_t *cfg)
{

    struct uci_context *ctx = NULL;

    memset(cfg, 0, sizeof(*cfg));
    snprintf(cfg->ac_ip, sizeof(cfg->ac_ip), "%s", "127.0.0.1");
    cfg->ctrl_port = CW_CTRL_UDP_PORT;
    cfg->data_port = CW_DATA_UDP_PORT;
    snprintf(cfg->wtp_name, sizeof(cfg->wtp_name), "%s", "WTP-AP-01");
    cfg->wtp_id = 1;

    if (!(ctx = uci_alloc_context()))
        return -1;

    struct uci_package *pkg = NULL;
    if (uci_load(ctx, CW_UCI_PACKAGE, &pkg) != UCI_OK) {
        uci_free_context(ctx);
        return -1;
    }

    struct uci_section *s = uci_lookup_section(ctx, pkg, CW_UCI_SECTION);
    opt_copy(ctx, s, "ac_address", cfg->ac_ip, sizeof(cfg->ac_ip));
    cfg->ctrl_port  = (int)opt_long(ctx, s, "control_port", cfg->ctrl_port);
    cfg->data_port = (int)opt_long(ctx, s, "data_port", cfg->data_port);
    opt_copy(ctx, s, "name", cfg->wtp_name, sizeof(cfg->wtp_name));
    cfg->wtp_id   = (uint8_t)opt_long(ctx, s, "id", cfg->wtp_id);
    opt_copy(ctx, s, "interface", cfg->tap, sizeof(cfg->tap));
    cfg->debug    = opt_bool(ctx, s, "debug");

    uci_unload(ctx, pkg);
    uci_free_context(ctx);
    return 0;
}
