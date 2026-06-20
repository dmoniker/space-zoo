//
//  StoryBookViewController.m
//  Story Book App project www.CodeStore.co.uk
//
//  Created by Chris Mayer on 23/08/2010.
//

#import "StoryBookViewController.h"
#import <AudioToolbox/AudioToolbox.h>

#define SYSTEM_VERSION_EQUAL_TO(v) ([[[UIDevice currentDevice] systemVersion] compare:v options:NSNumericSearch] == NSOrderedSame)
#define SYSTEM_VERSION_GREATER_THAN(v) ([[[UIDevice currentDevice] systemVersion] compare:v options:NSNumericSearch] == NSOrderedDescending)
#define SYSTEM_VERSION_GREATER_THAN_OR_EQUAL_TO(v)  ([[[UIDevice currentDevice] systemVersion] compare:v options:NSNumericSearch] != NSOrderedAscending)
#define SYSTEM_VERSION_LESS_THAN(v) ([[[UIDevice currentDevice] systemVersion] compare:v options:NSNumericSearch] == NSOrderedAscending)
#define SYSTEM_VERSION_LESS_THAN_OR_EQUAL_TO(v) ([[[UIDevice currentDevice] systemVersion] compare:v options:NSNumericSearch] != NSOrderedDescending)

static const CGFloat kDesignWidth = 568.0;
static const CGFloat kDesignHeight = 320.0;

@interface StoryBookViewController ()

- (void)configureScreenLayout;
- (void)configureAudioSession;
- (void)applySavedSettings;
- (void)startPageAudio;
- (CGRect)landscapeBounds;

@end

@implementation StoryBookViewController

CALayer* layer;
CALayer* layer2;
CALayer* textLayer;
BOOL blinkOn = NO;
BOOL openClosed = NO;
BOOL pageForward = YES;
BOOL playNarr = YES;
bool chimeOn = NO;
BOOL hasLaidOutPages = NO;
BOOL hasStartedAudio = NO;
int cachedLayoutWidth = 0;
int cachedLayoutHeight = 0;
UIImageView* thisView;
UIImageView* thatView;
float screenBounds;
NSString *iPhone4 = @"";
int bookedPage;

@ synthesize pageNum, chimeOn, playNarr, playSound;

- (CGRect)landscapeBounds {
    CGRect bounds = self.view.bounds;
    if (bounds.size.width < bounds.size.height) {
        bounds = CGRectMake(0, 0, bounds.size.height, bounds.size.width);
    }
    return bounds;
}

- (void)configureScreenLayout {
    CGRect bounds = [self landscapeBounds];
    screenBounds = bounds.size.width;
    screenwidth = (int)bounds.size.width;
    screenheight = (int)bounds.size.height;
    crop = 0;

    CGFloat scaleX = bounds.size.width / kDesignWidth;
    CGFloat scaleY = bounds.size.height / kDesignHeight;

    if (bounds.size.width <= 480.0f) {
        iPhone4 = @"_4_";
    } else {
        iPhone4 = @"";
    }

    buttonMenu.frame = CGRectMake(489.0f * scaleX, 281.0f * scaleY, 82.0f * scaleX, 30.0f * scaleY);
    scrollviewMenu.frame = CGRectMake(335.0f * scaleX, 25.0f * scaleY, 240.0f * scaleX, 264.0f * scaleY);
    imageLayer.frame = CGRectMake(0 + xshift, 0 - crop, screenwidth, screenheight);
}

- (void)configureAudioSession {
    AVAudioSession *audioSession = [AVAudioSession sharedInstance];
    [audioSession setCategory:AVAudioSessionCategoryPlayback
                         mode:AVAudioSessionModeDefault
                      options:AVAudioSessionCategoryOptionMixWithOthers
                        error:&error];
    [audioSession setActive:YES error:&error];
}

- (void)applySavedSettings {
    if (playNarr) {
        appButtonText = @"Voices Off";
        [buttonAppLink setTitle:@"Voices Off" forState:UIControlStateNormal];
    } else {
        appButtonText = @"Voices On";
        [buttonAppLink setTitle:@"Voices On" forState:UIControlStateNormal];
    }

    if (playSound) {
        [sharePrintShowHide setTitle:@"Sound Off" forState:UIControlStateNormal];
    } else {
        [sharePrintShowHide setTitle:@"Sound On" forState:UIControlStateNormal];
    }

    if (chimeOn) {
        [buttonSoundOn setTitle:@"Page Turn Off" forState:UIControlStateNormal];
    } else {
        [buttonSoundOn setTitle:@"Page Turn On" forState:UIControlStateNormal];
    }
}

- (void)startPageAudio {
    [self loadAudio];
    if (!playSound) {
        return;
    }
    if (Audio1) {
        [Audio1 play];
    }
    if (playNarr && Audio2) {
        Audio2.currentTime = 0;
        if (pageNum == 6 || pageNum == 23 || pageNum == 54) {
            [Audio2 playAtTime:Audio2.deviceCurrentTime];
        } else {
            [Audio2 playAtTime:Audio2.deviceCurrentTime + 1.6];
        }
    }
}

- (BOOL)prefersStatusBarHidden
{
    return YES;
}

