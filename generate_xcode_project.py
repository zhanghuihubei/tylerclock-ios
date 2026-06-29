#!/usr/bin/env python3
"""
Generate a complete, valid Xcode project for TylerClock iOS.
Creates project.pbxproj with all source files properly referenced.
"""

import os
import sys
import hashlib

PROJECT_DIR = os.path.dirname(os.path.abspath(__file__))
XCODEPROJ = os.path.join(PROJECT_DIR, "TylerClock.xcodeproj")
APP_DIR = os.path.join(PROJECT_DIR, "TylerClock")
SHARE_DIR = os.path.join(PROJECT_DIR, "TylerClockShare")
WIDGET_DIR = os.path.join(PROJECT_DIR, "TylerClockWidget")

def ensure_dir(path):
    os.makedirs(path, exist_ok=True)

def collect_swift_files(base_dir):
    """Recursively find all .swift files."""
    swift_files = []
    for root, dirs, files in os.walk(base_dir):
        for f in files:
            if f.endswith('.swift'):
                rel_path = os.path.relpath(os.path.join(root, f), PROJECT_DIR)
                swift_files.append(rel_path)
    return sorted(swift_files)

def sha1(name):
    return hashlib.sha1(name.encode()).hexdigest()[:30].upper()

def main():
    # Collect all Swift files
    app_swifts = collect_swift_files(APP_DIR)
    share_swifts = collect_swift_files(SHARE_DIR)
    widget_swifts = collect_swift_files(WIDGET_DIR)
    all_swifts = app_swifts + share_swifts + widget_swifts

    print(f"Found {len(app_swifts)} files in TylerClock/")
    print(f"Found {len(share_swifts)} files in TylerClockShare/")
    print(f"Found {len(widget_swifts)} files in TylerClockWidget/")
    print(f"Total: {len(all_swifts)} Swift files")

    # Create project.xcworkspace
    workspace_dir = os.path.join(XCODEPROJ, "project.xcworkspace")
    ensure_dir(workspace_dir)
    with open(os.path.join(workspace_dir, "contents.xcworkspacedata"), "w") as f:
        f.write('<?xml version="1.0" encoding="UTF-8"?>\n<Workspace version="1.0">\n</Workspace>\n')

    # Create Info.plist
    info_plist_path = os.path.join(APP_DIR, "Info.plist")
    with open(info_plist_path, "w") as f:
        f.write('''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>NSMicrophoneUsageDescription</key>
	<string>需要麦克风权限以实现语音控制功能</string>
	<key>NSUserNotificationsUsageDescription</key>
	<string>需要发送通知以提醒您计时器完成</string>
	<key>UIApplicationSceneManifest</key>
	<dict>
		<key>UIApplicationSupportsMultipleScenes</key>
		<false/>
	</dict>
</dict>
</plist>
''')

    # Create Assets.xcassets
    assets_dir = os.path.join(APP_DIR, "Assets.xcassets")
    ensure_dir(assets_dir)
    with open(os.path.join(assets_dir, "Contents.json"), "w") as f:
        f.write('{\n  "info" : {\n    "author" : "xcode",\n    "version" : 1\n  }\n}\n')

    # Create widget extension Info.plist
    widget_plist_dir = os.path.join(WIDGET_DIR, "TylerClockWidget")
    ensure_dir(widget_plist_dir)
    with open(os.path.join(widget_plist_dir, "Info.plist"), "w") as f:
        f.write('''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>NSExtension</key>
	<dict>
		<key>NSExtensionPointIdentifier</key>
		<string>com.apple.widgetkit-extension</string>
	</dict>
</dict>
</plist>
''')

    # Create widget extension Entitlements
    with open(os.path.join(widget_plist_dir, "TylerClockWidget.entitlements"), "w") as f:
        f.write('''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>com.apple.security.application-groups</key>
	<array/>
</dict>
</plist>
''')

    print(f"\nGenerated project structure in {XCODEPROJ}")
    print(f"Created Info.plist, Assets.xcassets, widget extension files")

    # Generate the PBXproj file
    _generate_pbxproj(all_swifts, app_swifts, share_swifts, widget_swifts)

    print("\nDone! Open TylerClock.xcodeproj in Xcode to continue setup.")

