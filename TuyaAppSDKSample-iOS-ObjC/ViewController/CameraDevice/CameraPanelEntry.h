//
//  CameraPanelEntry.h
//  TuyaAppSDKSample-iOS-ObjC
//
//  Copyright (c) 2014-2024 Tuya Inc. (https://developer.tuya.com/)

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface CameraPanelEntry : NSObject

+ (BOOL)openCameraPanelWithDeviceModel:(ThingSmartDeviceModel *)deviceModel;

/// 打开双流预览（主码流+子码流同时拉流）演示页，仅对 IPC 设备生效
+ (BOOL)openDualStreamPanelWithDeviceModel:(ThingSmartDeviceModel *)deviceModel;

@end

NS_ASSUME_NONNULL_END