- (void)viewDidLoad {
    NSDictionary *dictionary = [NSDictionary dictionaryWithContentsOfFile:[[NSBundle mainBundle] pathForResource:@"DefaultUserDefaults" ofType:@"plist"]];
    
    NSNumber *myNum1 = [NSNumber numberWithInt:1];
    NSNumber *myNum2 = [NSNumber numberWithInt:1];
    NSNumber *myNum3 = [NSNumber numberWithInt:0];
    
    NSArray *keys = [NSArray arrayWithObjects:@"savedSound",@"savedNarr",@"savedChime", nil];
    NSArray *objects = [NSArray arrayWithObjects:myNum1, myNum2, myNum3, nil];
    dictionary = [NSDictionary dictionaryWithObjects:objects forKeys:keys];
    
    
    NSUserDefaults  *userDefaults = [NSUserDefaults standardUserDefaults];
    [userDefaults registerDefaults:dictionary];

    pageCount = 57;
    pageNum = 1;
    bookedPage = pageNum;
    chimeOn = [userDefaults integerForKey:@"savedChime"] != 0;
    playNarr = [userDefaults integerForKey:@"savedNarr"] != 0;
    playSound = [userDefaults integerForKey:@"savedSound"] != 0;
    [self applySavedSettings];

    transitiontype=2; //slide
    
    [self configureAudioSession];
    
	//load a page
	[self loadPage];
    
	pageturn=YES;
    
    //Setup slider in menu for correct page values
	[sliderPage setMinimumValue:1];
	[sliderPage setMaximumValue:pageCount];
	sliderPage.value=pageNum;
    
    //Put images into place for animated startup
    
    [self performSelector:@selector(loadRotation) withObject:nil afterDelay:0.0];
    pageForward = YES;
    
    [super viewDidLoad];
	
}


-(IBAction)sliderInput{
    //Respond to input from page selection slider
    jumppage = (int)lround(sliderPage.value);
    
    NSString *sliderString = [[NSString alloc] initWithFormat:@"Page %d of %d",jumppage,pageCount];
    labelPageNumber.text=sliderString;
    //if (jumppage==1) labelPageNumber.text=@"Start";
    //if (jumppage==pageCount) labelPageNumber.text=@"End";
}

-(IBAction)sliderDone{
    pageForward = YES;
   
    //Respond to selection on page selection slider
	pageNum=jumppage;
    NSLog(@"PAgeJump %d",jumppage);
    
    if(playSound){
        playSound = NO;
        [self loadAudio];
        [Audio1 play];
        playSound = YES;
        
    }
    
    if (playNarr && playSound)//
    {
        Audio2.currentTime=0;
        if(pageNum==6 || pageNum==23 || pageNum==54)[Audio2 playAtTime: Audio2.deviceCurrentTime];
        else [Audio2 playAtTime: Audio2.deviceCurrentTime + 1.6];
    }
    
    [self performSelector:@selector(instantTurn)];

    
//    [self performSelector:@selector(pageFW)];
//    
//    [layerAnimation2Next.layer removeAllAnimations];
//    [layerAnimation2Current.layer removeAllAnimations];
//    
//    
//	//first load the current page into the current on-screen imageview
//	pageFilename = [NSString stringWithFormat:@"page%d",pageNum-1];
//     if(screenBounds==480.00) pageFilename = [NSString stringWithFormat:@"page%d_4_",pageNum-1];
//	pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"jpg"];
//	imageCurrent.image = [UIImage imageWithContentsOfFile:pathFilename];
//	//then load the next page into the off-screen imageview
//	[self loadPage];
//    
//    //then load overlay foreground image still
//    pageFilename = [NSString stringWithFormat:@"page%d_layer_3%@",pageNum-1,iPhone4];
//    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
//    layerRotateCurrent.image = [UIImage imageWithContentsOfFile:pathFilename];
//    pageFilename = [NSString stringWithFormat:@"page%d_layer_3%@",pageNum,iPhone4];
//    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
//    layerRotateNext.image = [UIImage imageWithContentsOfFile:pathFilename];
//    pageFilename = [NSString stringWithFormat:@"page%d_layer_2%@",pageNum,iPhone4];
//    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
//    layerAnimation2Current.image = [UIImage imageWithContentsOfFile:pathFilename];
//    pageFilename = [NSString stringWithFormat:@"page%d_layer_2%@",pageNum,iPhone4];
//    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
//    layerAnimation2Next.image = [UIImage imageWithContentsOfFile:pathFilename];
//    
//	
//    imageNext.frame=CGRectMake(screenwidth+xshift,0-crop,screenwidth,screenheight);//+(crop*2));
//    imageCurrent.frame=CGRectMake(0+xshift,0-crop,screenwidth,screenheight);//+(crop*2));
//    layerRotateNext.frame=CGRectMake(screenwidth+xshift,0-crop,screenwidth,screenheight);
//    layerAnimation2Next.frame=CGRectMake(screenwidth+xshift,0-crop,screenwidth,screenheight);
//    layerRotateCurrent.frame=CGRectMake(0,0-crop,screenwidth,screenheight);
//    layerAnimation2Current.frame=CGRectMake(0,0-crop,screenwidth,screenheight);
//    
//    pageturn=NO;
//	//animate the transition between photos
//	[self performSelector:@selector(turnComplete) withObject:nil afterDelay:0.6];
//	[UIView beginAnimations:nil context:NULL];
//	[UIView setAnimationDuration:0.0];
//	
//    imageNext.frame=CGRectMake(0+xshift,0-crop,screenwidth,screenheight);//+(crop*2));
//    imageCurrent.frame=CGRectMake(0+xshift-screenwidth,0-crop,screenwidth,screenheight);//+(crop*2));
//    layerRotateNext.frame=CGRectMake(0,0-crop,screenwidth,screenheight);
//    layerAnimation2Next.frame=CGRectMake(0,0-crop,screenwidth,screenheight);
//    layerRotateCurrent.frame=CGRectMake(-screenwidth,0-crop,screenwidth,screenheight);
//    layerAnimation2Current.frame=CGRectMake(-screenwidth,0-crop,screenwidth,screenheight);
//    
//    textLayer.contents = nil;
//    
//	[UIView commitAnimations];
//	//[self performSelector:@selector(loadLayer) withObject:nil afterDelay:0.6];
//    //NSLog(@"page: %d",pageNum);
//    
//    //elevator up
//    if(pageNum==5){
//        [self performSelector:@selector(elevatorUp) withObject:nil afterDelay:1.6];
//    }
//    
//    //credits
//    if(pageNum==57){
//        layerAnimation2Next.frame=CGRectMake(0,100,screenwidth,1664);
//        [self performSelector:@selector(credits) withObject:nil];
//    }
//    
//    //rotating space station
//    if(pageNum==13 || pageNum==20 || pageNum==54){
//        [self performSelector:@selector(rotatingStation) withObject:nil afterDelay:.6];
//    }
//	
//    //rotating pod eject
//    if(pageNum==35){
//        [self performSelector:@selector(podEject) withObject:nil afterDelay:.1];
//    }
    
}


