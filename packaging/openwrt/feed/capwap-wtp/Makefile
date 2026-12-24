include $(TOPDIR)/rules.mk

PKG_NAME:=capwap-wtp
PKG_VERSION:=0.1.0
PKG_RELEASE:=1

PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)-$(PKG_VERSION)

include $(INCLUDE_DIR)/package.mk

define Package/capwap-wtp
  SECTION:=net
  CATEGORY:=Network
  TITLE:=CAPWAP Wireless Termination Point (WTP) Daemon
  DEPENDS:=+libuci +libubox +libiwinfo +libopenssl +libpcap
endef

define Package/capwap-wtp/description
  OpenWrt CAPWAP WTP daemon for split-MAC wireless access point management.
endef

define Package/capwap-wtp/conffiles
/etc/config/capwap-wtp
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
	$(CP) /src/wtp/* $(PKG_BUILD_DIR)/
	find $(PKG_BUILD_DIR) \( -name '*.o' -o -name '*.a' \) -delete
	rm -rf $(PKG_BUILD_DIR)/build
endef

define Build/Compile
	$(MAKE) -C $(PKG_BUILD_DIR) \
		CC="$(TARGET_CC)" \
		AR="$(TARGET_AR)" \
		CFLAGS="$(TARGET_CFLAGS) $(TARGET_CPPFLAGS) -I$(STAGING_DIR)/usr/include -DUSE_OPENWRT" \
		LDFLAGS="$(TARGET_LDFLAGS) -L$(STAGING_DIR)/usr/lib" \
		PLATFORM=openwrt
endef

define Package/capwap-wtp/install
	$(INSTALL_DIR) $(1)/usr/sbin
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/build/wtp $(1)/usr/sbin/wtp

	$(INSTALL_DIR) $(1)/etc/config
	$(INSTALL_CONF) $(PKG_BUILD_DIR)/config/capwap-wtp $(1)/etc/config/capwap-wtp

	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) ./files/capwap-wtp.init $(1)/etc/init.d/capwap-wtp
endef

$(eval $(call BuildPackage,capwap-wtp))
