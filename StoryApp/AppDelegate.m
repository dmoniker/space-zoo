//
//  AppDelegate.m
//  StoryApp
//
//  Created by Chris Mayer on 14/09/2012.
//  Copyright (c) 2012 CodeStore.co.uk. All rights reserved.
//

#import "AppDelegate.h"

#import "StoryBookViewController.h"

@implementation AppDelegate

NSUserDefaults *defaults;

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions
{
    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    self.storybookViewController = [[StoryBookViewController alloc] initWithNibName:@"StoryBookViewController-iPad" bundle:nil];
    self.window.rootViewController = self.storybookViewController;
    [self.window makeKeyAndVisible];
    return YES;
}

- (void)applicationDidEnterBackground:(UIApplication *)application
{
    defaults = [NSUserDefaults standardUserDefaults];
    [defaults setInteger:self.storybookViewController.chimeOn forKey:@"savedChime"];
    [defaults setInteger:self.storybookViewController.playSound forKey:@"savedSound"];
    [defaults setInteger:self.storybookViewController.playNarr forKey:@"savedNarr"];
    [defaults synchronize];
}

- (void)applicationWillTerminate:(UIApplication *)application
{
    defaults = [NSUserDefaults standardUserDefaults];
    [defaults setInteger:1 forKey:@"savedPage"];
    [defaults synchronize];
}

@end