-(void)loadPage{
    imageLayer4.image = nil;
    layer.hidden = YES;
    layer2.hidden = YES; //tapLayer
    
    //show starfield rotating
    if (pageNum==1 || (pageNum > 10 && pageNum < 13) ||  pageNum==14  ||  pageNum==15  ||  pageNum==21 || pageNum==22 || pageNum==24  || pageNum>54 ) {
        layer.hidden = NO;
    }
    //show still starfield
    else if ( pageNum==9 || pageNum==10 ||  pageNum==13 || (pageNum > 33 && pageNum < 55) ||  pageNum==20  ||  pageNum==25 || pageNum==27 ||  pageNum==28  ||  pageNum==29  ||  pageNum==31 || pageNum==32 ) {
        pageFilename = [NSString stringWithFormat:@"starfieldLarge"];
        pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
        
        imageLayer4.image = [UIImage imageWithContentsOfFile:pathFilename];
        
        [imageLayer4 setFrame:CGRectMake(-740, -897, 1920, 1200)];
    }
    
	//Generate a filename and path to load the page image file
	pageFilename = [NSString stringWithFormat:@"page%d",pageNum];
    if (iPhone4.length > 0) pageFilename = [NSString stringWithFormat:@"page%d_4_",pageNum];
	pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"jpg"];
	
	//load the file into an imageview, ready to display
	imageNext.image = [UIImage imageWithContentsOfFile:pathFilename];
    sliderPage.value=pageNum;
    
    NSString *sliderString = [[NSString alloc] initWithFormat:@"Page %d of %d",pageNum,pageCount];
    labelPageNumber.text=sliderString;
    
    //if (pageNum==1) labelPageNumber.text=@"Start";
    // if (pageNum==pageCount) labelPageNumber.text=@"End";
    if (scrollviewMenu.hidden==NO) [self menuShowHide];
    
}

-(void)loadLayer{
    pageFilename = [NSString stringWithFormat:@"page%d_layer",pageNum];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
    if (!pathFilename) {
        return;
    }

    if (textLayer) {
        [textLayer removeFromSuperlayer];
        textLayer = nil;
    }

    textLayer = [CALayer layer];
        
    [textLayer setFrame:CGRectMake(0,0-crop,screenwidth,screenheight-20)];
    if (pageNum!=1 && pageNum!=6 && pageNum!=9 && pageNum!=10 && pageNum!=14 && pageNum!=15 && pageNum!=17 && pageNum!=18 && pageNum!=19 && pageNum!=24 && pageNum!=25 && pageNum!=26 && pageNum!=27 && pageNum!=28 && pageNum!=30 && pageNum!=31 && pageNum!=33 && pageNum!=35 && pageNum!=38 && pageNum!=40 && pageNum!=46 && pageNum<55) {
        [textLayer setFrame:CGRectMake(0,20-crop,screenwidth,screenheight-20)];
    }
    textLayer.contents = (id) [UIImage imageWithContentsOfFile:pathFilename].CGImage;
        
    [self.view.layer insertSublayer:textLayer atIndex:100];
        
    CABasicAnimation* animation = [CABasicAnimation animationWithKeyPath:@"opacity"];
    [animation setDuration:0.3];
    [animation setFromValue:[NSNumber numberWithFloat:0.3]];
    [animation setToValue:[NSNumber numberWithFloat:1]];
    [textLayer addAnimation:animation forKey:nil];
}

