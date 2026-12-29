// 剪贴板预览的短期文件载荷存储，校验请求身份并清理过期内容。
#import "FCPreviewPayloadStore.h"
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <math.h>
#include <pwd.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <sys/stdio.h>
#include <unistd.h>

static const NSUInteger FCMaximumPayloadBytes = 32 * 1024;
static void FCStoreFailure(NSString *stage, int error) {
    NSLog(@"[BetteriOS Clipboard] previewStore stage=%@ errno=%d", stage, error);
}

static NSString *FCRequestFilename(FCPromptRequest *request) {
    if (!request.requestSeq || ![request.requestID isKindOfClass:NSString.class]) return nil;
    NSUUID *uuid = [[NSUUID alloc] initWithUUIDString:request.requestID];
    if (!uuid) return nil;
    return [NSString stringWithFormat:@"preview-%llu-%@.plist", (unsigned long long)request.requestSeq, uuid.UUIDString];
}

static BOOL FCValidPayloadFilename(NSString *name) {
    if (![name hasPrefix:@"preview-"] || ![name hasSuffix:@".plist"] || name.length <= 14) return NO;
    NSRange separator = [name rangeOfString:@"-" options:0 range:NSMakeRange(8, name.length - 8)];
    if (separator.location == NSNotFound || separator.location <= 8) return NO;
    NSString *sequence = [name substringWithRange:NSMakeRange(8, separator.location - 8)];
    unsigned long long seq = strtoull(sequence.UTF8String, NULL, 10);
    if (!seq || ![sequence isEqualToString:[NSString stringWithFormat:@"%llu", seq]]) return NO;
    if (separator.location + 1 >= name.length - 6) return NO;
    NSString *identifier = [name substringWithRange:NSMakeRange(separator.location + 1, name.length - separator.location - 7)];
    NSUUID *uuid = [[NSUUID alloc] initWithUUIDString:identifier];
    return uuid && [identifier isEqualToString:uuid.UUIDString];
}

static BOOL FCValidPayloadDictionary(NSDictionary *dict) {
    if (![dict isKindOfClass:NSDictionary.class]) return NO;
    for (NSString *key in @[@"seq", @"operation", @"isTestPrompt", @"timestamp", @"timeoutSeconds"]) {
        if (![dict[key] isKindOfClass:NSNumber.class]) return NO;
    }
    for (NSString *key in @[@"requestID", @"bundleID", @"dataType", @"preview"]) {
        if (![dict[key] isKindOfClass:NSString.class] || [dict[key] length] == 0) return NO;
    }
    NSNumber *seq = dict[@"seq"];
    if (!seq.unsignedLongLongValue || ![seq isEqualToNumber:@(seq.unsignedLongLongValue)]) return NO;
    if (![dict[@"operation"] isEqualToNumber:@(FCOperationRead)] &&
        ![dict[@"operation"] isEqualToNumber:@(FCOperationWrite)]) return NO;
    if (![dict[@"isTestPrompt"] isEqualToNumber:@NO]) return NO;
    if (!isfinite([dict[@"timestamp"] doubleValue])) return NO;
    NSNumber *timeout = dict[@"timeoutSeconds"];
    if (timeout.longLongValue <= 0 || ![timeout isEqualToNumber:@(timeout.longLongValue)]) return NO;
    if (dict[@"fallbackAppName"] && ![dict[@"fallbackAppName"] isKindOfClass:NSString.class]) return NO;
    return [[NSUUID alloc] initWithUUIDString:dict[@"requestID"]] != nil;
}

static BOOL FCRequestMatches(FCPromptRequest *payload, FCPromptRequest *request) {
    return payload.requestSeq == request.requestSeq &&
        [payload.requestID isEqualToString:request.requestID] &&
        [payload.bundleID isEqualToString:request.bundleID] &&
        payload.operation == request.operation && !request.isTestPrompt;
}

