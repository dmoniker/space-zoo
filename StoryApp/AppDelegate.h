//
//  AppDelegate.h
//  StoryApp
//
//  Created by Chris Mayer on 14/09/2012.
//  Copyright (c) 2012 CodeStore.co.uk. All rights reserved.
//

#import <UIKit/UIKit.h>

@class StoryBookViewController;

@interface AppDelegate : UIResponder <UIApplicationDelegate>

@property (strong, nonatomic) UIWindow *window;

@property (strong, nonatomic) StoryBookViewController *storybookViewController;

@end
