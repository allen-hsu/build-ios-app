#!/usr/bin/env python3
"""Makes an Xcode project without opening Xcode and without any other tool.

  python3 new_project.py "Name" com.example.name [--folder .] [--purchase 2.99] [--ipad]

Name: letters and digits, it becomes the name of the target. The name under the icon is APP_NAME in Support/App.xcconfig.
Run it again at any time, for example to add --purchase. It writes the project file and the scheme anew,
never touches a file that is already there, and does not bring back a starter file that you deleted.
"""
import argparse, hashlib, json, pathlib, re, shutil, sys

ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
ap.add_argument("name"); ap.add_argument("identifier")
ap.add_argument("--folder", default=".")
ap.add_argument("--purchase", metavar="PRICE", help="adds a one-time purchase with a test shop, in dollars")
ap.add_argument("--ipad", action="store_true", help="iPhone and iPad; the store then wants iPad pictures, too")
a = ap.parse_args()
if not re.fullmatch(r"[A-Za-z][A-Za-z0-9]*", a.name): sys.exit("The name needs letters and digits only. Put the full name into APP_NAME later.")
if not re.fullmatch(r"[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+", a.identifier): sys.exit("The identifier looks like com.example.name")
if a.purchase and not re.fullmatch(r"\d+(\.\d\d)?", a.purchase): sys.exit("The price looks like 2.99")

N, root = a.name, pathlib.Path(a.folder).resolve()
skill = pathlib.Path(__file__).resolve().parent.parent
root.mkdir(parents=True, exist_ok=True)

# ---- files to start with
def put(source, target):
    t = root / target
    if t.exists(): return
    t.parent.mkdir(parents=True, exist_ok=True)
    s = source.read_bytes()
    if source.suffix != ".png":
        s = s.decode().replace("__NAME__", N).replace("__ID__", a.identifier).replace("__PRICE__", a.purchase or "").encode()
    t.write_bytes(s); print("new:", target)

before = root / f"{N}.xcodeproj/project.pbxproj"
again = before.exists()
if again and '"TARGETED_DEVICE_FAMILY" = "1,2"' in before.read_text("utf8"): a.ipad = True
SHOP = {"Shop.swift", "PurchaseTests.swift", "Purchase.storekit"}
for f in sorted((skill / "assets").rglob("*")):
    if f.is_dir() or f.name == ".DS_Store" or (f.name in SHOP and not a.purchase): continue
    if again and (f.name not in SHOP or any(any((root / d).rglob(f.name)) for d in ("App", "Tests"))): continue
    put(f, str(f.relative_to(skill / "assets")).replace("__NAME__", N).replace("dot-gitignore", ".gitignore"))
for f in ("ios.sh", "sheet.swift", "strings.py"): put(skill / "scripts" / f, f"scripts/{f}")

# ---- the project file. App, Core, Tests and UITests are synced folders: a new file in them belongs to its target by itself
objects = {}
def key(name): return hashlib.md5(name.encode()).hexdigest()[:24].upper()
def add(name, isa, /, **kw): objects[key(name)] = {"isa": isa, **kw}; return key(name)
def text(v, d=0):
    t = "\t" * d
    if isinstance(v, dict): return "{\n" + "".join(f"{t}\t{json.dumps(k)} = {text(x, d + 1)};\n" for k, x in v.items()) + t + "}"
    if isinstance(v, list): return "(\n" + "".join(f"{t}\t{text(x, d + 1)},\n" for x in v) + t + ")"
    return json.dumps(str(v), ensure_ascii=False)

def configurations(name, both, debug={}, release={}, base=None):
    ids = []
    for c, extra in (("Debug", debug), ("Release", release)):
        kw = {"name": c, "buildSettings": {**both, **extra}}
        if base: kw["baseConfigurationReference"] = base
        ids.append(add(f"{name} {c}", "XCBuildConfiguration", **kw))
    return add(f"{name} list", "XCConfigurationList", buildConfigurations=ids, defaultConfigurationIsVisible=0, defaultConfigurationName="Release")