-(void)loadRotation{
    //starfield rotation
    pageFilename = [NSString stringWithFormat:@"starfieldLarge"];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
    
    layer = [CALayer layer];
    
	[layer setFrame:CGRectMake(-740, -897, 1920, 1200)];//4096,2992
    layer.contents = (id) [UIImage imageWithContentsOfFile:pathFilename].CGImage;
    
	[self.view.layer insertSublayer:layer atIndex:3];
    
    CABasicAnimation* animation = [CABasicAnimation animationWithKeyPath:@"transform.rotation"];
    [animation setDuration:300.0];
    [animation setRepeatCount:INT_MAX];
    [animation setFromValue:[NSNumber numberWithFloat:0.0]];
    [animation setToValue:[NSNumber numberWithFloat:-M_PI * 2.0]];
    [layer addAnimation:animation forKey:nil];
    
}

-(void)loadTapAnimation{
    
    //do something here
    
}

-(IBAction)menuShowHide{
    //Show or hide the menu when user taps the menu button
    if (menu==YES){
        menu=NO;
        scrollviewMenu.hidden=YES;
        //[buttonMenu setTitle:@"Menu" forState:UIControlStateNormal];
        
    }else{
        menu=YES;
        scrollviewMenu.hidden=NO;
        //[buttonMenu setTitle:@"Hide" forState:UIControlStateNormal];
    }
}

- (void)loadAudio{
    uint8_t *soundBuffer[256];
	NSData *audioData;
    NSString *audioPath;
    //clear currently loaded audio files
    if (playSound==NO || pageNum==1 || pageNum==2 || pageNum==6 || pageNum==7 || pageNum==8 || pageNum==11 || pageNum==14 || pageNum==24 || pageNum==28 || pageNum==36 || pageNum==47 || pageNum==52 || pageNum==54 || pageNum==57 ){
        [Audio1 release];
        Audio1 = nil;
        
        //Load background music MP3 (confusingly called narrate!)
        audioFilename = [NSString stringWithFormat:@"page%d_narrate", pageNum];
        if (pageNum>2 && pageNum < 6) {
            audioFilename = [NSString stringWithFormat:@"page%d_narrate", 2];
        } else if (pageNum >8 && pageNum < 11) {
            audioFilename = [NSString stringWithFormat:@"page%d_narrate", 8];
        } else if (pageNum >10 && pageNum < 14) {
            audioFilename = [NSString stringWithFormat:@"page%d_narrate", 1];
        } else if (pageNum >14 && pageNum < 24) {
            audioFilename = [NSString stringWithFormat:@"page%d_narrate", 14];
        } else if (pageNum >24 && pageNum < 28) {
            audioFilename = [NSString stringWithFormat:@"page%d_narrate", 24];
        } else if (pageNum >28 && pageNum < 36) {
            audioFilename = [NSString stringWithFormat:@"page%d_narrate", 28];
        } else if (pageNum > 36 && pageNum < 47) {
            audioFilename = [NSString stringWithFormat:@"page%d_narrate", 36];
        } else if (pageNum > 47 && pageNum < 52) {
            audioFilename = [NSString stringWithFormat:@"page%d_narrate", 47];
        } else if (pageNum > 52 && pageNum < 54) {
            audioFilename = [NSString stringWithFormat:@"page%d_narrate", 52];
        } else if (pageNum > 54 && pageNum < 57) {
            audioFilename = [NSString stringWithFormat:@"page%d_narrate", 54];
        } else if (pageNum == 57) {
            audioFilename = [NSString stringWithFormat:@"page%d_narrate", 57];
        }
        
        audioPath = [[NSBundle mainBundle] pathForResource:audioFilename ofType:@"mp3"];
        if (audioPath) {
            audioData = [NSData dataWithContentsOfFile:audioPath options:NSDataReadingMappedIfSafe error:nil];
            if (audioData) {
                [audioData getBytes:soundBuffer length:256];
                Audio1 = [[AVAudioPlayer alloc] initWithData:audioData error:&error];
                if(pageNum < 57) Audio1.numberOfLoops = -1;
                else Audio1.numberOfLoops = 0;
                
                if (pageNum == 57) Audio1.volume = 1.0;
                else if (pageNum == 52 || pageNum == 53) Audio1.volume = 0.25;
                else Audio1.volume = 0.4;
            }
        }
    }
	[Audio2 release];
    Audio2 = nil;
    
    //Load narration MP3 (confusingly called tap!)
    audioFilename = [NSString stringWithFormat:@"page%d_tap", pageNum];
    audioPath = [[NSBundle mainBundle] pathForResource:audioFilename ofType:@"mp3"];
    if (audioPath) {
        audioData = [NSData dataWithContentsOfFile:audioPath options:NSDataReadingMappedIfSafe error:nil];
        if (audioData) {
            [audioData getBytes:soundBuffer length:256];
            Audio2 = [[AVAudioPlayer alloc] initWithData:audioData error:&error];
            Audio2.numberOfLoops = 0;
            Audio2.volume = 1.0;
        }
    }
    
    if (Audio1) [Audio1 prepareToPlay];
    if (Audio2) {
        if (chimeOn) [Audio2 setDelegate:(id)self];
        [Audio2 prepareToPlay];
    }

}

