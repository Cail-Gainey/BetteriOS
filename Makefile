# 单包聚合；各模块及其设置代码可以独立排除。
export THEOS_PACKAGE_SCHEME ?= rootless
export FINALPACKAGE ?= 1
export TARGET = iphone:clang:16.5:15.0
export ARCHS = arm64 arm64e
export INSTALL_TARGET_PROCESSES = SpringBoard pasted Preferences
export FI_MODULES ?= Clipboard AppJump Reachability
ifneq ($(strip $(filter-out Clipboard AppJump Reachability,$(FI_MODULES))),)
$(error Unsupported FI_MODULES: $(FI_MODULES))
endif
export FI_HAS_CLIPBOARD = $(if $(filter Clipboard,$(FI_MODULES)),1,0)
export FI_HAS_APPJUMP = $(if $(filter AppJump,$(FI_MODULES)),1,0)
export FI_HAS_REACHABILITY = $(if $(filter Reachability,$(FI_MODULES)),1,0)
ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
export FC_SCHEME_CFLAGS = -DFC_SCHEME_ROOTHIDE=1
else
export FC_SCHEME_CFLAGS = -DFC_SCHEME_ROOTLESS=1
endif
include $(THEOS)/makefiles/common.mk
SUBPROJECTS = $(addprefix Modules/,$(FI_MODULES)) Prefs
include $(THEOS_MAKE_PATH)/aggregate.mk

after-stage::
ifeq ($(_THEOS_FINAL_PACKAGE),$(_THEOS_TRUE))
	$(ECHO_NOTHING)$(THEOS_BIN_PATH)/convert_xml_plist.sh -D "$(THEOS_STAGING_DIR)"$(ECHO_END)
endif
	$(ECHO_NOTHING)mkdir -p "$(THEOS_STAGING_DIR)/usr/share/doc/com.gainey.betterios"$(ECHO_END)
	$(ECHO_NOTHING)cp LICENSE "$(THEOS_STAGING_DIR)/usr/share/doc/com.gainey.betterios/copyright"$(ECHO_END)
	$(ECHO_NOTHING)set -e; \
	for name in BetteriOSClipboardDaemon.dylib BetteriOSClipboardUI.dylib BetteriOSAppJump.dylib BetteriOSReachability.dylib BetteriOSPrefs; do \
		find "$(THEOS_STAGING_DIR)" -type f -name "$$name" -exec codesign -f -s - -i "com.gainey.betterios.$$name" {} \;; \
	done$(ECHO_END)
