#include <stdio.h>
#include <string.h>

#include <libubus.h>
#include <libubox/blobmsg.h>

#include "platform.h"

#define TX_POWER_SEEN 1
#define LEVELS_SEEN   2

struct tx_power_query {
    wtp_radio_tx_power_t *out;
    int seen;
};

static void on_info(struct ubus_request *req, int type, struct blob_attr *msg)
{
    struct tx_power_query *q = req->priv;
    struct blob_attr *attr;
    size_t rem;

    (void)type;
    blobmsg_for_each_attr(attr, msg, rem) {
        if (!strcmp(blobmsg_name(attr), "txpower") &&
            blobmsg_type(attr) == BLOBMSG_TYPE_INT32) {
            q->out->tx_power = (uint16_t)blobmsg_get_u32(attr);
            q->seen |= TX_POWER_SEEN;
        }
    }
}

static void on_levels(struct ubus_request *req, int type, struct blob_attr *msg)
{
    struct tx_power_query *q = req->priv;
    struct blob_attr *attr, *entry, *field;
    size_t rem, erem, frem;

    (void)type;
    blobmsg_for_each_attr(attr, msg, rem) {
        if (strcmp(blobmsg_name(attr), "results") ||
            blobmsg_type(attr) != BLOBMSG_TYPE_ARRAY)
            continue;

        blobmsg_for_each_attr(entry, attr, erem) {
            blobmsg_for_each_attr(field, entry, frem) {
                if (!strcmp(blobmsg_name(field), "dbm") &&
                    blobmsg_type(field) == BLOBMSG_TYPE_INT32 &&
                    q->out->num_levels < WTP_TX_POWER_LEVELS_MAX) {
                    q->out->levels[q->out->num_levels++] =
                        (uint16_t)blobmsg_get_u32(field);
                }
            }
        }
        q->seen |= LEVELS_SEEN;
    }
}

struct ifname_query {
    const char *radio;
    char *ifname;
    size_t len;
    int found;
};

static void on_wireless_status(struct ubus_request *req, int type, struct blob_attr *msg)
{
    struct ifname_query *q = req->priv;
    struct blob_attr *radio, *attr, *iface, *field;
    size_t rem, arem, irem, frem;

    (void)type;
    blobmsg_for_each_attr(radio, msg, rem) {
        if (strcmp(blobmsg_name(radio), q->radio) ||
            blobmsg_type(radio) != BLOBMSG_TYPE_TABLE)
            continue;

        blobmsg_for_each_attr(attr, radio, arem) {
            if (strcmp(blobmsg_name(attr), "interfaces") ||
                blobmsg_type(attr) != BLOBMSG_TYPE_ARRAY)
                continue;

            blobmsg_for_each_attr(iface, attr, irem) {
                blobmsg_for_each_attr(field, iface, frem) {
                    if (!q->found && !strcmp(blobmsg_name(field), "ifname") &&
                        blobmsg_type(field) == BLOBMSG_TYPE_STRING) {
                        snprintf(q->ifname, q->len, "%s", blobmsg_get_string(field));
                        q->found = 1;
                    }
                }
            }
        }
    }
}

static int iwinfo_call(struct ubus_context *ctx, uint32_t id, const char *method,
                       const char *ifname, ubus_data_handler_t cb, void *priv)
{
    struct blob_buf b = { 0 };
    int ret;

    blob_buf_init(&b, 0);
    blobmsg_add_string(&b, "device", ifname);
    ret = ubus_invoke(ctx, id, method, b.head, cb, priv, 1000);
    blob_buf_free(&b);
    return ret;
}

int wtp_radio_get_tx_power(const char *ifname, wtp_radio_tx_power_t *out)
{
    struct tx_power_query q = { .out = out };
    struct ubus_context *ctx;
    uint32_t id;
    int ret = -1;

    if (!ifname || !out)
        return -1;
    memset(out, 0, sizeof(*out));

    ctx = ubus_connect(NULL);
    if (!ctx)
        return -1;

    if (ubus_lookup_id(ctx, "iwinfo", &id) == 0 &&
        iwinfo_call(ctx, id, "info", ifname, on_info, &q) == 0 &&
        iwinfo_call(ctx, id, "txpowerlist", ifname, on_levels, &q) == 0 &&
        q.seen == (TX_POWER_SEEN | LEVELS_SEEN) &&
        out->num_levels > 0)
        ret = 0;

    ubus_free(ctx);
    return ret;
}

/* RID N is radio<N-1>, the section name that `wifi config` gives the Nth radio. */
int wtp_radio_get_ifname(uint8_t radio_id, char *ifname, size_t len)
{
    char section[16];
    struct ifname_query q = { .ifname = ifname, .len = len };
    struct ubus_context *ctx;
    uint32_t id;
    int ret = -1;

    if (!ifname || len == 0 || radio_id == 0)
        return -1;
    ifname[0] = '\0';

    snprintf(section, sizeof(section), "radio%u", (unsigned)(radio_id - 1));
    q.radio = section;

    ctx = ubus_connect(NULL);
    if (!ctx)
        return -1;

    if (ubus_lookup_id(ctx, "network.wireless", &id) == 0 &&
        ubus_invoke(ctx, id, "status", NULL, on_wireless_status, &q, 1000) == 0 &&
        q.found)
        ret = 0;

    ubus_free(ctx);
    return ret;
}
