#!/usr/bin/env python3
"""Genereert Splitr.xcodeproj (Xcode 16+, gesynchroniseerde mappen).

Draai vanuit de repo-root:  python3 tools/generate_xcodeproj.py
Bestanden in de mappen Splitr/, Shared/, SplitrWatch/, SplitrWidget/ en
SplitrShare/ worden door Xcode automatisch opgepikt; alleen bij nieuwe
targets of build settings hoeft dit script opnieuw te draaien.
"""
import hashlib
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROJ = os.path.join(ROOT, "Splitr.xcodeproj")

TEAM = "EU3UY476T6"
VERSION = "1.0.0"
BUILD = "2"
BUNDLE = "app.lrvdlinden.splitr"


def oid(*parts):
    return hashlib.md5("/".join(parts).encode()).hexdigest()[:24].upper()


def q(v):
    """Quote a pbxproj value when needed."""
    s = str(v)
    safe = all(c.isalnum() or c in "._/$" for c in s) and s != ""
    return s if safe else '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def render(value, indent):
    pad = "\t" * indent
    if isinstance(value, dict):
        out = "{\n"
        for k, v in value.items():
            out += f"{pad}\t{q(k)} = {render(v, indent + 1)};\n"
        return out + pad + "}"
    if isinstance(value, list):
        out = "(\n"
        for v in value:
            out += f"{pad}\t{render(v, indent + 1)},\n"
        return out + pad + ")"
    return q(value)


objects = {}


def add(isa, key, **fields):
    i = oid(isa, key)
    objects[i] = {"isa": isa, **fields}
    return i


PROJECT_ID = oid("project")

# ---------- products ----------
products = {
    "Splitr": ("Splitr.app", "wrapper.application"),
    "SplitrWatch": ("SplitrWatch.app", "wrapper.application"),
    "SplitrWidget": ("SplitrWidget.appex", "wrapper.app-extension"),
    "SplitrShare": ("SplitrShare.appex", "wrapper.app-extension"),
}
product_refs = {
    name: add("PBXFileReference", "product-" + name, explicitFileType=ftype,
              includeInIndex="0", path=path, sourceTree="BUILT_PRODUCTS_DIR")
    for name, (path, ftype) in products.items()
}

# ---------- synchronized folders ----------
sync = {
    name: add("PBXFileSystemSynchronizedRootGroup", "sync-" + name, path=name, sourceTree="<group>")
    for name in ["Splitr", "Shared", "SplitrWatch", "SplitrWidget", "SplitrShare", "Config"]
}

products_group = add("PBXGroup", "products", children=list(product_refs.values()),
                     name="Products", sourceTree="<group>")
main_group = add("PBXGroup", "main", children=[sync[n] for n in
                 ["Splitr", "Shared", "SplitrWatch", "SplitrWidget", "SplitrShare", "Config"]] + [products_group],
                 sourceTree="<group>")


def configs(key, debug, release):
    d = add("XCBuildConfiguration", key + "-debug", buildSettings=debug, name="Debug")
    r = add("XCBuildConfiguration", key + "-release", buildSettings=release, name="Release")
    return add("XCConfigurationList", key, buildConfigurations=[d, r],
               defaultConfigurationIsVisible="0", defaultConfigurationName="Release")


common = {
    "ALWAYS_SEARCH_USER_PATHS": "NO",
    "ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS": "YES",
    "CLANG_ANALYZER_NONNULL": "YES",
    "CLANG_CXX_LANGUAGE_STANDARD": "gnu++20",
    "CLANG_ENABLE_MODULES": "YES",
    "CLANG_ENABLE_OBJC_ARC": "YES",
    "CLANG_ENABLE_OBJC_WEAK": "YES",
    "CLANG_WARN_DOCUMENTATION_COMMENTS": "YES",
    "CLANG_WARN_UNGUARDED_AVAILABILITY": "YES_AGGRESSIVE",
    "COPY_PHASE_STRIP": "NO",
    "ENABLE_STRICT_OBJC_MSGSEND": "YES",
    "ENABLE_USER_SCRIPT_SANDBOXING": "YES",
    "GCC_C_LANGUAGE_STANDARD": "gnu17",
    "GCC_NO_COMMON_BLOCKS": "YES",
    "LOCALIZATION_PREFERS_STRING_CATALOGS": "YES",
    "MTL_FAST_MATH": "YES",
    "SWIFT_EMIT_LOC_STRINGS": "YES",
}
proj_debug = {**common,
              "DEBUG_INFORMATION_FORMAT": "dwarf",
              "ENABLE_TESTABILITY": "YES",
              "GCC_DYNAMIC_NO_PIC": "NO",
              "GCC_OPTIMIZATION_LEVEL": "0",
              "GCC_PREPROCESSOR_DEFINITIONS": ["DEBUG=1", "$(inherited)"],
              "MTL_ENABLE_DEBUG_INFO": "INCLUDE_SOURCE",
              "ONLY_ACTIVE_ARCH": "YES",
              "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG $(inherited)",
              "SWIFT_OPTIMIZATION_LEVEL": "-Onone"}
