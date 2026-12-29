// 仅提取剪贴板项目已经持有的内存文本，不调用远端加载器。
#pragma once
#import "../../Shared/FCTextPreview.h"

@protocol FCInlineTextRepresentation <NSObject>
@property (nonatomic, readonly) NSData *data;
@property (nonatomic, readonly) NSString *typeIdentifier;
@end
@protocol FCInlineTextItem <NSObject>
/** 查询项目已有的指定数据类型表示。 */
- (id)representationConformingToType:(NSString *)type;
/** 创建不触发数据提供者加载的项目副本。 */
- (id)copyWithDoNothingRepresentations;
@property (nonatomic, readonly) id localObject;
@property (nonatomic, readonly) NSData *itemQueue_primaryData;
@property (nonatomic, readonly) NSArray *availableTypes;
@property (nonatomic, readonly) NSArray *representations;
@end
@protocol FCInlineTextCollection <NSObject>
@property (nonatomic, readonly) NSArray *items;
@end

/** 只读取指定项目已经持有的文本表示，不主动请求远端数据提供者。 */
static inline NSString *FCInlinePreviewFromCollection(id collection, NSUInteger itemIndex) {
    if (![collection respondsToSelector:@selector(items)]) return nil;
    id items = [(id<FCInlineTextCollection>)collection items];
    if (![items isKindOfClass:NSArray.class] || itemIndex >= [items count]) return nil;
    id item = items[itemIndex];
    // 先读取原项目已持有的文本；无加载器副本可能不包含原项目的内存数据。
    if ([item respondsToSelector:@selector(localObject)]) {
        id object = [(id<FCInlineTextItem>)item localObject];
        NSString *text = nil;
        if ([object isKindOfClass:NSString.class]) text = object;
        else if ([object isKindOfClass:NSAttributedString.class]) text = [object string];
        else if ([object isKindOfClass:NSURL.class]) text = [object absoluteString];
        NSString *preview = FCTruncatedTextPreview(text);
        if (preview.length) return preview;
    }
    if ([item respondsToSelector:@selector(itemQueue_primaryData)] && [item respondsToSelector:@selector(availableTypes)]) {
        id types = [(id<FCInlineTextItem>)item availableTypes];
        if ([types isKindOfClass:NSArray.class]) {
            for (id type in types) {
                if (![type isKindOfClass:NSString.class]) continue;
                NSString *lowerType = [type lowercaseString];
                if ([lowerType containsString:@"plain-text"] || [lowerType isEqualToString:@"public.text"] || [lowerType isEqualToString:@"public.url"]) {
                    NSString *preview = FCTextPreviewFromData([(id<FCInlineTextItem>)item itemQueue_primaryData], type);
                    if (preview.length) return preview;
                }
            }
        }
    }
    // 只检查已存在的表示和数据，不调用 loadRepresentation/loadData 等加载器。
    if ([item respondsToSelector:@selector(representations)]) {
        id representations = [(id<FCInlineTextItem>)item representations];
        if ([representations isKindOfClass:NSArray.class]) {
            for (id representation in representations) {
                if (![representation respondsToSelector:@selector(typeIdentifier)] || ![representation respondsToSelector:@selector(data)]) continue;
                id type = [(id<FCInlineTextRepresentation>)representation typeIdentifier];
                if (![type isKindOfClass:NSString.class]) continue;
                NSString *lowerType = [type lowercaseString];
                if (![lowerType containsString:@"plain-text"] && ![lowerType isEqualToString:@"public.text"] && ![lowerType isEqualToString:@"public.url"]) continue;
                NSString *preview = FCTextPreviewFromData([(id<FCInlineTextRepresentation>)representation data], type);
                if (preview.length) return preview;
            }
        }
    }
    // 原项目没有可用文本时，才使用无加载器副本做兼容回退。
    if ([item respondsToSelector:@selector(copyWithDoNothingRepresentations)]) {
        id copy = [(id<FCInlineTextItem>)item copyWithDoNothingRepresentations];
        if (copy) item = copy;
    }
    if (![item respondsToSelector:@selector(representationConformingToType:)]) return nil;
    for (NSString *type in @[@"public.utf8-plain-text", @"public.utf16-plain-text", @"public.plain-text", @"public.url"]) {
        id representation = [(id<FCInlineTextItem>)item representationConformingToType:type];
        if (![representation respondsToSelector:@selector(data)]) continue;
        NSString *preview = FCTextPreviewFromData([(id<FCInlineTextRepresentation>)representation data], type);
        if (preview.length) return preview;
    }
    return nil;
}
