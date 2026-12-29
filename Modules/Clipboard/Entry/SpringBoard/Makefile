# Hook 入口编译本模块的业务及必要基础设施。
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = BetteriOSClipboardUI
BetteriOSClipboardUI_FILES = Tweak.xm ../../Business/FCPromptManager.m ../../Infrastructure/SpringBoard/FCPromptViewController.m ../../Infrastructure/FCConfigStore.m ../../Infrastructure/FCIPCProtocol.m ../../Infrastructure/FCPreviewPayloadStore.m ../../Shared/FCModels.m
BetteriOSClipboardUI_CFLAGS = -fobjc-arc -I../.. $(FC_SCHEME_CFLAGS)
BetteriOSClipboardUI_FRAMEWORKS = UIKit Foundation CoreFoundation QuartzCore
include $(THEOS_MAKE_PATH)/tweak.mk
