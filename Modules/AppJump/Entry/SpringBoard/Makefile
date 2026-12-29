# Hook 入口编译本模块的业务及必要基础设施。
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = BetteriOSAppJump
BetteriOSAppJump_FILES = Tweak.xm ../../Business/AJPromptManager.m ../../Business/AJRuleEngine.m ../../Infrastructure/AJRequestParser.m ../../Infrastructure/SpringBoard/AJPromptViewController.m ../../Infrastructure/AJConfigStore.m ../../Shared/AJModels.m
BetteriOSAppJump_CFLAGS = -fobjc-arc -I../.. $(FC_SCHEME_CFLAGS)
BetteriOSAppJump_FRAMEWORKS = UIKit Foundation CoreFoundation QuartzCore
include $(THEOS_MAKE_PATH)/tweak.mk