proj_release = {**common,
                "DEBUG_INFORMATION_FORMAT": "dwarf-with-dsym",
                "ENABLE_NS_ASSERTIONS": "NO",
                "MTL_ENABLE_DEBUG_INFO": "NO",
                "SWIFT_COMPILATION_MODE": "wholemodule",
                "VALIDATE_PRODUCT": "YES"}
project_configs = configs("project-configs", proj_debug, proj_release)

identity = {
    "CODE_SIGN_STYLE": "Automatic",
    "DEVELOPMENT_TEAM": TEAM,
    "MARKETING_VERSION": VERSION,
    "CURRENT_PROJECT_VERSION": BUILD,
    "GENERATE_INFOPLIST_FILE": "YES",
    "INFOPLIST_KEY_CFBundleDisplayName": "Splitr",
    "INFOPLIST_KEY_LSApplicationCategoryType": "public.app-category.finance",
    "INFOPLIST_KEY_ITSAppUsesNonExemptEncryption": "NO",
    "PRODUCT_NAME": "$(TARGET_NAME)",
    "SWIFT_VERSION": "5.0",
    "ENABLE_PREVIEWS": "YES",
    "SWIFT_EMIT_LOC_STRINGS": "YES",
}

target_settings = {
    "Splitr": {**identity,
               "SDKROOT": "iphoneos",
               "IPHONEOS_DEPLOYMENT_TARGET": "17.0",
               "TARGETED_DEVICE_FAMILY": "1,2",
               "SUPPORTS_MACCATALYST": "NO",
               "SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD": "NO",
               "SUPPORTS_XR_DESIGNED_FOR_IPHONE_IPAD": "NO",
               "PRODUCT_BUNDLE_IDENTIFIER": BUNDLE,
               "INFOPLIST_FILE": "Config/Splitr-Info.plist",
               "CODE_SIGN_ENTITLEMENTS": "Config/Splitr.entitlements",
               "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
               "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME": "AccentColor",
               "INFOPLIST_KEY_UIApplicationSceneManifest_Generation": "YES",
               "INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents": "YES",
               "INFOPLIST_KEY_NSCameraUsageDescription": "Splitr uses the camera to scan your receipt.",
               "INFOPLIST_KEY_NSFaceIDUsageDescription": "Splitr uses Face ID to lock the app.",
               "INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone": "UIInterfaceOrientationPortrait",
               "INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad": "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight",
               "LD_RUNPATH_SEARCH_PATHS": ["$(inherited)", "@executable_path/Frameworks"]},
    "SplitrWatch": {**identity,
                    "SDKROOT": "watchos",
                    "WATCHOS_DEPLOYMENT_TARGET": "10.0",
                    "TARGETED_DEVICE_FAMILY": "4",
                    "SKIP_INSTALL": "YES",
                    "PRODUCT_BUNDLE_IDENTIFIER": BUNDLE + ".watchkitapp",
                    "INFOPLIST_FILE": "Config/SplitrWatch-Info.plist",
                    "CODE_SIGN_ENTITLEMENTS": "Config/SplitrWatch.entitlements",
                    "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
                    "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME": "AccentColor",
                    "INFOPLIST_KEY_WKCompanionAppBundleIdentifier": BUNDLE,
                    "INFOPLIST_KEY_WKRunsIndependentlyOfCompanionApp": "NO",
                    "INFOPLIST_KEY_UISupportedInterfaceOrientations": "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown",
                    "LD_RUNPATH_SEARCH_PATHS": ["$(inherited)", "@executable_path/Frameworks"]},
    "SplitrWidget": {**identity,
                     "SDKROOT": "iphoneos",
                     "IPHONEOS_DEPLOYMENT_TARGET": "17.0",
                     "TARGETED_DEVICE_FAMILY": "1,2",
                     "SKIP_INSTALL": "YES",
                     "APPLICATION_EXTENSION_API_ONLY": "YES",
                     "PRODUCT_BUNDLE_IDENTIFIER": BUNDLE + ".widget",
                     "INFOPLIST_FILE": "Config/SplitrWidget-Info.plist",
                     "CODE_SIGN_ENTITLEMENTS": "Config/SplitrWidget.entitlements",
                     "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME": "AccentColor",
                     "ASSETCATALOG_COMPILER_WIDGET_BACKGROUND_COLOR_NAME": "WidgetBackground",
                     "LD_RUNPATH_SEARCH_PATHS": ["$(inherited)", "@executable_path/Frameworks",
                                                 "@executable_path/../../Frameworks"]},
    "SplitrShare": {**identity,
                    "SDKROOT": "iphoneos",
                    "IPHONEOS_DEPLOYMENT_TARGET": "17.0",
                    "TARGETED_DEVICE_FAMILY": "1,2",
                    "SKIP_INSTALL": "YES",
                    "APPLICATION_EXTENSION_API_ONLY": "YES",
                    "PRODUCT_BUNDLE_IDENTIFIER": BUNDLE + ".share",
                    "INFOPLIST_FILE": "Config/SplitrShare-Info.plist",
                    "CODE_SIGN_ENTITLEMENTS": "Config/SplitrShare.entitlements",
                    "LD_RUNPATH_SEARCH_PATHS": ["$(inherited)", "@executable_path/Frameworks",
                                                "@executable_path/../../Frameworks"]},
}

