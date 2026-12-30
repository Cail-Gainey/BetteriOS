// 首页负责呈现与装配，能力及开关判定交给业务层。
#import "FIRootListController.h"
#import "Business/FIFeatureState.h"
#import "../Common/FIFeatureCatalog.h"

@interface FIRootListController ()
@property (nonatomic, strong) FIFeatureState *featureState;
@property (nonatomic, strong) PSSpecifier *respringSpecifier;
@property (nonatomic, assign) BOOL respringPending;
@end

@implementation FIRootListController
- (instancetype)init {
    if ((self = [super init])) _featureState = [FIFeatureState new];
    return self;
}
/** 返回当前系统主版本，保持版本判定与测试入口一致。 */
- (NSInteger)operatingSystemMajorVersion {
    return NSProcessInfo.processInfo.operatingSystemVersion.majorVersion;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"BetteriOS";
    __weak typeof(self) weakSelf = self;
    [self.featureState startWithChangeHandler:^{ [weakSelf reloadSpecifiers]; }];
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    NSInteger major = [self operatingSystemMajorVersion];
    for (NSDictionary *feature in FIBuiltFeatures()) {
        if (!FIFeatureSupportsMajorVersion(feature, major)) continue;
        NSString *identifier = feature[@"identifier"];
        uint64_t sequence = [self.featureState beginProbeForFeature:feature];
        if ([feature[@"wakePasteboard"] boolValue]) {
            __weak typeof(self) weakSelf = self;
            dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
                // 只查询公开元数据以唤起 pasted，不读取剪贴板文本。
                (void)UIPasteboard.generalPasteboard.hasStrings;
                dispatch_async(dispatch_get_main_queue(), ^{
                    [weakSelf.featureState dispatchProbeForIdentifier:identifier sequence:sequence];
                });
            });
        } else {
            [self.featureState dispatchProbeForIdentifier:identifier sequence:sequence];
        }
    }
    [self reloadSpecifiers];
}
- (NSArray *)specifiers {
    if (!_specifiers) {
        NSMutableArray *items = [NSMutableArray array];
        [items addObject:[PSSpecifier emptyGroupSpecifier]];
        PSSpecifier *identity = [PSSpecifier preferenceSpecifierNamed:@"BetteriOS" target:nil set:NULL get:NULL
            detail:Nil cell:PSStaticTextCell edit:Nil];
        identity.identifier = @"betterios_identity";
        // 从自身 bundle 加载分辨率适配资源，兼容两种安装路径。
        UIImage *icon = [UIImage imageNamed:@"icon" inBundle:[NSBundle bundleForClass:FIRootListController.class]
            compatibleWithTraitCollection:nil];
        if (icon) [identity setProperty:icon forKey:@"iconImage"];
        [items addObject:identity];
        for (NSDictionary *feature in FIBuiltFeatures()) {
            NSString *identifier = feature[@"identifier"];
            PSSpecifier *group = [PSSpecifier groupSpecifierWithName:feature[@"name"]];
            group.identifier = [identifier stringByAppendingString:@"_group"];
            [items addObject:group];
            PSSpecifier *toggle = [PSSpecifier preferenceSpecifierNamed:feature[@"name"] target:self
                set:@selector(setPreferenceValue:specifier:) get:@selector(readPreferenceValue:)
                detail:Nil cell:PSSwitchCell edit:Nil];
            toggle.identifier = identifier;
            [toggle setProperty:feature forKey:@"feature"];
            [toggle setProperty:@([self.featureState isAvailable:feature majorVersion:[self operatingSystemMajorVersion]]) forKey:@"enabled"];
            [items addObject:toggle];
            NSString *controllerName = feature[@"controller"];
            Class controller = controllerName.length > 0 ? NSClassFromString(controllerName) : Nil;
            if (controller) {
                PSSpecifier *link = [PSSpecifier preferenceSpecifierNamed:@"规则与记录" target:self set:NULL get:NULL
                    detail:controller cell:PSLinkCell edit:Nil];
                link.identifier = [identifier stringByAppendingString:@"_settings"];
                [items addObject:link];
            }
        }
        [items addObject:[PSSpecifier groupSpecifierWithName:@"管理"]];
        PSSpecifier *respring = [PSSpecifier preferenceSpecifierNamed:@"注销" target:self set:NULL get:NULL
            detail:Nil cell:PSButtonCell edit:Nil];
        respring.identifier = @"betterios_respring";
        respring.buttonAction = @selector(confirmRespring);
        [respring setProperty:@(!self.respringPending) forKey:@"enabled"];
        self.respringSpecifier = respring;
        [items addObject:respring];
        _specifiers = [items copy];
    }
    return _specifiers;
}
/** 用户明确确认后请求注销；等待时禁用重复点击，失败时恢复并显示错误。 */
- (void)confirmRespring {
    if (self.respringPending) return;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"注销" message:@"注销以应用更改？"
        preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"注销" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        typeof(self) strongSelf = weakSelf;
        if (!strongSelf || strongSelf.respringPending) return;
        strongSelf.respringPending = YES;
        [strongSelf.respringSpecifier setProperty:@NO forKey:@"enabled"];
        [strongSelf reloadSpecifierID:@"betterios_respring" animated:NO];
        [strongSelf.featureState requestRespringWithCompletion:^(NSError *error) {
            typeof(self) current = weakSelf;
            if (!current) return;
            current.respringPending = NO;
            [current.respringSpecifier setProperty:@YES forKey:@"enabled"];
            [current reloadSpecifierID:@"betterios_respring" animated:NO];
            if (error) {
                UIAlertController *failure = [UIAlertController alertControllerWithTitle:@"无法注销" message:error.localizedDescription
                    preferredStyle:UIAlertControllerStyleAlert];
                [failure addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:nil]];
                [current presentViewController:failure animated:YES completion:nil];
            }
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (id)readPreferenceValue:(PSSpecifier *)specifier {
    return @([self.featureState isEnabled:[specifier propertyForKey:@"feature"] majorVersion:[self operatingSystemMajorVersion]]);
}
- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    [self.featureState setEnabled:[value boolValue] forFeature:[specifier propertyForKey:@"feature"]
                    majorVersion:[self operatingSystemMajorVersion]];
}
@end
