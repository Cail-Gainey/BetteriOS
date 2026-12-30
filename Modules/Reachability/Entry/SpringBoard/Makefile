# 简单开关直接使用配置设施，不建立额外业务层。
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = BetteriOSReachability
BetteriOSReachability_FILES = Tweak.xm ../../Infrastructure/RDConfigStore.m
BetteriOSReachability_CFLAGS = -fobjc-arc -I../.. $(FC_SCHEME_CFLAGS)
BetteriOSReachability_FRAMEWORKS = Foundation CoreFoundation
include $(THEOS_MAKE_PATH)/tweak.mk