product_types = {
    "Splitr": "com.apple.product-type.application",
    "SplitrWatch": "com.apple.product-type.application",
    "SplitrWidget": "com.apple.product-type.app-extension",
    "SplitrShare": "com.apple.product-type.app-extension",
}
folders = {
    "Splitr": ["Splitr", "Shared"],
    "SplitrWatch": ["SplitrWatch", "Shared"],
    "SplitrWidget": ["SplitrWidget", "Shared"],
    "SplitrShare": ["SplitrShare", "Shared"],
}

targets = {}
for name in ["SplitrWatch", "SplitrWidget", "SplitrShare", "Splitr"]:
    tid = oid("target", name)
    targets[name] = tid

for name, tid in targets.items():
    s = target_settings[name]
    debug = {**s}
    release = {**s}
    cfg = configs("target-configs-" + name, debug, release)
    phases = [
        add("PBXSourcesBuildPhase", "sources-" + name, buildActionMask="2147483647", files=[],
            runOnlyForDeploymentPostprocessing="0"),
        add("PBXFrameworksBuildPhase", "frameworks-" + name, buildActionMask="2147483647", files=[],
            runOnlyForDeploymentPostprocessing="0"),
        add("PBXResourcesBuildPhase", "resources-" + name, buildActionMask="2147483647", files=[],
            runOnlyForDeploymentPostprocessing="0"),
    ]
    deps = []
    if name == "Splitr":
        ext_files = []
        for ext in ["SplitrWidget", "SplitrShare"]:
            ext_files.append(add("PBXBuildFile", "embed-" + ext, fileRef=product_refs[ext],
                                 settings={"ATTRIBUTES": ["RemoveHeadersOnCopy"]}))
        phases.append(add("PBXCopyFilesBuildPhase", "embed-extensions", buildActionMask="2147483647",
                          dstPath="", dstSubfolderSpec="13", files=ext_files,
                          name="Embed Foundation Extensions", runOnlyForDeploymentPostprocessing="0"))
        watch_file = add("PBXBuildFile", "embed-SplitrWatch", fileRef=product_refs["SplitrWatch"],
                         settings={"ATTRIBUTES": ["RemoveHeadersOnCopy"]})
        phases.append(add("PBXCopyFilesBuildPhase", "embed-watch", buildActionMask="2147483647",
                          dstPath="$(CONTENTS_FOLDER_PATH)/Watch", dstSubfolderSpec="16",
                          files=[watch_file], name="Embed Watch Content",
                          runOnlyForDeploymentPostprocessing="0"))
        for dep in ["SplitrWatch", "SplitrWidget", "SplitrShare"]:
            proxy = add("PBXContainerItemProxy", "proxy-" + dep, containerPortal=PROJECT_ID,
                        proxyType="1", remoteGlobalIDString=targets[dep], remoteInfo=dep)
            deps.append(add("PBXTargetDependency", "dep-" + dep, target=targets[dep], targetProxy=proxy))
    objects[tid] = {
        "isa": "PBXNativeTarget",
        "buildConfigurationList": cfg,
        "buildPhases": phases,
        "buildRules": [],
        "dependencies": deps,
        "fileSystemSynchronizedGroups": [sync[f] for f in folders[name]],
        "name": name,
        "packageProductDependencies": [],
        "productName": name,
        "productReference": product_refs[name],
        "productType": product_types[name],
    }

