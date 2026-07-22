//
//  CameraDualStreamViewController.m
//  TuyaAppSDKSample-iOS-ObjC
//
//  Copyright (c) 2014-2024 Tuya Inc. (https://developer.tuya.com/)

#import "CameraDualStreamViewController.h"

#import <ThingSmartDeviceCoreKit/ThingSmartDeviceCoreKit.h>
#import <ThingSmartCameraKit/ThingSmartCameraKit.h>

#import "CameraDualStreamSession.h"
#import "CameraLocalPathUtil.h"
#import "Alert.h"

@interface CameraDualStreamViewController () <CameraDualStreamSessionDelegate>

@property (nonatomic, copy) NSString *devId;

@property (nonatomic, strong) CameraDualStreamSession *mainSession; // 主码流 HD
@property (nonatomic, strong) CameraDualStreamSession *subSession;  // 子码流 SD

@property (nonatomic, strong) UIView *mainVideoContainer;
@property (nonatomic, strong) UIView *subVideoContainer;
@property (nonatomic, strong) UILabel *mainStateLabel;
@property (nonatomic, strong) UILabel *subStateLabel;

@property (nonatomic, strong) UIButton *snapshotButton;

@end

@implementation CameraDualStreamViewController

- (instancetype)initWithDeviceId:(NSString *)devId {
    if (self = [super initWithNibName:nil bundle:nil]) {
        _devId = devId.copy;
        ThingSmartDeviceModel *deviceModel = [ThingSmartDevice deviceWithDeviceId:devId].deviceModel;
        NSInteger p2pType = deviceModel.p2pType;
        _mainSession = [[CameraDualStreamSession alloc] initWithDevId:devId p2pType:p2pType role:CameraDualStreamRoleMain];
        _subSession = [[CameraDualStreamSession alloc] initWithDevId:devId p2pType:p2pType role:CameraDualStreamRoleSub];
        _mainSession.delegate = self;
        _subSession.delegate = self;
    }
    return self;
}

- (void)dealloc {
    NSLog(@"%s", __func__);
    [self.mainSession stopPreviewAndDisconnect];
    [self.subSession stopPreviewAndDisconnect];
}

- (void)viewDidLoad {
    [super viewDidLoad];

    self.view.backgroundColor = UIColor.blackColor;
    self.title = @"双流预览(主码流+子码流)";

    CGFloat width = self.view.bounds.size.width;
    CGFloat topInset = 88;
    CGFloat videoHeight = width / 16 * 9;

    self.mainVideoContainer = [self buildVideoContainerWithFrame:CGRectMake(0, topInset, width, videoHeight)];
    self.mainStateLabel = [self buildStateLabelInContainer:self.mainVideoContainer text:@"主码流(HD)：未连接"];
    [self.mainVideoContainer addSubview:self.mainSession.videoView];
    self.mainSession.videoView.frame = self.mainVideoContainer.bounds;
    [self.view addSubview:self.mainVideoContainer];

    self.subVideoContainer = [self buildVideoContainerWithFrame:CGRectMake(0, topInset + videoHeight + 8, width, videoHeight)];
    self.subStateLabel = [self buildStateLabelInContainer:self.subVideoContainer text:@"子码流(SD)：未连接"];
    [self.subVideoContainer addSubview:self.subSession.videoView];
    self.subSession.videoView.frame = self.subVideoContainer.bounds;
    [self.view addSubview:self.subVideoContainer];

    self.snapshotButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.snapshotButton.frame = CGRectMake((width - 160) / 2, self.subVideoContainer.frame.origin.y + videoHeight + 24, 160, 44);
    self.snapshotButton.backgroundColor = [UIColor colorWithRed:0.0 green:0.48 blue:1.0 alpha:1.0];
    self.snapshotButton.tintColor = UIColor.whiteColor;
    self.snapshotButton.layer.cornerRadius = 8;
    self.snapshotButton.clipsToBounds = YES;
    [self.snapshotButton setTitle:@"同步截图" forState:UIControlStateNormal];
    [self.snapshotButton addTarget:self action:@selector(snapshotButtonClicked) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.snapshotButton];
}

- (UIView *)buildVideoContainerWithFrame:(CGRect)frame {
    UIView *container = [[UIView alloc] initWithFrame:frame];
    container.backgroundColor = [UIColor colorWithWhite:0.1 alpha:1];
    return container;
}

