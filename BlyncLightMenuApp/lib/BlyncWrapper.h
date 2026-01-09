//
//  BlyncWrapper.h
//  BlyncLightMenuApp
//
//  Created by Craig Carrier on 1/5/25.
//

// BlyncWrapper.h
#ifndef BlyncWrapper_h
#define BlyncWrapper_h

#import <Foundation/Foundation.h>

@interface BlyncWrapper : NSObject

// Method to call the FindDevices function
+ (unsigned char)findDevices:(int *)pnNumberOfBlyncDevices;
+ (unsigned char)turnonredlight:(unsigned char)byDeviceIndex;
+ (unsigned char)turnofflight:(unsigned char)byDeviceIndex;
+ (int)turnonrgblights:(unsigned char)byDeviceIndex byRedLevel:(unsigned char)byRedLevel byGreenLevel:(unsigned char)byGreenLevel byBlueLevel:(unsigned char)byBlueLevel;
+ (Byte)getDeviceType:(unsigned char)byDeviceIndex;
+ (int)getDeviceUniqueId:(unsigned char)byDeviceIndex uniqueId:(unsigned int *)punDeviceId;
+ (void)registerHotPlugCallback:(void(^)(void))callback;
+ (void)registerHotUnplugCallback:(void(^)(void))callback;
@end

#endif /* BlyncWrapper_h */
