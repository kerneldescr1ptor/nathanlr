# nathanlr — Theos build (Windows / TheosWin)
#
# Replaces the original Xcode/xcodebuild flow. Produces a .app that can be
# packaged into a .tipa (Payload/NathanLR.app).

export TARGET = iphone:clang:16.5:16.0
# Upstream only ever built the arm64 slice: the PAC signing macros in
# Header.h use inline asm statement expressions that do not compile when
# __arm64e__ is defined. arm64 apps run natively on arm64e devices.
export ARCHS = arm64

# The upstream Xcode project did not build with -Werror; a couple of legacy
# files (DumpDecrypted.m, mach_excServer.c) trip modern clang warnings. Keep
# the build usable rather than rewriting unrelated app-injection code.
export GO_EASY_ON_ME = 1

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = NathanLR

NathanLR_FILES = \
	usprebooter/main.m \
	usprebooter/util.m \
	usprebooter/CompatPrefs.m \
	usprebooter/troller.m \
	usprebooter/TDUtils.m \
	usprebooter/TDRootViewController.m \
	usprebooter/TSPresentationDelegate.m \
	usprebooter/DumpDecrypted.m \
	usprebooter/LSApplicationProxy+AltList.m \
	usprebooter/Exploits/TaskPortHaxxApp/TaskPortHaxxApp/runPac.m \
	usprebooter/Exploits/TaskPortHaxxApp/TaskPortHaxxApp/ProcessContext.m \
	usprebooter/Exploits/TaskPortHaxxApp/TaskPortHaxxApp/fake_bootstrap_server.m \
	usprebooter/Exploits/TaskPortHaxxApp/TaskPortHaxxApp/launch.m \
	usprebooter/Exploits/TaskPortHaxxApp/TaskPortHaxxApp/unarchive.m \
	usprebooter/Exploits/TaskPortHaxxApp/TaskPortHaxxApp/mach_excServer.c \
	usprebooter/UI/AppDelegate.m \
	usprebooter/UI/MainTabBarController.m \
	usprebooter/UI/Logger.m \
	usprebooter/UI/Tabs/Design.m \
	usprebooter/UI/Tabs/JailbreakViewController.m \
	usprebooter/UI/Tabs/ToolbarButton.m \
	usprebooter/UI/Tabs/OptionsViewController.m \
	usprebooter/UI/Tabs/ViewsInOptions/AboutViewController.m \
	usprebooter/UI/Tabs/ViewsInOptions/LicensesViewController.m

NathanLR_FRAMEWORKS = \
	UIKit \
	Foundation \
	CoreGraphics \
	QuartzCore \
	CoreServices \
	MobileCoreServices \
	IOKit

NathanLR_CFLAGS = \
	-fobjc-arc \
	-fmodules \
	-fcommon \
	-Wno-unused-variable \
	-Wno-unused-function \
	-Wno-unused-result \
	-Wno-deprecated-declarations \
	-Wno-format \
	-Wno-nullability-completeness \
	-Wno-incompatible-pointer-types \
	-Wno-incompatible-function-pointer-types \
	-Wno-implicit-function-declaration \
	-Wno-objc-method-access \
	-Wno-unguarded-availability \
	-Wno-unguarded-availability-new \
	-Wno-macro-redefined \
	-Iusprebooter \
	-Iusprebooter/UI \
	-Iusprebooter/UI/Tabs \
	-Iusprebooter/UI/Tabs/ViewsInOptions \
	-Iusprebooter/External/include \
	-Iusprebooter/External/include/libarchive \
	-Iusprebooter/Exploits/TaskPortHaxxApp/TaskPortHaxxApp

NathanLR_LDFLAGS = \
	usprebooter/External/lib/ct_bypass.a \
	usprebooter/External/lib/libchoma.a \
	usprebooter/External/lib/MobileContainerManager.tbd \
	-Lusprebooter/External/lib \
	-Wl,-undefined,dynamic_lookup

NathanLR_LIBRARIES = \
	archive \
	z

NathanLR_BUNDLE_NAME = NathanLR
NathanLR_INSTALL_PATH = /Applications
NathanLR_CODESIGN_FLAGS = -Susprebooter/usprebooter.entitlements

# Large payloads stay where they are in the tree; Theos copies each listed
# file into the root of NathanLR.app (matching Bundle.main.bundlePath usage).
NathanLR_RESOURCE_FILES = \
	usprebooter/bootstrap-nathanlr-iphoneos-arm64.tar.zst \
	usprebooter/ellekit.deb \
	usprebooter/sysfiles.deb \
	usprebooter/org.coolstar.sileo_2.5.1_iphoneos-arm64.deb \
	bins/merge_ent.plist \
	Resources/AppIcon60x60@2x.png \
	Resources/AppIcon60x60@3x.png \
	Resources/AppIcon76x76@2x~ipad.png \
	Resources/AppIcon83.5x83.5@2x~ipad.png \
	Resources/AppIcon1024.png \
	usprebooter/UI/Tabs/ViewsInOptions/Licenses/Markdownosaur.md \
	usprebooter/UI/Tabs/ViewsInOptions/Licenses/swift-markdown.md

include $(THEOS_MAKE_PATH)/application.mk