- (void)audioPlayerDidFinishPlaying:(AVAudioPlayer *)player successfully:(BOOL)flag {
    uint8_t *soundBuffer[256];
	NSData *audioData;
    NSString *audioPath;
    [Audio3 release];
    // NSLog(@"audio3 released - pageNum %d",pageNum);
    
    //Load narration MP3 (confusingly called tap!)
    audioFilename = [NSString stringWithFormat:@"bambooChimeNew"];
    audioPath = [[NSBundle mainBundle] pathForResource:audioFilename ofType:@"mp3"];
    if (audioPath) {
        audioData = [NSData dataWithContentsOfFile:audioPath options:NSDataReadingMappedIfSafe error:nil];
        if (audioData) {
            [audioData getBytes:soundBuffer length:256];
            Audio3 = [[AVAudioPlayer alloc] initWithData:audioData error:&error];
            Audio3.numberOfLoops = 0;
            Audio3.volume = 0.3;
            [Audio3 prepareToPlay];
            if (pageNum==23 || pageNum==24) {
                [Audio3 playAtTime: Audio3.deviceCurrentTime];
            } else {
                [Audio3 playAtTime: Audio3.deviceCurrentTime + 1];
            }
        }
    }
}

//RANDOM BLINKING ALGORITHM
- (void)fireMethod:(id)sender{
    int randNum;
    randNum = rand() % 15 + 1;//arc4random();  //set the random no acc. to your requirement
    //if(blinkOn)[self blink];
    if(blinkOn)[self  performSelector:@selector(blink) withObject:nil afterDelay:2];
    if(blinkOn)[self  performSelector:@selector(blink) withObject:nil afterDelay:2.2];
    if(blinkOn)[self  performSelector:@selector(fireMethod:) withObject:nil afterDelay:randNum];
}

-(void)blink{
    if (!openClosed){
        [layerAnimation2Current setHidden:YES];
        [layerAnimation2Next setHidden:YES];
        openClosed = YES;
    }
    else{
        [layerAnimation2Current setHidden:NO];
        [layerAnimation2Next setHidden:NO];
        openClosed = NO;
    }
}

-(void)elevatorUp{
    if(pageForward)thisView = layerAnimation2Next;
    else thisView = layerAnimation2Current;
    [UIView animateWithDuration:0.05 animations:^{
        //Move the image view up (elevator)
        thisView.frame = CGRectMake(thisView.frame.origin.x, -600, screenwidth, screenheight);
    }];
}

-(void)credits{
    if(pageForward)thisView = layerAnimation2Next;
    else thisView = layerAnimation2Current;

    [UIView animateWithDuration:100.0
                          delay:1.0
                        options:UIViewAnimationOptionCurveLinear
                     animations:^{
        thisView.frame = CGRectMake(thisView.frame.origin.x, -1484, screenwidth, 1664);
    } completion:nil];
}

-(void)rotatingStation{
    if(pageForward)thisView = layerAnimation2Next;
    else thisView = layerAnimation2Current;
    CABasicAnimation* animation = [CABasicAnimation animationWithKeyPath:@"transform.rotation"];
    [animation setDuration:100.0];
    [animation setRepeatCount:INT_MAX];
    [animation setFromValue:[NSNumber numberWithFloat:0.0]];
    [animation setToValue:[NSNumber numberWithFloat:-M_PI * 2.0]];
    [thisView.layer addAnimation:animation forKey:nil];
}

-(void)podEject{
    if(pageForward)thisView = layerAnimation2Next;
    else thisView = layerAnimation2Current;
    CABasicAnimation* animation2 = [CABasicAnimation animationWithKeyPath:@"transform.scale.x"];
    [animation2 setDuration:60.0];
    [animation2 setRepeatCount:0];
    [animation2 setFromValue:[NSNumber numberWithFloat:1]];
    [animation2 setToValue:[NSNumber numberWithFloat:0]];
    animation2.removedOnCompletion = NO;
    animation2.fillMode = kCAFillModeForwards;
    animation2.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
    [thisView.layer addAnimation:animation2 forKey:nil];
    CABasicAnimation* animation3 = [CABasicAnimation animationWithKeyPath:@"transform.scale.y"];
    [animation3 setDuration:60.0];
    [animation3 setRepeatCount:0];
    [animation3 setFromValue:[NSNumber numberWithFloat:1]];
    [animation3 setToValue:[NSNumber numberWithFloat:0]];
    animation3.fillMode = kCAFillModeForwards;
    animation3.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
    animation3.removedOnCompletion = NO;
    [thisView.layer addAnimation:animation3 forKey:nil];
}

