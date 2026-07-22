//
//  CameraDualStreamSession.m
//  TuyaAppSDKSample-iOS-ObjC
//
//  Copyright (c) 2014-2024 Tuya Inc. (https://developer.tuya.com/)

#import "CameraDualStreamSession.h"

@interface CameraDualStreamSession () <ThingSmartCameraDelegate>

@property (nonatomic, strong) id<ThingSmartCameraType> camera;

@property (nonatomic, assign, readwrite) CameraDualStreamRole role;
@property (nonatomic, copy, readwrite) NSString *devId;
@property (nonatomic, assign, readwrite) BOOL isPreviewing;
@property (nonatomic, assign, readwrite) unsigned long long lastFrameTimestamp;

@end

@implementation CameraDualStreamSession

- (instancetype)initWithDevId:(NSString *)devId p2pType:(NSInteger)p2pType role:(CameraDualStreamRole)role {
    self = [super init];
    if (self) {
        _devId = devId.copy;
        _role = role;
        _camera = [ThingSmartCameraFactory cameraWithP2PType:@(p2pType) deviceId:devId delegate:self];
        // 打开原始/解码帧回调，这样每一路流都能拿到设备侧的帧时间戳(nTimeStamp)，
        // 用来核实两路流截图时刻是否足够接近。该 SDK 字段无正式文档说明是否会
        // 影响内部渲染管线，这里只在本 demo 新增的双流会话上开启，不会影响
        // 现有单流预览/截图（CameraDevice 从未设置过这个字段）。
        if ([(NSObject *)_camera respondsToSelector:@selector(setIsRecvFrame:)]) {
            _camera.isRecvFrame = YES;
        }
    }
    return self;
}

- (void)dealloc {
    [self.camera destory];
    [self.camera disConnect];
}

- (UIView<ThingSmartVideoViewType> *)videoView {
    return self.camera.videoView;
}

- (void)connectAndStartPreview {
    [self.camera connectWithMode:ThingSmartCameraConnectAuto];
}

- (void)stopPreviewAndDisconnect {
    [self.camera stopPreview];
    [self.camera disConnect];
    self.isPreviewing = NO;
}

- (nullable UIImage *)snapshotSavedAtPath:(NSString *)filePath {
    return [self.camera snapShootWithRotateDirection:ThingSmartVideoRotateDirectionUp savedAtPath:filePath thumbnilPath:nil];
}

#pragma mark - ThingSmartCameraDelegate

- (void)cameraDidConnected:(id<ThingSmartCameraType>)camera {
    ThingSmartCameraDefinition definition = (self.role == CameraDualStreamRoleMain) ? ThingSmartCameraDefinitionHigh : ThingSmartCameraDefinitionStandard;
    [camera startPreviewWithDefinition:definition];
}

- (void)cameraDidBeginPreview:(id<ThingSmartCameraType>)camera {
    self.isPreviewing = YES;
    if ([self.delegate respondsToSelector:@selector(dualStreamSessionDidBeginPreview:)]) {
        [self.delegate dualStreamSessionDidBeginPreview:self];
    }
}

- (void)cameraDidStopPreview:(id<ThingSmartCameraType>)camera {
    self.isPreviewing = NO;
}

- (void)cameraDisconnected:(id<ThingSmartCameraType>)camera specificErrorCode:(NSInteger)errorCode {
    self.isPreviewing = NO;
    if ([self.delegate respondsToSelector:@selector(dualStreamSession:didDisconnectWithErrorCode:)]) {
        [self.delegate dualStreamSession:self didDisconnectWithErrorCode:errorCode];
    }
}

- (void)camera:(id<ThingSmartCameraType>)camera didOccurredErrorAtStep:(ThingCameraErrorCode)errStepCode specificErrorCode:(NSInteger)errorCode {
    if ([self.delegate respondsToSelector:@selector(dualStreamSession:didFailAtStep:errorCode:)]) {
        [self.delegate dualStreamSession:self didFailAtStep:errStepCode errorCode:errorCode];
    }
}

- (void)camera:(id<ThingSmartCameraType>)camera thing_didReceiveVideoFrame:(CMSampleBufferRef)sampleBuffer frameInfo:(ThingSmartVideoFrameInfo)frameInfo {
    self.lastFrameTimestamp = frameInfo.nTimeStamp;
}

@end
