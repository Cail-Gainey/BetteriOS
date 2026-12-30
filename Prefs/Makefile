# 所选模块的设置页面只链接到一个 PreferenceBundle。
include $(THEOS)/makefiles/common.mk
BUNDLE_NAME = BetteriOSPrefs
BetteriOSPrefs_FILES = FIRootListController.m Business/FIFeatureState.m Infrastructure/FICapabilityProbe.m Infrastructure/FIRespringService.m
ifeq ($(FI_HAS_CLIPBOARD),1)
BetteriOSPrefs_FILES += $(wildcard ../Modules/Clipboard/Entry/Settings/*.m) $(wildcard ../Modules/Clipboard/Infrastructure/Settings/*.m) ../Modules/Clipboard/Infrastructure/FCConfigStore.m ../Modules/Clipboard/Infrastructure/FCIPCProtocol.m ../Modules/Clipboard/Infrastructure/FCPreviewPayloadStore.m ../Modules/Clipboard/Shared/FCModels.m
endif
ifeq ($(FI_HAS_APPJUMP),1)
BetteriOSPrefs_FILES += $(wildcard ../Modules/AppJump/Entry/Settings/*.m) $(wildcard ../Modules/AppJump/Infrastructure/Settings/*.m) ../Modules/AppJump/Infrastructure/AJConfigStore.m ../Modules/AppJump/Shared/AJModels.m
endif
BetteriOSPrefs_CFLAGS = -fobjc-arc -I.. $(FC_SCHEME_CFLAGS) -DFI_HAS_CLIPBOARD=$(FI_HAS_CLIPBOARD) -DFI_HAS_APPJUMP=$(FI_HAS_APPJUMP) -DFI_HAS_REACHABILITY=$(FI_HAS_REACHABILITY)
BetteriOSPrefs_FRAMEWORKS = UIKit Foundation CoreFoundation QuartzCore
BetteriOSPrefs_PRIVATE_FRAMEWORKS = Preferences SpringBoardServices FrontBoardServices
BetteriOSPrefs_INSTALL_PATH = /Library/PreferenceBundles
include $(THEOS_MAKE_PATH)/bundle.mk
internal-stage::
	$(ECHO_NOTHING)mkdir -p "$(THEOS_STAGING_DIR)/Library/PreferenceLoader/Preferences"$(ECHO_END)
	$(ECHO_NOTHING)cp entry.plist "$(THEOS_STAGING_DIR)/Library/PreferenceLoader/Preferences/BetteriOSPrefs.plist"$(ECHO_END)