@interface FCPreviewPayloadStore ()
@property (nonatomic, copy) NSString *directory;
@property (nonatomic, assign) uid_t owner;
@property (nonatomic, assign) gid_t group;
@property (nonatomic, assign) BOOL available;
@property (nonatomic, assign) DIR *cleanupEntries;
@end

@implementation FCPreviewPayloadStore
+ (instancetype)sharedStore {
    static FCPreviewPayloadStore *store;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        struct passwd *mobile = getpwnam("mobile");
        store = [[self alloc] initWithDirectory:@"/var/mobile/Library/Caches/com.apple.Pasteboard/BetteriOSClipboard"
                                         owner:mobile ? mobile->pw_uid : (uid_t)-1];
        store.available = mobile != NULL;
        if (mobile) store.group = mobile->pw_gid;
        else FCStoreFailure(@"mobile-user", ENOENT);
    });
    return store;
}

- (instancetype)initWithDirectory:(NSString *)directory owner:(uid_t)owner {
    self = [super init];
    if (self) {
        _directory = [directory copy];
        _owner = owner;
        _group = getgid();
        _available = directory.isAbsolutePath && owner != (uid_t)-1;
    }
    return self;
}

- (void)dealloc {
    if (_cleanupEntries) closedir(_cleanupEntries);
}