- (UILabel *)buildStateLabelInContainer:(UIView *)container text:(NSString *)text {
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(8, 8, container.bounds.size.width - 16, 20)];
    label.textColor = UIColor.whiteColor;
    label.font = [UIFont systemFontOfSize:13];
    label.text = text;
    [container addSubview:label];
    return label;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.mainSession connectAndStartPreview];
    [self.subSession connectAndStartPreview];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self.mainSession stopPreviewAndDisconnect];
    [self.subSession stopPreviewAndDisconnect];
}

#pragma mark - Actions

- (void)snapshotButtonClicked {
    if (!self.mainSession.isPreviewing || !self.subSession.isPreviewing) {
        [Alert showBasicAlertOnVC:self withTitle:@"提示" message:@"两路流还未同时进入预览状态，请稍候再试"];
        return;
    }

    // 两路流共用同一个 captureTag，用于在文件名上标记这是"同一次截图动作"
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.dateFormat = @"yyyy_MM_dd_HH_mm_ss_SSS";
    NSString *captureTag = [formatter stringFromDate:NSDate.date];

    NSString *mainPath = [CameraLocalPathUtil dualStreamSnapshotPathWithCaptureTag:captureTag streamLabel:@"main_hd"];
    NSString *subPath = [CameraLocalPathUtil dualStreamSnapshotPathWithCaptureTag:captureTag streamLabel:@"sub_sd"];

    UIImage *mainImage = [self.mainSession snapshotSavedAtPath:mainPath];
    unsigned long long mainFrameTimestamp = self.mainSession.lastFrameTimestamp;

    UIImage *subImage = [self.subSession snapshotSavedAtPath:subPath];
    unsigned long long subFrameTimestamp = self.subSession.lastFrameTimestamp;

    if (!mainImage || !subImage) {
        [Alert showBasicAlertOnVC:self withTitle:@"截图失败" message:@"其中一路流截图失败，请检查设备连接状态"];
        return;
    }

    long long timestampDiff = (long long)mainFrameTimestamp - (long long)subFrameTimestamp;
    NSString *message = [NSString stringWithFormat:@"主码流帧时间戳: %llu ms\n子码流帧时间戳: %llu ms\n时间戳误差: %lld ms\n\n主码流图片: %@\n子码流图片: %@",
                          mainFrameTimestamp, subFrameTimestamp, timestampDiff, mainPath.lastPathComponent, subPath.lastPathComponent];
    NSLog(@"[CameraDualStream] snapshot captureTag=%@ mainTimestamp=%llu subTimestamp=%llu diff=%lldms mainPath=%@ subPath=%@",
          captureTag, mainFrameTimestamp, subFrameTimestamp, timestampDiff, mainPath, subPath);
    [Alert showBasicAlertOnVC:self withTitle:@"双流截图完成" message:message];
}

#pragma mark - CameraDualStreamSessionDelegate

- (void)dualStreamSessionDidBeginPreview:(CameraDualStreamSession *)session {
    dispatch_async(dispatch_get_main_queue(), ^{
        UILabel *label = (session.role == CameraDualStreamRoleMain) ? self.mainStateLabel : self.subStateLabel;
        NSString *roleName = (session.role == CameraDualStreamRoleMain) ? @"主码流(HD)" : @"子码流(SD)";
        label.text = [NSString stringWithFormat:@"%@：预览中", roleName];
    });
}

- (void)dualStreamSession:(CameraDualStreamSession *)session didDisconnectWithErrorCode:(NSInteger)errorCode {
    dispatch_async(dispatch_get_main_queue(), ^{
        UILabel *label = (session.role == CameraDualStreamRoleMain) ? self.mainStateLabel : self.subStateLabel;
        NSString *roleName = (session.role == CameraDualStreamRoleMain) ? @"主码流(HD)" : @"子码流(SD)";
        label.text = [NSString stringWithFormat:@"%@：已断开(%ld)", roleName, (long)errorCode];
    });
}

- (void)dualStreamSession:(CameraDualStreamSession *)session didFailAtStep:(ThingCameraErrorCode)step errorCode:(NSInteger)errorCode {
    dispatch_async(dispatch_get_main_queue(), ^{
        UILabel *label = (session.role == CameraDualStreamRoleMain) ? self.mainStateLabel : self.subStateLabel;
        NSString *roleName = (session.role == CameraDualStreamRoleMain) ? @"主码流(HD)" : @"子码流(SD)";
        label.text = [NSString stringWithFormat:@"%@：出错(step=%ld code=%ld)", roleName, (long)step, (long)errorCode];
    });
}

@end