-(void)instantTurn{
    pageForward = YES;
    
    [layerAnimation2Next.layer removeAllAnimations];
    [layerAnimation2Current.layer removeAllAnimations];
	
    if (pageNum > 1) {
        pageFilename = [NSString stringWithFormat:@"page%d",pageNum-1];
        if (iPhone4.length > 0) pageFilename = [NSString stringWithFormat:@"page%d_4_",pageNum-1];
        pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"jpg"];
        imageCurrent.image = [UIImage imageWithContentsOfFile:pathFilename];
    } else {
        imageCurrent.image = nil;
    }
	
	[self loadPage];
    
    if (pageNum > 1) {
        pageFilename = [NSString stringWithFormat:@"page%d_layer_3%@",pageNum-1,iPhone4];
        pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
        layerRotateCurrent.image = [UIImage imageWithContentsOfFile:pathFilename];
        pageFilename = [NSString stringWithFormat:@"page%d_layer_2%@",pageNum-1,iPhone4];
        pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
        layerAnimation2Current.image = [UIImage imageWithContentsOfFile:pathFilename];
    } else {
        layerRotateCurrent.image = nil;
        layerAnimation2Current.image = nil;
    }

    pageFilename = [NSString stringWithFormat:@"page%d_layer_3%@",pageNum,iPhone4];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
    layerRotateNext.image = [UIImage imageWithContentsOfFile:pathFilename];
    pageFilename = [NSString stringWithFormat:@"page%d_layer_2%@",pageNum,iPhone4];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
    layerAnimation2Next.image = [UIImage imageWithContentsOfFile:pathFilename];
	
    imageNext.frame=CGRectMake(0+xshift,0-crop,screenwidth,screenheight);
    imageCurrent.frame=CGRectMake(0+xshift-screenwidth,0-crop,screenwidth,screenheight);
    layerRotateNext.frame=CGRectMake(0,0-crop,screenwidth,screenheight);
    layerRotateCurrent.frame=CGRectMake(-screenwidth,0-crop,screenwidth,screenheight);
    layerAnimation2Next.frame=CGRectMake(0,0-crop,screenwidth,screenheight);
    layerAnimation2Current.frame=CGRectMake(-screenwidth,0-crop,screenwidth,screenheight);
    
    if (textLayer) {
        [textLayer removeFromSuperlayer];
        textLayer = nil;
    }
    
    if (pageNum == 6 || pageNum == 36) {
        layerAnimation2Current.image = nil;
    }
    
	[self loadLayer];
    
    
    //elevator
    if(pageNum==5){
        [self performSelector:@selector(elevatorUp) withObject:nil afterDelay:1.6];
    }
    
    //credits
    if(pageNum==57){
        layerAnimation2Next.frame=CGRectMake(0,150,screenwidth,1664);
        //layerAnimation2Current.frame=CGRectMake(-screenwidth,0-crop,screenwidth,1664);
        [self performSelector:@selector(credits) withObject:nil];
    }
    
    //rotating space station
    if(pageNum==13 || pageNum==20 || pageNum==54){
        [self performSelector:@selector(rotatingStation) withObject:nil afterDelay:0];
    }
	
    //rotating pod eject
    if(pageNum==35){
        [self performSelector:@selector(podEject) withObject:nil afterDelay:.6];
    }
}

