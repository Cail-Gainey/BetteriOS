# Hook 入口编译本模块的业务及必要基础设施。
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = BetteriOSClipboardDaemon
BetteriOSClipboardDaemon_FILES = Tweak.xm ../../Business/FCDaemonIPC.m ../../Business/FCPolicyEvaluator.m ../../Infrastructure/Daemon/FCBlockHelper.m ../../Infrastructure/Daemon/FCTextPreviewLoader.m ../../Infrastructure/Daemon/FCWritePreviewProvider.m ../../Infrastructure/FCConfigStore.m ../../Infrastructure/FCIPCProtocol.m ../../Infrastructure/FCPreviewPayloadStore.m ../../Shared/FCModels.m
BetteriOSClipboardDaemon_CFLAGS = -fobjc-arc -I../.. $(FC_SCHEME_CFLAGS)
BetteriOSClipboardDaemon_FRAMEWORKS = Foundation CoreFoundation Security
include $(THEOS_MAKE_PATH)/tweak.mk