objects[PROJECT_ID] = {
    "isa": "PBXProject",
    "attributes": {
        "BuildIndependentTargetsInParallel": "1",
        "LastSwiftUpdateCheck": "1600",
        "LastUpgradeCheck": "1600",
        "TargetAttributes": {targets[n]: {"CreatedOnToolsVersion": "16.0"} for n in targets},
    },
    "buildConfigurationList": project_configs,
    "developmentRegion": "en",
    "hasScannedForEncodings": "0",
    "knownRegions": ["en", "nl", "fr", "Base"],
    "mainGroup": main_group,
    "minimizedProjectReferenceProxies": "1",
    "preferredProjectObjectVersion": "77",
    "productRefGroup": products_group,
    "projectDirPath": "",
    "projectRoot": "",
    "targets": [targets["Splitr"], targets["SplitrWatch"], targets["SplitrWidget"], targets["SplitrShare"]],
}

# ---------- write ----------
order = ["PBXBuildFile", "PBXContainerItemProxy", "PBXCopyFilesBuildPhase", "PBXFileReference",
         "PBXFileSystemSynchronizedRootGroup", "PBXFrameworksBuildPhase", "PBXGroup", "PBXNativeTarget",
         "PBXProject", "PBXResourcesBuildPhase", "PBXSourcesBuildPhase", "PBXTargetDependency",
         "XCBuildConfiguration", "XCConfigurationList"]
lines = ["// !$*UTF8*$!", "{", "\tarchiveVersion = 1;", "\tclasses = {\n\t};", "\tobjectVersion = 77;",
         "\tobjects = {", ""]
for isa in order:
    ids = sorted(i for i, o in objects.items() if o["isa"] == isa)
    if not ids:
        continue
    lines.append(f"/* Begin {isa} section */")
    for i in ids:
        lines.append(f"\t\t{i} = {render(objects[i], 2)};")
    lines.append(f"/* End {isa} section */")
    lines.append("")
lines += ["\t};", f"\trootObject = {PROJECT_ID};", "}", ""]

os.makedirs(PROJ, exist_ok=True)
with open(os.path.join(PROJ, "project.pbxproj"), "w") as f:
    f.write("\n".join(lines))

# ---------- shared schemes ----------
def scheme(name, buildable, launch_target, extra_build=()):
    entries = ""
    for t in (launch_target, *extra_build):
        entries += f"""
         <BuildActionEntry buildForTesting = "YES" buildForRunning = "YES" buildForProfiling = "YES" buildForArchiving = "YES" buildForAnalyzing = "YES">
            <BuildableReference BuildableIdentifier = "primary" BlueprintIdentifier = "{targets[t]}" BuildableName = "{products[t][0]}" BlueprintName = "{t}" ReferencedContainer = "container:Splitr.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>"""
    ref = f"""<BuildableReference BuildableIdentifier = "primary" BlueprintIdentifier = "{targets[launch_target]}" BuildableName = "{products[launch_target][0]}" BlueprintName = "{launch_target}" ReferencedContainer = "container:Splitr.xcodeproj">
            </BuildableReference>"""
    return f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion = "1600" version = "1.7">
   <BuildAction parallelizeBuildables = "YES" buildImplicitDependencies = "YES">
      <BuildActionEntries>{entries}
      </BuildActionEntries>
   </BuildAction>
   <TestAction buildConfiguration = "Debug" selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv = "YES">
   </TestAction>
   <LaunchAction buildConfiguration = "Debug" selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle = "0" useCustomWorkingDirectory = "NO" ignoresPersistentStateOnLaunch = "NO" debugDocumentVersioning = "YES" debugServiceExtension = "internal" allowLocationSimulation = "YES">
      <BuildableProductRunnable runnableDebuggingMode = "0">
            {ref}
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction buildConfiguration = "Release" shouldUseLaunchSchemeArgsEnv = "YES" savedToolIdentifier = "" useCustomWorkingDirectory = "NO" debugDocumentVersioning = "YES">
   </ProfileAction>
   <AnalyzeAction buildConfiguration = "Debug">
   </AnalyzeAction>
   <ArchiveAction buildConfiguration = "Release" revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
"""


sdir = os.path.join(PROJ, "xcshareddata", "xcschemes")
os.makedirs(sdir, exist_ok=True)
with open(os.path.join(sdir, "Splitr.xcscheme"), "w") as f:
    f.write(scheme("Splitr", None, "Splitr"))
with open(os.path.join(sdir, "SplitrWatch.xcscheme"), "w") as f:
    f.write(scheme("SplitrWatch", None, "SplitrWatch"))
print("Splitr.xcodeproj gegenereerd")
