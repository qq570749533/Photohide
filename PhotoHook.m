// PhotoHook.m
// 叠加注入 com.apple.mobileslideshow。
// 数据源闸门（probe8 实证）：PXPhotoKitCollectionsDataSourceManager._shouldIncludeCollection:
// 命中目标相簿时返回 NO，在生成卡片前排除；其余集合尊重系统原值。
// 固化默认隐藏，无设置面板；只读判定，不读 ivar、不调私有 setter、不置空集合。

#import <dlfcn.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <Foundation/Foundation.h>

typedef void (*MSHookMessageEx_t)(Class cls, SEL sel, IMP replacement, IMP *result);

// PHAssetCollectionType
#define CollectionTypeImportSession 9

// PHAssetCollectionSubtype（含相册私有超大枚举）
#define SubtypeFavorites       203   // 个人收藏
#define SubtypeHidden          205   // 已隐藏
#define SubtypeRecentItems     209   // 最近项目（放行）
#define SubtypeScreenshots     211   // 截屏
#define SubtypeImportHistory   200   // 导入项目（需叠加 type=9）
#define SubtypeDuplicates      1000000212 // 重复项目
#define SubtypeRecentlyDeleted 1000000201 // 最近删除（放行）

// 集合属性取不到（不响应 selector 或抛异常）时的哨兵值，不命中任何规则。
static const long kCollectionValueUnknown = -1;

static const char *kDataSourceManagerClass = "PXPhotoKitCollectionsDataSourceManager";

static IMP g_origShouldInclude = NULL;

// 向集合发一个返回 long 的 selector；不响应或抛异常统一返回哨兵值。
static long CollectionValue(id coll, SEL sel) {
    if (!coll) return kCollectionValueUnknown;
    Class cls = object_getClass(coll);
    if (!cls || !class_respondsToSelector(cls, sel)) return kCollectionValueUnknown;
    @try {
        long (*send)(id, SEL) = (long (*)(id, SEL))objc_msgSend;
        return send(coll, sel);
    } @catch (...) {
        return kCollectionValueUnknown;
    }
}

static BOOL IsHiddenCollection(id coll) {
    if (!coll) return NO;

    long subtype = CollectionValue(coll, @selector(assetCollectionSubtype));
    long type    = CollectionValue(coll, @selector(assetCollectionType));

    // 取不到子类型时不做任何隐藏判定。
    if (subtype == kCollectionValueUnknown) return NO;

    // 白名单优先放行
    if (subtype == SubtypeRecentlyDeleted) return NO; // 最近删除
    if (subtype == SubtypeRecentItems)     return NO; // 最近项目

    // 黑名单隐藏
    if (subtype == SubtypeFavorites)      return YES; // 个人收藏
    if (subtype == SubtypeHidden)         return YES; // 已隐藏
    if (subtype == SubtypeDuplicates)     return YES; // 重复项目
    if (subtype == SubtypeScreenshots)    return YES; // 截屏
    if (type == CollectionTypeImportSession && subtype == SubtypeImportHistory) return YES; // 导入项目
    return NO;
}

static BOOL HookShouldInclude(id self, SEL _cmd, id coll) {
    // 先跑原逻辑，保留上游数据源可能的副作用；再按黑白名单覆盖。
    // 原逻辑已排除的集合直接放行，不再取集合属性（省两次消息发送）。
    BOOL orig = YES;
    if (g_origShouldInclude) {
        orig = ((BOOL (*)(id, SEL, id))g_origShouldInclude)(self, _cmd, coll);
    }
    if (!orig) return NO;
    if (IsHiddenCollection(coll)) return NO;
    return YES;
}

// 补装：PX 框架可能在 dylib 注入后才懒加载，构造时类不存在就永久失效。
// 安装做成幂等函数，构造时先试一次，失败则等 bundle 加载通知再补装。
static BOOL g_installed = NO;

static BOOL PhotoHideTryInstall(void) {
    if (g_installed) return YES;
    MSHookMessageEx_t msHook = (MSHookMessageEx_t)dlsym(RTLD_DEFAULT, "MSHookMessageEx");
    if (!msHook) return NO;

    Class mgr = objc_getClass(kDataSourceManagerClass);
    if (!mgr) return NO;

    SEL sel = sel_registerName("_shouldIncludeCollection:");
    if (!class_respondsToSelector(mgr, sel)) return NO;

    msHook(mgr, sel, (IMP)HookShouldInclude, &g_origShouldInclude);
    if (!g_origShouldInclude) return NO;
    g_installed = YES;
    return YES;
}

__attribute__((constructor)) static void PhotoHideInit(void) {
    if (PhotoHideTryInstall()) return;
    [[NSNotificationCenter defaultCenter] addObserverForName:NSBundleDidLoadNotification
                                                      object:nil
                                                       queue:[NSOperationQueue mainQueue]
                                                  usingBlock:^(__unused NSNotification *note) {
        PhotoHideTryInstall();
    }];
}