- (int)openDirectoryCreating:(BOOL)create {
    if (!self.available) return -1;
    NSString *leaf = self.directory.lastPathComponent;
    if (!leaf.length || [leaf isEqualToString:@"."] || [leaf isEqualToString:@".."]) return -1;
    int parent = open(self.directory.stringByDeletingLastPathComponent.fileSystemRepresentation,
                      O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    if (parent < 0) { FCStoreFailure(@"open-parent", errno); return -1; }
    BOOL created = NO;
    if (create) {
        created = mkdirat(parent, leaf.fileSystemRepresentation, 0700) == 0;
        if (!created && errno != EEXIST) {
            FCStoreFailure(@"mkdir", errno); close(parent); return -1;
        }
    }
    int fd = openat(parent, leaf.fileSystemRepresentation, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    close(parent);
    if (fd < 0) { FCStoreFailure(@"open-directory", errno); return -1; }
    if (created && geteuid() == 0 && fchown(fd, self.owner, self.group) != 0) {
        FCStoreFailure(@"directory-owner", errno); close(fd); return -1;
    }
    struct stat info;
    if (fstat(fd, &info) != 0 || !S_ISDIR(info.st_mode) || info.st_uid != self.owner ||
        (info.st_mode & 07777) != 0700) {
        FCStoreFailure(@"directory-validation", EACCES); close(fd); return -1;
    }
    return fd;
}

- (FCPromptRequest *)readFilename:(NSString *)filename directory:(int)directory info:(struct stat *)info {
    int fd = openat(directory, filename.fileSystemRepresentation, O_RDONLY | O_NONBLOCK | O_NOFOLLOW | O_CLOEXEC);
    if (fd < 0) { FCStoreFailure(@"open-payload", errno); return nil; }
    if (fstat(fd, info) != 0 || !S_ISREG(info->st_mode) || info->st_nlink != 1 ||
        info->st_uid != self.owner || (info->st_mode & 07777) != 0600 ||
        info->st_size <= 0 || info->st_size > (off_t)FCMaximumPayloadBytes) {
        FCStoreFailure(@"payload-validation", EINVAL); close(fd); return nil;
    }
    NSMutableData *data = [NSMutableData dataWithLength:(NSUInteger)info->st_size];
    NSUInteger offset = 0;
    while (offset < data.length) {
        ssize_t count = read(fd, (char *)data.mutableBytes + offset, data.length - offset);
        if (count < 0 && errno == EINTR) continue;
        if (count <= 0) { FCStoreFailure(@"read-payload", count < 0 ? errno : EIO); close(fd); return nil; }
        offset += (NSUInteger)count;
    }
    char extra;
    ssize_t remaining;
    do { remaining = read(fd, &extra, 1); } while (remaining < 0 && errno == EINTR);
    close(fd);
    if (remaining != 0) { FCStoreFailure(@"payload-size-changed", EINVAL); return nil; }
    NSDictionary *dict = [NSPropertyListSerialization propertyListWithData:data options:NSPropertyListImmutable format:NULL error:NULL];
    if (!FCValidPayloadDictionary(dict)) { FCStoreFailure(@"payload-decode", EINVAL); return nil; }
    FCPromptRequest *payload = [FCPromptRequest fromDictionary:dict];
    if (![FCRequestFilename(payload) isEqualToString:filename]) {
        FCStoreFailure(@"payload-filename", EINVAL); return nil;
    }
    return payload;
}

- (BOOL)removeFilename:(NSString *)filename directory:(int)directory info:(struct stat)info {
    struct stat current;
    if (fstatat(directory, filename.fileSystemRepresentation, &current, AT_SYMLINK_NOFOLLOW) != 0 ||
        current.st_dev != info.st_dev || current.st_ino != info.st_ino ||
        current.st_size != info.st_size || current.st_mtimespec.tv_sec != info.st_mtimespec.tv_sec ||
        current.st_mtimespec.tv_nsec != info.st_mtimespec.tv_nsec ||
        !S_ISREG(current.st_mode) || current.st_nlink != 1 || current.st_uid != self.owner ||
        (current.st_mode & 07777) != 0600) return NO;
    if (unlinkat(directory, filename.fileSystemRepresentation, 0) == 0) return YES;
    FCStoreFailure(@"remove-payload", errno);
    return NO;
}

- (void)cleanupDirectory:(int)directory {
    @synchronized (self) {
        struct stat currentDirectory, scannedDirectory;
        if (fstat(directory, &currentDirectory) != 0) return;
        int scannedFD = _cleanupEntries ? dirfd(_cleanupEntries) : -1;
        if (_cleanupEntries && (scannedFD < 0 || fstat(scannedFD, &scannedDirectory) != 0 ||
            currentDirectory.st_dev != scannedDirectory.st_dev || currentDirectory.st_ino != scannedDirectory.st_ino)) {
            closedir(_cleanupEntries);
            _cleanupEntries = NULL;
        }
        if (!_cleanupEntries) {
            int duplicate = fcntl(directory, F_DUPFD_CLOEXEC, 0);
            if (duplicate < 0) return;
            _cleanupEntries = fdopendir(duplicate);
            if (!_cleanupEntries) { close(duplicate); return; }
        }
        // 保留目录流的位置，下一轮继续扫描；完整遍历后再从头开始。
        NSTimeInterval now = NSDate.date.timeIntervalSince1970;
        for (NSUInteger count = 0; count < 32; count++) {
            struct dirent *entry = readdir(_cleanupEntries);
            if (!entry) { rewinddir(_cleanupEntries); break; }
            NSString *name = [NSString stringWithUTF8String:entry->d_name];
            BOOL temporary = [name hasPrefix:@".preview-"] && [name hasSuffix:@".tmp"];
            if (temporary) {
                NSString *identifier = [name substringWithRange:NSMakeRange(9, name.length - 13)];
                if (![[NSUUID alloc] initWithUUIDString:identifier]) continue;
            } else if (!FCValidPayloadFilename(name)) {
                continue;
            }
            struct stat info;
            if (fstatat(directory, name.fileSystemRepresentation, &info, AT_SYMLINK_NOFOLLOW) != 0 ||
                !S_ISREG(info.st_mode) || info.st_nlink != 1 || info.st_uid != self.owner ||
                (info.st_mode & 07777) != 0600) continue;
            NSTimeInterval modified = (NSTimeInterval)info.st_mtimespec.tv_sec +
                (NSTimeInterval)info.st_mtimespec.tv_nsec / 1e9;
            if (isfinite(modified) && now - modified > 60) {
                [self removeFilename:name directory:directory info:info];
            } else if (!temporary && isfinite(modified) && modified <= now) {
                FCPromptRequest *payload = [self readFilename:name directory:directory info:&info];
                if (payload && now - payload.timestamp > 60) [self removeFilename:name directory:directory info:info];
            }
        }
    }
}

- (BOOL)writeRequest:(FCPromptRequest *)request {
    NSString *filename = FCRequestFilename(request);
    NSDictionary *dict = request.toDictionary;
    NSTimeInterval age = NSDate.date.timeIntervalSince1970 - request.timestamp;
    if (!filename || !FCValidPayloadDictionary(dict) || age > 60 || age < -5) {
        FCStoreFailure(@"write-request-validation", EINVAL); return NO;
    }
    NSData *data = [NSPropertyListSerialization dataWithPropertyList:dict format:NSPropertyListBinaryFormat_v1_0 options:0 error:NULL];
    if (!data.length || data.length > FCMaximumPayloadBytes) { FCStoreFailure(@"write-size", EFBIG); return NO; }
    int directory = [self openDirectoryCreating:YES];
    if (directory < 0) return NO;
    [self cleanupDirectory:directory];
    NSString *temporary = [NSString stringWithFormat:@".preview-%@.tmp", NSUUID.UUID.UUIDString];
    int fd = openat(directory, temporary.fileSystemRepresentation, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0600);
    if (fd < 0) { FCStoreFailure(@"create-payload", errno); close(directory); return NO; }
    BOOL success = YES;
    if (geteuid() == 0 && fchown(fd, self.owner, self.group) != 0) {
        FCStoreFailure(@"payload-owner", errno); success = NO;
    }
    struct stat info;
    if (success && (fstat(fd, &info) != 0 || !S_ISREG(info.st_mode) || info.st_nlink != 1 ||
                   info.st_uid != self.owner || (info.st_mode & 07777) != 0600)) {
        FCStoreFailure(@"created-payload-validation", EACCES); success = NO;
    }
    NSUInteger offset = 0;
    while (success && offset < data.length) {
        ssize_t count = write(fd, (const char *)data.bytes + offset, data.length - offset);
        if (count < 0 && errno == EINTR) continue;
        if (count <= 0) { FCStoreFailure(@"write-payload", count < 0 ? errno : EIO); success = NO; break; }
        offset += (NSUInteger)count;
    }
    if (close(fd) != 0) { FCStoreFailure(@"close-payload", errno); success = NO; }
    if (success && renameatx_np(directory, temporary.fileSystemRepresentation, directory,
                              filename.fileSystemRepresentation, RENAME_EXCL) != 0) {
        FCStoreFailure(@"publish-payload", errno); success = NO;
    }
    if (!success) unlinkat(directory, temporary.fileSystemRepresentation, 0);
    close(directory);
    return success;
}

- (FCPromptRequest *)readRequestMatchingRequest:(FCPromptRequest *)request {
    NSString *filename = FCRequestFilename(request);
    if (!filename || request.isTestPrompt) return nil;
    int directory = [self openDirectoryCreating:NO];
    if (directory < 0) return nil;
    struct stat info;
    FCPromptRequest *payload = [self readFilename:filename directory:directory info:&info];
    NSTimeInterval age = NSDate.date.timeIntervalSince1970 - payload.timestamp;
    if (!payload || !FCRequestMatches(payload, request) || age > 60 || age < -5) {
        FCStoreFailure(@"read-request-validation", EINVAL); payload = nil;
    } else if (![self removeFilename:filename directory:directory info:info]) {
        payload = nil;
    }
    close(directory);
    return payload;
}

- (void)removeRequest:(FCPromptRequest *)request {
    NSString *filename = FCRequestFilename(request);
    if (!filename || request.isTestPrompt) return;
    int directory = [self openDirectoryCreating:NO];
    if (directory < 0) return;
    struct stat info;
    FCPromptRequest *payload = [self readFilename:filename directory:directory info:&info];
    if (payload && FCRequestMatches(payload, request)) [self removeFilename:filename directory:directory info:info];
    close(directory);
}
@end
