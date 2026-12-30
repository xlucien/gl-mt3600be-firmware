include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-fancontrol
PKG_VERSION:=3.19
PKG_RELEASE:=2
PKG_LICENSE:=MIT
PKG_BUILD_DEPENDS:=apk/host
PKGARCH:=all
FANCONTROL_APK:=$(TOPDIR)/reference/luci-app-fancontrol-mt3600be-3.19-r2.apk

include $(INCLUDE_DIR)/package.mk

define Package/luci-app-fancontrol
  SECTION:=luci
  CATEGORY:=LuCI
  SUBMENU:=3. Applications
  TITLE:=Fan Control for GL.iNet GL-MT3600BE
  DEPENDS:=+luci-base +kmod-hwmon-pwmfan
endef

define Package/luci-app-fancontrol/conffiles
/etc/config/fancontrol
endef

define Build/Compile
endef

define Package/luci-app-fancontrol/install
	$(STAGING_DIR_HOST)/bin/apk extract --allow-untrusted --destination $(1) "$(FANCONTROL_APK)"
	rm -f $(1)/lib/apk/packages/luci-app-fancontrol.conffiles $(1)/lib/apk/packages/luci-app-fancontrol.conffiles_static
endef

$(eval $(call BuildPackage,luci-app-fancontrol))