xcconfig = add("xcconfig", "PBXFileReference", lastKnownFileType="text.xcconfig", path="App.xcconfig", sourceTree="<group>")
plist = add("plist", "PBXFileReference", lastKnownFileType="text.plist.xml", path="Info.plist", sourceTree="<group>")
support = add("support", "PBXGroup", children=[xcconfig, plist], path="Support", sourceTree="<group>")
folder = {f: add(f"folder {f}", "PBXFileSystemSynchronizedRootGroup", path=f, sourceTree="<group>") for f in ("App", "Core", "Tests", "UITests")}

family = "1,2" if a.ipad else "1"
kinds = [
    (N, ["App", "Core"], "application", "app", "wrapper.application", {
        "PRODUCT_NAME": "$(TARGET_NAME)", "PRODUCT_BUNDLE_IDENTIFIER": "$(APP_IDENTIFIER)", "GENERATE_INFOPLIST_FILE": "YES",
        "INFOPLIST_FILE": "Support/Info.plist", "INFOPLIST_KEY_UILaunchScreen_Generation": "YES",
        "INFOPLIST_KEY_UIApplicationSceneManifest_Generation": "YES", "INFOPLIST_KEY_CFBundleDisplayName": "$(APP_NAME)",
        "INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone": "UIInterfaceOrientationPortrait",
        "INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad": "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight",
        "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon", "LD_RUNPATH_SEARCH_PATHS": "$(inherited) @executable_path/Frameworks"}),
    (f"{N}Tests", ["Tests"], "bundle.unit-test", "xctest", "wrapper.cfbundle", {
        "PRODUCT_NAME": "$(TARGET_NAME)", "PRODUCT_BUNDLE_IDENTIFIER": "$(APP_IDENTIFIER).tests", "GENERATE_INFOPLIST_FILE": "YES",
        "TEST_HOST": f"$(BUILT_PRODUCTS_DIR)/{N}.app/{N}", "BUNDLE_LOADER": "$(TEST_HOST)"}),
    (f"{N}UITests", ["UITests"], "bundle.ui-testing", "xctest", "wrapper.cfbundle", {
        "PRODUCT_NAME": "$(TARGET_NAME)", "PRODUCT_BUNDLE_IDENTIFIER": "$(APP_IDENTIFIER).uitests", "GENERATE_INFOPLIST_FILE": "YES", "TEST_TARGET_NAME": N}),
]
if (root / f"Support/{N}.entitlements").exists(): kinds[0][5]["CODE_SIGN_ENTITLEMENTS"] = f"Support/{N}.entitlements"
targets, products = [], []
for name, folders, kind, ending, filetype, settings in kinds:
    product = add(f"{name} product", "PBXFileReference", explicitFileType=filetype, includeInIndex=0, path=f"{name}.{ending}", sourceTree="BUILT_PRODUCTS_DIR")
    phases = [add(f"{name} {p}", f"PBX{p}BuildPhase", buildActionMask=2147483647, files=[], runOnlyForDeploymentPostprocessing=0) for p in ("Sources", "Frameworks", "Resources")]
    needs = []
    if name != N:
        proxy = add(f"{name} proxy", "PBXContainerItemProxy", containerPortal=key("project"), proxyType=1, remoteGlobalIDString=key(f"{N} target"), remoteInfo=N)
        needs = [add(f"{name} needs", "PBXTargetDependency", target=key(f"{N} target"), targetProxy=proxy)]
    targets.append(add(f"{name} target", "PBXNativeTarget", name=name, productName=name, productType=f"com.apple.product-type.{kind}", productReference=product,
                       buildConfigurationList=configurations(name, settings), buildPhases=phases, buildRules=[], dependencies=needs,
                       fileSystemSynchronizedGroups=[folder[f] for f in folders]))
    products.append(product)