-(void)pageFW{
    pageForward = YES;
    blinkOn = NO;
    //    [layerAnimation2Next setImage:nil];
    //    [layerAnimation2Current setImage:nil];
    [layerAnimation2Next.layer removeAllAnimations];
    [layerAnimation2Current.layer removeAllAnimations];
	
	//called when the user swipes from right to left on the screen
	//first load the current page into the current on-screen imageview
	pageFilename = [NSString stringWithFormat:@"page%d",pageNum-1];
     if (iPhone4.length > 0) pageFilename = [NSString stringWithFormat:@"page%d_4_",pageNum-1];
	pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"jpg"];
	imageCurrent.image = [UIImage imageWithContentsOfFile:pathFilename];
	
	//then load the next page into the off-screen imageview
	[self loadPage];
    
    //then load rotating image still
    pageFilename = [NSString stringWithFormat:@"page%d_layer_3%@",pageNum-1,iPhone4];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
    layerRotateCurrent.image = [UIImage imageWithContentsOfFile:pathFilename];
    pageFilename = [NSString stringWithFormat:@"page%d_layer_3%@",pageNum,iPhone4];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
    layerRotateNext.image = [UIImage imageWithContentsOfFile:pathFilename];
    
    //nextAnimated Layer
    pageFilename = [NSString stringWithFormat:@"page%d_layer_2%@",pageNum-1,iPhone4];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
    layerAnimation2Current.image = [UIImage imageWithContentsOfFile:pathFilename];
    pageFilename = [NSString stringWithFormat:@"page%d_layer_2%@",pageNum,iPhone4];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];
    layerAnimation2Next.image = [UIImage imageWithContentsOfFile:pathFilename];
	
    imageNext.frame=CGRectMake(screenwidth+xshift,0-crop,screenwidth,screenheight);//+(crop*2));
    imageCurrent.frame=CGRectMake(0+xshift,0-crop,screenwidth,screenheight);//+(crop*2));
    layerRotateNext.frame=CGRectMake(screenwidth+xshift,0-crop,screenwidth,screenheight);
    layerRotateCurrent.frame=CGRectMake(0,0-crop,screenwidth,screenheight);
    layerAnimation2Next.frame=CGRectMake(screenwidth+xshift,0-crop,screenwidth,screenheight);
    layerAnimation2Current.frame=CGRectMake(0,0-crop,screenwidth,screenheight);
    
    pageturn=NO;
	[self performSelector:@selector(turnComplete) withObject:nil afterDelay:0.6];
	[UIView animateWithDuration:0.6 animations:^{
    imageNext.frame=CGRectMake(0+xshift,0-crop,screenwidth,screenheight);
    imageCurrent.frame=CGRectMake(0+xshift-screenwidth,0-crop,screenwidth,screenheight);
    layerRotateNext.frame=CGRectMake(0,0-crop,screenwidth,screenheight);
    layerRotateCurrent.frame=CGRectMake(-screenwidth,0-crop,screenwidth,screenheight);
    layerAnimation2Next.frame=CGRectMake(0,0-crop,screenwidth,screenheight);
    layerAnimation2Current.frame=CGRectMake(-screenwidth,0-crop,screenwidth,screenheight);
    }];
    
    textLayer.contents=nil; //clear out old text
    //clear out ship on page 5
    if (pageNum == 6  || pageNum == 36) {
        layerAnimation2Current.image = nil;
    }
    
	[self performSelector:@selector(loadLayer) withObject:nil afterDelay:0.6];
    
    
    //elevator
    if(pageNum==5){
        [self performSelector:@selector(elevatorUp) withObject:nil afterDelay:1.6];
    }
    
    //credits
    if(pageNum==57){
        layerAnimation2Next.frame=CGRectMake(0,100,screenwidth,1664);
        [self performSelector:@selector(credits) withObject:nil];
    }
    
    //rotating space station
    if(pageNum==13 || pageNum==20 || pageNum==54){
        [self performSelector:@selector(rotatingStation) withObject:nil afterDelay:.6];
    }
	
    //rotating pod eject
    if(pageNum==35){
        [self performSelector:@selector(podEject) withObject:nil afterDelay:.6];
    }
	
	
}
-(void)pageBW{
    pageForward = NO;
    blinkOn = NO;
    //    [layerAnimation2Next release];
    //    [layerAnimation2Current release];
    [layerAnimation2Next.layer removeAllAnimations];
    [layerAnimation2Current.layer removeAllAnimations];
	
	//called when the user swipes from left to right on the screen
	//first load the current page into the current on-screen imageview
	pageFilename = [NSString stringWithFormat:@"page%d",pageNum];
    if (iPhone4.length > 0) pageFilename = [NSString stringWithFormat:@"page%d_4_",pageNum];
	pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"jpg"];
	imageCurrent.image = [UIImage imageWithContentsOfFile:pathFilename];
    
    //then load rotating image still
    pageFilename = [NSString stringWithFormat:@"page%d_layer_3%@",pageNum,iPhone4];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];//@"png"];
    layerRotateCurrent.image = [UIImage imageWithContentsOfFile:pathFilename];
    pageFilename = [NSString stringWithFormat:@"page%d_layer_3%@",pageNum+1,iPhone4];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];//@"png"];
    layerRotateNext.image = [UIImage imageWithContentsOfFile:pathFilename];
    
    //nextAnimated Layer
    pageFilename = [NSString stringWithFormat:@"page%d_layer_2%@",pageNum,iPhone4];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];//@"png"];
    layerAnimation2Current.image = [UIImage imageWithContentsOfFile:pathFilename];
    pageFilename = [NSString stringWithFormat:@"page%d_layer_2%@",pageNum+1,iPhone4];
    pathFilename = [[NSBundle mainBundle] pathForResource:pageFilename ofType:@"png"];//@"png"];
    layerAnimation2Next.image = [UIImage imageWithContentsOfFile:pathFilename];
    
    imageNext.frame=CGRectMake(0+xshift,0-crop,screenwidth,screenheight);//+(crop*2));
    imageCurrent.frame=CGRectMake(0+xshift-screenwidth,0-crop,screenwidth,screenheight);//+(crop*2));
    layerRotateNext.frame=CGRectMake(0,0-crop,screenwidth,screenheight);
    layerRotateCurrent.frame=CGRectMake(0-screenwidth,0-crop,screenwidth,screenheight);
    layerAnimation2Next.frame=CGRectMake(0,0-crop,screenwidth,screenheight);
    layerAnimation2Current.frame=CGRectMake(0-screenwidth,0-crop,screenwidth,screenheight);
	
	pageturn=NO;
	[self performSelector:@selector(loadPage) withObject:nil afterDelay:0.6];
	[self performSelector:@selector(turnComplete) withObject:nil afterDelay:0.6];
	[UIView animateWithDuration:0.6 animations:^{
    imageNext.frame=CGRectMake(screenwidth+xshift,0-crop,screenwidth,screenheight);
    imageCurrent.frame=CGRectMake(0+xshift,0-crop,screenwidth,screenheight);
    layerRotateNext.frame=CGRectMake(screenwidth,0-crop,screenwidth,screenheight);
    layerRotateCurrent.frame=CGRectMake(0,0-crop,screenwidth,screenheight);
    layerAnimation2Next.frame=CGRectMake(screenwidth,0-crop,screenwidth,screenheight);
    if(pageNum==56){
        layerAnimation2Next.frame=CGRectMake(screenwidth,0-crop,screenwidth,1664);
    }
    layerAnimation2Current.frame=CGRectMake(0,0-crop,screenwidth,screenheight);
    }];
    
    
    textLayer.contents=nil; //clear out old text
    
    //clear out ship on page 5
    if (pageNum == 4 || pageNum == 34) {
        layerAnimation2Next.image = nil;
    }
    
	[self performSelector:@selector(loadLayer) withObject:nil afterDelay:0.6];
    
    //elevator Up
    if(pageNum==5){
        [self performSelector:@selector(elevatorUp) withObject:nil afterDelay:1.6];
    }
    
    //rotating space station
    if(pageNum==13 || pageNum==20 || pageNum==54){
        [self performSelector:@selector(rotatingStation) withObject:nil afterDelay:.6];
    }
    
    //rotating pod eject
    if(pageNum==35){
        [self performSelector:@selector(podEject) withObject:nil afterDelay:.6];
    }
	
}

