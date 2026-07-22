//
//  CameraDualStreamSession.h
//  TuyaAppSDKSample-iOS-ObjC
//
//  Copyright (c) 2014-2024 Tuya Inc. (https://developer.tuya.com/)
//
//  一个 CameraDualStreamSession 对应一路独立的 IPC 视频流：内部通过
//  ThingSmartCameraFactory 为同一个 devId 创建一个独立的 id<ThingSmartCameraType>
//  连接对象，可各自指定清晰度（主码流 HD / 子码流 SD），从而实现"双流并行拉取"。
//
//  注意：ThingSmartCameraKit 并未提供"主码流/子码流同时下发"的专门 API，
//  这里采用的是对同一台设备建立两个独立会话、分别以不同清晰度拉流的方案，
//  详见需求 issue 中的调研结论。

#import <Foundation/Foundation.h>
#import <ThingSmartCameraBase/ThingSmartCameraBase.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, CameraDualStreamRole) {
    CameraDualStreamRoleMain = 0, // 主码流，高清 ThingSmartCameraDefinitionHigh
    CameraDualStreamRoleSub  = 1, // 子码流，标清 ThingSmartCameraDefinitionStandard
};

@class CameraDualStreamSession;

@protocol CameraDualStreamSessionDelegate <NSObject>

@optional
- (void)dualStreamSessionDidBeginPreview:(CameraDualStreamSession *)session;
- (void)dualStreamSession:(CameraDualStreamSession *)session didDisconnectWithErrorCode:(NSInteger)errorCode;
- (void)dualStreamSession:(CameraDualStreamSession *)session didFailAtStep:(ThingCameraErrorCode)step errorCode:(NSInteger)errorCode;

@end

@interface CameraDualStreamSession : NSObject

@property (nonatomic, assign, readonly) CameraDualStreamRole role;
@property (nonatomic, copy, readonly) NSString *devId;
@property (nonatomic, assign, readonly) BOOL isPreviewing;

/// 渲染视图，直接挂载到 UI 即可显示对应这一路流的实时画面
@property (nonatomic, strong, readonly) UIView<ThingSmartVideoViewType> *videoView;

/// 最近一次收到的解码帧时间戳（设备侧时间戳，单位毫秒），用于核实两路流截图时间是否接近；尚未收到帧时为 0
@property (nonatomic, assign, readonly) unsigned long long lastFrameTimestamp;

@property (nonatomic, weak) id<CameraDualStreamSessionDelegate> delegate;

- (instancetype)initWithDevId:(NSString *)devId p2pType:(NSInteger)p2pType role:(CameraDualStreamRole)role;

- (void)connectAndStartPreview;
- (void)stopPreviewAndDisconnect;

/// 同步获取当前这一路流的解码帧并保存到 filePath，返回截图 UIImage（失败返回 nil）
- (nullable UIImage *)snapshotSavedAtPath:(NSString *)filePath;

@end

NS_ASSUME_NONNULL_END