everywhere = {
    "SDKROOT": "iphoneos", "IPHONEOS_DEPLOYMENT_TARGET": "17.0", "SWIFT_VERSION": "5.0", "TARGETED_DEVICE_FAMILY": family, "CODE_SIGN_STYLE": "Automatic",
    "CLANG_ENABLE_MODULES": "YES", "CLANG_ENABLE_OBJC_ARC": "YES", "ALWAYS_SEARCH_USER_PATHS": "NO", "ENABLE_USER_SCRIPT_SANDBOXING": "YES",
    "LOCALIZATION_PREFERS_STRING_CATALOGS": "YES", "SWIFT_EMIT_LOC_STRINGS": "YES", "COPY_PHASE_STRIP": "NO"}
debug = {"SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG", "SWIFT_OPTIMIZATION_LEVEL": "-Onone", "GCC_OPTIMIZATION_LEVEL": 0, "ENABLE_TESTABILITY": "YES", "ONLY_ACTIVE_ARCH": "YES", "DEBUG_INFORMATION_FORMAT": "dwarf"}
release = {"SWIFT_COMPILATION_MODE": "wholemodule", "SWIFT_OPTIMIZATION_LEVEL": "-O", "VALIDATE_PRODUCT": "YES", "DEBUG_INFORMATION_FORMAT": "dwarf-with-dsym"}

# Languages that the catalogue already holds stay known to the project
languages = {"en"}
catalogue = root / "App/Localizable.xcstrings"
if catalogue.exists():
    for s in json.loads(catalogue.read_text("utf8"))["strings"].values(): languages |= set(s.get("localizations", {}))

group = add("products", "PBXGroup", children=products, name="Products", sourceTree="<group>")
main = add("main", "PBXGroup", children=[*folder.values(), support, group], sourceTree="<group>")
add("project", "PBXProject", attributes={"BuildIndependentTargetsInParallel": 1, "LastUpgradeCheck": 2700},
    buildConfigurationList=configurations("project", everywhere, debug, release, xcconfig), developmentRegion="en", hasScannedForEncodings=0,
    knownRegions=sorted(languages) + ["Base"], mainGroup=main, productRefGroup=group, preferredProjectObjectVersion=77, projectDirPath="", projectRoot="", targets=targets)

project = root / f"{N}.xcodeproj"
schemes = project / "xcshareddata/xcschemes"
schemes.mkdir(parents=True, exist_ok=True)
(project / "project.pbxproj").write_text("// !$*UTF8*$!\n" + text({"archiveVersion": 1, "classes": {}, "objectVersion": 77, "objects": objects, "rootObject": key("project")}) + "\n", "utf8")

def ref(name, ending): return f'<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{key(name + " target")}" BuildableName="{name}.{ending}" BlueprintName="{name}" ReferencedContainer="container:{N}.xcodeproj"/>'
def entry(name, ending, runs): return f'<BuildActionEntry buildForTesting="YES" buildForRunning="{runs}" buildForProfiling="{runs}" buildForArchiving="{runs}" buildForAnalyzing="{runs}">{ref(name, ending)}</BuildActionEntry>'
tests = [f"{N}Tests", f"{N}UITests"]
shop = '<StoreKitConfigurationFileReference identifier="../../Tests/Purchase.storekit"/>' if (root / "Tests/Purchase.storekit").exists() else ""
tools = 'selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB"'
runnable = f'<BuildableProductRunnable runnableDebuggingMode="0">{ref(N, "app")}</BuildableProductRunnable>'
(schemes / f"{N}.xcscheme").write_text(f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="2700" version="1.7">
<BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries>{entry(N, "app", "YES")}{"".join(entry(t, "xctest", "NO") for t in tests)}</BuildActionEntries></BuildAction>
<TestAction buildConfiguration="Debug" {tools} shouldUseLaunchSchemeArgsEnv="YES"><Testables>{"".join(f'<TestableReference skipped="NO" parallelizable="NO">{ref(t, "xctest")}</TestableReference>' for t in tests)}</Testables></TestAction>
<LaunchAction buildConfiguration="Debug" {tools} launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="YES">{runnable}{shop}</LaunchAction>
<ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES">{runnable}</ProfileAction>
<ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>
''', "utf8")
print(f"{project.name} is ready. Next, in {root}: bash scripts/ios.sh build")
