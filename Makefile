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