- (void)turnComplete{
	pageturn=YES;
}

// Override to allow orientations other than the default portrait orientation.
- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    return UIInterfaceOrientationMaskLandscape;
}

- (BOOL)shouldAutorotate {
    return YES;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGRect bounds = [self landscapeBounds];
    int layoutWidth = (int)bounds.size.width;
    int layoutHeight = (int)bounds.size.height;
    if (layoutWidth <= 0 || layoutHeight <= 0) {
        return;
    }
    if (layoutWidth == cachedLayoutWidth && layoutHeight == cachedLayoutHeight && hasLaidOutPages) {
        return;
    }
    cachedLayoutWidth = layoutWidth;
    cachedLayoutHeight = layoutHeight;
    [self configureScreenLayout];
    [self instantTurn];
    hasLaidOutPages = YES;

    if (!hasStartedAudio) {
        hasStartedAudio = YES;
        [self startPageAudio];
    }
}


- (void)didReceiveMemoryWarning {
	// Releases the view if it doesn't have a superview.
    [super didReceiveMemoryWarning];
}

- (void)viewDidUnload {
	// Release any retained subviews of the main view.
	// e.g. self.myOutlet = nil;
}


- (void)dealloc {
    [super dealloc];
}

- (void) touchesBegan:(NSSet *)touches withEvent:(UIEvent *)event
{
	UITouch *touch = [touches anyObject];
	//register the x,y co-ordinates of where the user has touched
	swipestartpoint = [touch locationInView:self.view];
}

- (void)touchesEnded:(NSSet *)touches withEvent:(UIEvent *)event {
	
	UITouch *touch = [touches anyObject];
	CGPoint currentPosition = [touch locationInView:self.view];
	
	//recognise 'previous page' gesture
	if (((currentPosition.x>swipestartpoint.x+100 && pageNum>1 && pageturn==YES && transitiontype<4) || (currentPosition.x<swipestartpoint.x-100 && pageNum>1 && pageturn==YES && transitiontype==4))) {
        
		pageNum=pageNum-1;
        
        if(playSound){
            playSound = NO;
            [self loadAudio];
            [Audio1 play];
            playSound = YES;
            
        }
        
        if (playNarr && playSound)//
        {
            Audio2.currentTime=0;
            if(pageNum==6 || pageNum==23 || pageNum==54)[Audio2 playAtTime: Audio2.deviceCurrentTime];
            else [Audio2 playAtTime: Audio2.deviceCurrentTime + 1.6];
        }
        
        [self performSelector:@selector(pageBW)];
		
	}
	//recognise 'next page' gesture
	if (((currentPosition.x<swipestartpoint.x-100 && pageNum<pageCount && pageturn==YES && transitiontype<4 && pageNum>0) || (currentPosition.x>swipestartpoint.x+100 && pageNum<pageCount && pageturn==YES && transitiontype==4 && pageNum>0))) {
        
		pageNum=pageNum+1;
		if(playSound){
            [self loadAudio];
            [Audio1 play];
        }
        
        if (playNarr && playSound)//
		{
            Audio2.currentTime=0;
            if(pageNum==6 || pageNum==23 || pageNum==54)[Audio2 playAtTime: Audio2.deviceCurrentTime];
            else [Audio2 playAtTime: Audio2.deviceCurrentTime + 1.6];
            
        }
        
		[self performSelector:@selector(pageFW)];
		
	}
    
    //the user has tapped, play page tap sound effect
    if (((currentPosition.x>swipestartpoint.x-40) && (currentPosition.x<swipestartpoint.x+40) && (currentPosition.y>swipestartpoint.y-40) && (currentPosition.y<swipestartpoint.y+40))) {
        scrollviewMenu.hidden=YES;
        
    }
	touchended=YES;
}

- (void)touchesMoved:(NSSet *)touches withEvent:(UIEvent *)event {
    //Drawing & coloring code for the activity pages
}

-(IBAction)toggleVox{
    if(!playNarr){
        playNarr = YES;
        appButtonText = @"Voices Off";
        [buttonAppLink setTitle:@"Voices Off" forState:UIControlStateNormal];
        if (Audio2) {
            [Audio2 play];
        }
    }else{
        playNarr = NO;
        appButtonText = @"Voices On";
        [buttonAppLink setTitle:@"Voices On" forState:UIControlStateNormal];
        if (Audio2) {
            [Audio2 stop];
        }
    }
}

-(IBAction)toggleSound{
    if(!playSound){
        playSound = YES;
        [self startPageAudio];
        [sharePrintShowHide setTitle:@"Sound Off" forState:UIControlStateNormal];
    }
    else{
        playSound = NO;
        if (Audio1) [Audio1 stop];
        if (Audio2) [Audio2 stop];
        [sharePrintShowHide setTitle:@"Sound On" forState:UIControlStateNormal];
    }
}

-(IBAction)playChime{
    chimeOn = !chimeOn;
    if(chimeOn){
        [buttonSoundOn setTitle:@"Page Turn Off" forState:UIControlStateNormal];
        if (Audio2) {
            [Audio2 setDelegate:(id)self];
        }
    }
    else{
        [buttonSoundOn setTitle:@"Page Turn On" forState:UIControlStateNormal];
        if (Audio2) {
            [Audio2 setDelegate:nil];
        }
    }
}



@end
