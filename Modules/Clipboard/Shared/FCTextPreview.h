// 文本预览只改变显示内容，不修改剪贴板数据；使用完整字符簇避免切断 emoji。
#pragma once
#import <Foundation/Foundation.h>

/** 保留最多 100 个组合字符，超出时追加省略号。 */
static inline NSString *FCTruncatedTextPreview(NSString *text) {
    if (![text isKindOfClass:NSString.class] || text.length == 0) return nil;
    NSMutableString *output = [NSMutableString string];
    __block NSUInteger count = 0;
    __block BOOL truncated = NO;
    [text enumerateSubstringsInRange:NSMakeRange(0, text.length)
        options:NSStringEnumerationByComposedCharacterSequences | NSStringEnumerationSubstringNotRequired
        usingBlock:^(NSString *part, NSRange range, NSRange enclosing, BOOL *stop) {
            // 单个异常长的组合字符也不能无限扩大弹窗载荷。
            if (count == 100 || output.length + range.length > 4096) { truncated = YES; *stop = YES; return; }
            [output appendString:[text substringWithRange:range]];
            count++;
        }];
    if (truncated) [output appendString:@"…"];
    return output;
}

/** 有界解码文本前缀，超大文本仍可预览；忽略末尾不完整的编码序列。 */
static inline NSString *FCTextPreviewFromData(NSData *data, NSString *type) {
    if (![data isKindOfClass:NSData.class] || data.length == 0) return nil;
    NSUInteger length = MIN(data.length, (NSUInteger)16384);
    BOOL utf16 = [type.lowercaseString containsString:@"utf16"];
    NSStringEncoding encoding = utf16 ? NSUTF16StringEncoding : NSUTF8StringEncoding;
    if (utf16) length -= length % 2;
    NSString *text = nil;
    for (NSUInteger dropped = 0; dropped <= 4 && dropped < length; dropped += utf16 ? 2 : 1) {
        text = [[NSString alloc] initWithBytes:data.bytes length:length - dropped encoding:encoding];
        if (text) break;
    }
    // 字节上限可能落在组合字符中间，丢弃末尾整个字符簇以保持字符完整。
    if (data.length > length && text.length) {
        NSRange finalCharacter = [text rangeOfComposedCharacterSequenceAtIndex:text.length - 1];
        text = [text substringToIndex:finalCharacter.location];
    }
    text = [text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    NSString *preview = FCTruncatedTextPreview(text);
    if (data.length > length && preview.length && ![preview hasSuffix:@"…"]) preview = [preview stringByAppendingString:@"…"];
    return preview;
}
