DEBUG = 0
FINALPACKAGE = 1

ARCHS = arm64e
TARGET := iphone:clang:16.5:16.5

include $(THEOS)/makefiles/common.mk

LIBRARY_NAME = photohide
photohide_FILES = PhotoHook.m
photohide_FRAMEWORKS = Foundation
photohide_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wno-incompatible-pointer-types -Wno-unused-variable -Wno-unused-function -Wno-nullability-completeness -Wno-int-conversion
photohide_INSTALL_PATH = /Library/MobileSubstrate/DynamicLibraries

include $(THEOS_MAKE_PATH)/library.mk

# library.mk 只把 dylib 放进 staging；Filter plist 需随包一起打入，显式补拷到安装路径。
internal-library-stage_::
	@mkdir -p "$(THEOS_STAGING_DIR)/Library/MobileSubstrate/DynamicLibraries"
	@cp layout/Library/MobileSubstrate/DynamicLibraries/photohide.plist "$(THEOS_STAGING_DIR)/Library/MobileSubstrate/DynamicLibraries/"
