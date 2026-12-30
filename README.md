# 隐藏系统相簿

隐藏系统相簿：相册页隐藏个人收藏/已隐藏/重复项目/导入项目/截屏（thin arm64e / RootHide）

## 基本信息

- 包名：`com.wkk.photohide`
- 当前版本：`1.0-9`
- 架构：`iphoneos-arm64e`
- 依赖：`mobilesubstrate (>= 0.9.5000)`
- 构建：GitHub Actions，Intel 免 brew（macos-15-intel）

## 详细说明

叠加注入相册 App（`com.apple.mobileslideshow`），在「相簿」标签页生成卡片前排除系统智能相簿。固化默认隐藏，无设置面板；只读判定，不读 ivar、不调私有 setter、不置空集合。

## 隐藏 / 保留

- 隐藏：个人收藏、已隐藏、重复项目、导入项目、截屏
- 保留：最近项目、最近删除

## 实现要点

- 宿主：`PXPhotoKitCollectionsDataSourceManager`
- 钩子闸门：`_shouldIncludeCollection:`（数据源在生成卡片前调用，命中目标相簿返回 `NO`）
- 判定依据：`assetCollectionSubtype` / `assetCollectionType`；不响应 selector 或抛异常时统一返回 -1，不命中任何规则
- 白名单优先放行最近删除、最近项目；其余集合尊重系统原值

### 枚举常量

| 名称 | 数值 | 说明 |
| --- | --- | --- |
| `CollectionTypeImportSession` | 9 | 导入项目所在类型 |
| `SubtypeFavorites` | 203 | 个人收藏 |
| `SubtypeHidden` | 205 | 已隐藏 |
| `SubtypeRecentItems` | 209 | 最近项目（放行） |
| `SubtypeScreenshots` | 211 | 截屏 |
| `SubtypeImportHistory` | 200 | 导入项目（需叠加 type=9） |
| `SubtypeDuplicates` | 1000000212 | 重复项目 |
| `SubtypeRecentlyDeleted` | 1000000201 | 最近删除（放行） |

## 文件

- `PhotoHook.m`：最终钩子源码
- `Makefile`：Theos 库工程，`ARCHS = arm64e`，安装到 `/Library/MobileSubstrate/DynamicLibraries`
- `layout/Library/MobileSubstrate/DynamicLibraries/photohide.plist`：Filter，仅注入 `com.apple.mobileslideshow`
- `control`：deb 元数据

## 编译

依赖 Theos（或 CI macOS runner）：

```
make package FINALPACKAGE=1
```

产物为 `photohide.dylib` + `photohide.plist`，安装到 `/Library/MobileSubstrate/DynamicLibraries`。