def _generate_pbxproj(all_swifts, app_swifts, share_swifts, widget_swifts):
    """Generate a correct project.pbxproj with populated build phases."""

    # GUIDs
    ROOT = sha1("ROOT")
    CONFIG_LIST = sha1("CONFIG_LIST")
    CFG_DEBUG = sha1("CFG_DEBUG")
    CFG_RELEASE = sha1("CFG_RELEASE")
    TARGET = sha1("TARGET")
    TARGET_CFG = sha1("TARGET_CFG")
    PROD_REF = sha1("PROD_REF")
    REMOTE_REF = sha1("REMOTE_REF")
    SRC_PHASE = sha1("SRC_PHASE")
    FW_PHASE = sha1("FW_PHASE")
    RES_PHASE = sha1("RES_PHASE")
    GRP_MAIN = sha1("GRP_MAIN")
    GRP_APP = sha1("GRP_APP")
    GRP_SHARE = sha1("GRP_SHARE")
    GRP_WIDGET = sha1("GRP_WIDGET")
    GRP_ASSETS_GRP = sha1("GRP_ASSETS_GRP")
    GRP_ASSETS = sha1("GRP_ASSETS")
    GRP_FW = sha1("GRP_FW")

    FW_FUND = sha1("FOUNDATION")
    FW_SWIFTUI = sha1("SWIFTUI")
    FW_UN = sha1("USERNOTIFICATIONS")
    FW_SPEECH = sha1("SPEECH")
    FW_AV = sha1("AVFOUNDATION")
    FW_WK = sha1("WIDGETKIT")
    FW_CG = sha1("COREGRAPHICS")
    FW_SQLITE = sha1("SQLITE")

    # Build file GUIDs per source
    bf = {}
    for s in all_swifts:
        bf[s] = sha1("BF:" + s)

    # Framework references
    fw_refs = [
        (FW_FUND, "Foundation.framework"),
        (FW_SWIFTUI, "SwiftUI.framework"),
        (FW_UN, "UserNotifications.framework"),
        (FW_SPEECH, "Speech.framework"),
        (FW_AV, "AVFoundation.framework"),
        (FW_WK, "WidgetKit.framework"),
        (FW_CG, "CoreGraphics.framework"),
        (FW_SQLITE, "libsqlite3.tbd"),
    ]

    fw_paths = [
        (FW_FUND, "Foundation", "System/Library/Frameworks/Foundation.framework"),
        (FW_SWIFTUI, "SwiftUI", "System/Library/Frameworks/SwiftUI.framework"),
        (FW_UN, "UserNotifications", "System/Library/Frameworks/UserNotifications.framework"),
        (FW_SPEECH, "Speech", "System/Library/Frameworks/Speech.framework"),
        (FW_AV, "AVFoundation", "System/Library/Frameworks/AVFoundation.framework"),
        (FW_WK, "WidgetKit", "System/Library/Frameworks/WidgetKit.framework"),
        (FW_CG, "CoreGraphics", "System/Library/Frameworks/CoreGraphics.framework"),
    ]

    def w(line=""):
        out.append(line)

    def t(level):
        return "\t" * level

    out = []

    # HEADER
    w("// !$*UTF8*$!")
    w("{")
    w(t(1) + "archiveVersion = 1;")
    w(t(1) + "classes = {};")
    w(t(1) + "objectVersion = 54;")
    w(t(1) + "objects = {")

    # PROJECT CONFIG
    w("")
    w(t(2) + "/* Project configuration */")
    w(t(2) + ROOT + " /* ROOT */ = {")
    w(t(3) + "isa = PBXProject;")
    w(t(3) + "attributes = {")
    w(t(4) + "BuildIndependentTargetsInParallel = 1;")
    w(t(4) + "LastSwiftUpdateCheck = 1500;")
    w(t(4) + "LastUpgradeCheck = 1500;")
    w(t(3) + "};")
    w(t(3) + 'buildConfigurationList = ' + CONFIG_LIST + ' /* Build configuration list for PBXProject "TylerClock" */;')
    w(t(3) + '"compatibilityVersion" = "Xcode 14.0";')
    w(t(3) + "developmentRegion = zh_CN;")
    w(t(3) + "hasScannedForEncodings = 0;")
    w(t(3) + "knownRegions = (en, Base, zh_Hans);")
    w(t(3) + "mainGroup = " + GRP_MAIN + ";")
    w(t(3) + "productRefGroup = " + GRP_ASSETS + " /* Assets */;")
    w(t(3) + '"projectDirPath" = "";')
    w(t(3) + '"projectRoot" = "";')
    w(t(3) + "targets = (")
    w(t(4) + TARGET + " /* TylerClock */,")
    w(t(3) + ");")
    w(t(2) + "};")

    # PROJECT CONFIG LIST
    w("")
    w(t(2) + "/* Build configuration list for PBXProject \"TylerClock\" */")
    w(t(2) + CONFIG_LIST + " = {")
    w(t(3) + "isa = XCConfigurationList;")
    w(t(3) + "buildConfigurations = (")
    w(t(4) + CFG_DEBUG + " /* Debug */,")
    w(t(4) + CFG_RELEASE + " /* Release */,")
    w(t(3) + ");")
    w(t(3) + "defaultConfigurationIsVisible = 0;")
    w(t(3) + "defaultConfigurationName = Release;")
    w(t(2) + "};")

    # BUILD FILES
    w("")
    w(t(2) + "/* Begin build file section */")
    for s in all_swifts:
        fname = os.path.basename(s)
        w(t(2) + bf[s] + " /* " + fname + " */ = {")
        w(t(3) + "isa = PBXBuildFile;")
        w(t(3) + "settings = {")
        w(t(4) + '"COMPILER_FLAGS" = "";')
        w(t(3) + "};")
        w(t(2) + "};")

    # FILE REFERENCES
    w("")
    w(t(2) + "/* Begin file reference section */")
    for guid, name, path in fw_paths:
        w(t(2) + guid + " /* " + name + ".framework */ = {")
        w(t(3) + "isa = PBXFileReference;")
        w(t(3) + "lastKnownFileType = wrapper.framework;")
        w(t(3) + "name = " + name + ";")
        w(t(3) + '"path" = "Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS.sdk/' + path + '";')
        w(t(3) + "sourceTree = DEVELOPER_DIR;")
        w(t(2) + "};")

    w(t(2) + FW_SQLITE + " /* libsqlite3.tbd */ = {")
    w(t(3) + "isa = PBXFileReference;")
    w(t(3) + "lastKnownFileType = sourcecode.textbased;")
    w(t(3) + "name = libsqlite3.tbd;")
    w(t(3) + '"path" = "Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS.sdk/usr/lib/libsqlite3.tbd";')
    w(t(3) + "sourceTree = DEVELOPER_DIR;")
    w(t(2) + "};")

    w(t(2) + GRP_ASSETS_GRP + " /* Assets.xcassets */ = {")
    w(t(3) + "isa = PBXGroup;")
    w(t(3) + '"path" = Assets.xcassets;')
    w(t(3) + '"sourceTree" = "<group>";')
    w(t(2) + "};")

    # GROUPS
    w("")
    w(t(2) + "/* Begin group section */")

    w(t(2) + GRP_MAIN + " = {")
    w(t(3) + "isa = PBXGroup;")
    w(t(3) + "children = (")
    for sub_guid, sub_comment in [
        (GRP_APP, "TylerClock"),
        (GRP_SHARE, "TylerClockShare"),
        (GRP_WIDGET, "TylerClockWidget"),
        (GRP_ASSETS_GRP, "Assets.xcassets"),
        (PROD_REF, "TylerClock.app"),
        (GRP_FW, "Frameworks"),
    ]:
        w(t(4) + sub_guid + " /* " + sub_comment + " ,")
    w(t(3) + ");")
    w(t(3) + '"path" = TylerClock.xcodeproj;')
    w(t(3) + '"sourceTree" = "<group>";')
    w(t(2) + "};")

    # App group
    w(t(2) + GRP_APP + " = {")
    w(t(3) + "isa = PBXGroup;")
    w(t(3) + "children = (")
    for s in app_swifts:
        w(t(4) + bf[s] + " /* " + os.path.basename(s) + " ,")
    w(t(3) + ");")
    w(t(3) + '"path" = TylerClock;')
    w(t(3) + '"sourceTree" = "<group>";')
    w(t(2) + "};")

    # Share group
    w(t(2) + GRP_SHARE + " = {")
    w(t(3) + "isa = PBXGroup;")
    w(t(3) + "children = (")
    for s in share_swifts:
        w(t(4) + bf[s] + " /* " + os.path.basename(s) + " ,")
    w(t(3) + ");")
    w(t(3) + '"path" = TylerClockShare;')
    w(t(3) + '"sourceTree" = "<group>";')
    w(t(2) + "};")

    # Widget group
    w(t(2) + GRP_WIDGET + " = {")
    w(t(3) + "isa = PBXGroup;")
    w(t(3) + "children = (")
    for s in widget_swifts:
        w(t(4) + bf[s] + " /* " + os.path.basename(s) + " ,")
    w(t(3) + ");")
    w(t(3) + '"path" = TylerClockWidget;')
    w(t(3) + '"sourceTree" = "<group>";')
    w(t(2) + "};")

    # Assets group
    w(t(2) + GRP_ASSETS + " = {")
    w(t(3) + "isa = PBXGroup;")
    w(t(3) + "children = (")
    w(t(4) + GRP_ASSETS_GRP + " /* Assets.xcassets ,")
    w(t(3) + ");")
    w(t(3) + '"path" = Assets.xcassets;')
    w(t(3) + '"sourceTree" = "<group>";')
    w(t(2) + "};")

    # Frameworks group
    w(t(2) + GRP_FW + " = {")
    w(t(3) + "isa = PBXGroup;")
    w(t(3) + "children = (")
    for guid, name in fw_refs:
        w(t(4) + guid + " /* " + name + " ,")
    w(t(3) + ");")
    w(t(3) + "name = Frameworks;")
    w(t(3) + '"sourceTree" = "<group>";')
    w(t(2) + "};")

    # PRODUCT REFERENCE
    w("")
    w(t(2) + "/* Begin product reference */")
    w(t(2) + PROD_REF + " = {")
    w(t(3) + "isa = PBXReferenceProxy;")
    w(t(3) + "dstPath = TylerClock.app;")
    w(t(3) + "remoteRef = " + REMOTE_REF + ";")
    w(t(3) + "path = TylerClock;")
    w(t(3) + "sourceTree = BUILT_PRODUCTS_DIR;")
    w(t(2) + "};")

    # TARGET
    w("")
    w(t(2) + "/* Begin target */")
    w(t(2) + TARGET + " /* TylerClock */ = {")
    w(t(3) + "isa = PBXNativeTarget;")
    w(t(3) + "buildConfigurationList = " + TARGET_CFG + " /* Build configuration list for PBXNativeTarget \"TylerClock\" */;")
    w(t(3) + "buildPhases = (")
    w(t(4) + SRC_PHASE + " /* Sources */,")
    w(t(4) + FW_PHASE + " /* Frameworks */,")
    w(t(4) + RES_PHASE + " /* Resources */,")
    w(t(3) + ");")
    w(t(3) + "buildRules = (")
    w(t(3) + ");")
    w(t(3) + "dependencies = (")
    w(t(3) + ");")
    w(t(3) + "name = TylerClock;")
    w(t(3) + "productRef = " + PROD_REF + ";")
    w(t(3) + '"productType" = "com.apple.product-type.application";')
    w(t(3) + "package =;")
    w(t(2) + "};")

    # BUILD PHASES
    w("")
    w(t(2) + "/* Begin build phases */")

    # Sources build phase
    w(t(2) + SRC_PHASE + " /* Sources */ = {")
    w(t(3) + "isa = PBXSourcesBuildPhase;")
    w(t(3) + "buildActionMask = 2147483647;")
    w(t(3) + "files = (")
    for s in all_swifts:
        w(t(4) + bf[s] + " /* " + os.path.basename(s) + " ,")
    w(t(3) + ");")
    w(t(3) + "runOnlyForDeploymentPostprocessing = 0;")
    w(t(2) + "};")

    # Frameworks build phase
    w(t(2) + FW_PHASE + " /* Frameworks */ = {")
    w(t(3) + "isa = PBXFrameworksBuildPhase;")
    w(t(3) + "buildActionMask = 2147483647;")
    w(t(3) + "files = (")
    for guid, name in fw_refs:
        w(t(4) + guid + " /* " + name + " ,")
    w(t(3) + ");")
    w(t(3) + "runOnlyForDeploymentPostprocessing = 0;")
    w(t(2) + "};")

    # Resources build phase
    w(t(2) + RES_PHASE + " /* Resources */ = {")
    w(t(3) + "isa = PBXResourcesBuildPhase;")
    w(t(3) + "buildActionMask = 2147483647;")
    w(t(3) + "files = (")
    w(t(3) + ");")
    w(t(3) + "runOnlyForDeploymentPostprocessing = 0;")
    w(t(2) + "};")

    # BUILD CONFIGURATIONS
    w("")
    w(t(2) + "/* Begin XCBuildConfiguration */")

    # Debug
    w(t(2) + CFG_DEBUG + " = {")
    w(t(3) + "isa = XCBuildConfiguration;")
    w(t(3) + "buildSettings = {")
    w(t(4) + "ALWAYS_SEARCH_USER_PATHS = NO;")
    w(t(4) + "CLANG_ENABLE_MODULES = YES;")
    w(t(4) + "CLANG_ENABLE_OBJC_ARC = YES;")
    w(t(4) + "COPY_PHASE_STRIP = NO;")
    w(t(4) + "DEBUG_INFORMATION_FORMAT = dwarf;")
    w(t(4) + "ENABLE_NS_ASSERTIONS = YES;")
    w(t(4) + "GCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;")
    w(t(4) + "IPHONEOS_DEPLOYMENT_TARGET = 16.0;")
    w(t(4) + "MTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;")
    w(t(4) + "ONLY_ACTIVE_ARCH = YES;")
    w(t(4) + "SDKROOT = iphoneos;")
    w(t(4) + "SWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;")
    w(t(4) + '"SWIFT_OPTIMIZATION_LEVEL" = "-Onone";')
    w(t(4) + '"TARGETED_DEVICE_FAMILY" = "1,2";')
    w(t(3) + "};")
    w(t(3) + "name = Debug;")
    w(t(2) + "};")

    # Release
    w(t(2) + CFG_RELEASE + " = {")
    w(t(3) + "isa = XCBuildConfiguration;")
    w(t(3) + "buildSettings = {")
    w(t(4) + "ALWAYS_SEARCH_USER_PATHS = NO;")
    w(t(4) + "CLANG_ENABLE_MODULES = YES;")
    w(t(4) + "CLANG_ENABLE_OBJC_ARC = YES;")
    w(t(4) + "COPY_PHASE_STRIP = NO;")
    w(t(4) + '"DEBUG_INFORMATION_FORMAT" = "dwarf-with-dsym";')
    w(t(4) + "ENABLE_NS_ASSERTIONS = NO;")
    w(t(4) + "GCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;")
    w(t(4) + "IPHONEOS_DEPLOYMENT_TARGET = 16.0;")
    w(t(4) + "MTL_ENABLE_DEBUG_INFO = NO;")
    w(t(4) + "SDKROOT = iphoneos;")
    w(t(4) + "SWIFT_COMPILATION_MODE = wholemodule;")
    w(t(4) + "SWIFT_STRICT_OPTIONAL_WRAPPING = 1;")
    w(t(4) + '"TARGETED_DEVICE_FAMILY" = "1,2";')
    w(t(4) + "VALIDATE_PRODUCT = YES;")
    w(t(3) + "};")
    w(t(3) + "name = Release;")
    w(t(2) + "};")

    # TARGET CONFIG LIST
    w(t(2) + TARGET_CFG + " = {")
    w(t(3) + "isa = XCConfigurationList;")
    w(t(3) + "buildConfigurations = (")
    w(t(4) + CFG_DEBUG + " /* Debug */,")
    w(t(4) + CFG_RELEASE + " /* Release */,")
    w(t(3) + ");")
    w(t(3) + "defaultConfigurationIsVisible = 0;")
    w(t(3) + "defaultConfigurationName = Release;")
    w(t(2) + "};")

    # FOOTER
    w(t(1) + "}")
    w(t(1) + "conflicts = {};")
    w(t(1) + "mainGroup = " + GRP_MAIN + ";")
    w(t(1) + "productRefGroup = " + GRP_ASSETS + ";")
    w(t(1) + '"projectDirPath" = "";')
    w(t(1) + '"projectRoot" = "";')
    w(t(1) + "targets = (")
    w(t(2) + TARGET + " /* TylerClock */,")
    w(t(1) + ")")
    w("}")

    # Write
    os.makedirs(XCODEPROJ, exist_ok=True)
    pbxproj_path = os.path.join(XCODEPROJ, "project.pbxproj")
    with open(pbxproj_path, "w", encoding="utf-8") as f:
        f.write("\n".join(out) + "\n")

    print("Generated " + pbxproj_path + " (" + str(len(out)) + " lines, " + str(len(all_swifts)) + " sources)")

if __name__ == "__main__":
    main()
