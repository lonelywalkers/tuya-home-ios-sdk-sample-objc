//
//  CameraLocalPathUtil.h
//  TuyaAppSDKSample-iOS-ObjC
//
//  Copyright (c) 2014-2023 Tuya Inc. (https://developer.tuya.com/)

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface CameraLocalPathUtil : NSObject

/**
 生成一个随机本地地址
 */
+ (NSString *)generateRandomLocalPath;

/**
 生成双流同步截图的保存目录（Documents/dual_stream_snapshot），目录不存在时会自动创建
 */
+ (NSString *)dualStreamSnapshotDirectory;

/**
 生成双流同步截图的文件路径，captureTag 用于标记同一次截图动作（两路流共用同一个 tag，方便核对是否为同一时刻截图），streamLabel 用于区分主/子码流
 */
+ (NSString *)dualStreamSnapshotPathWithCaptureTag:(NSString *)captureTag streamLabel:(NSString *)streamLabel;

@end

NS_ASSUME_NONNULL_END
