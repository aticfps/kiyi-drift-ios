// What the engine does for Input.vibrate_handheld on iOS, line for line, with every exception told.
#import <CoreHaptics/CoreHaptics.h>
#import <Foundation/Foundation.h>
int main(){@autoreleasepool{
	printf("HAPTIC supported %d\n",CHHapticEngine.capabilitiesForHardware.supportsHaptics);
	NSError*e=nil;CHHapticEngine*engine=nil;
	@try{engine=[[CHHapticEngine alloc] initAndReturnError:&e];printf("HAPTIC engine %d %s\n",engine!=nil,e?e.description.UTF8String:"");}@catch(NSException*x){printf("HAPTIC engine threw %s\n",x.description.UTF8String);}
	for(int k=0;k<4;k++){
		float s[]={.034f,.02f,.009f,0.f},a[]={.85f,.6f,.25f,1.f};
		@try{
			e=nil;
			NSDictionary*d=@{CHHapticPatternKeyPattern:@[@{CHHapticPatternKeyEvent:@{CHHapticPatternKeyEventType:CHHapticEventTypeHapticContinuous,CHHapticPatternKeyTime:@(CHHapticTimeImmediate),CHHapticPatternKeyEventDuration:@(s[k]),CHHapticPatternKeyEventParameters:@[@{CHHapticPatternKeyParameterID:@("HapticIntensity"),CHHapticPatternKeyParameterValue:@(a[k])}]}}]};
			CHHapticPattern*p=[[CHHapticPattern alloc] initWithDictionary:d error:&e];
			printf("HAPTIC %.3f pattern %d %s\n",s[k],p!=nil,e?e.description.UTF8String:"");
			e=nil;
			id player=[engine createPlayerWithPattern:p error:&e];
			printf("HAPTIC %.3f player %d %s\n",s[k],player!=nil,e?e.description.UTF8String:"");
			e=nil;
			[player startAtTime:0 error:&e];
			printf("HAPTIC %.3f start %s\n",s[k],e?e.description.UTF8String:"ok");
		}@catch(NSException*x){printf("HAPTIC %.3f threw %s\n",s[k],x.description.UTF8String);}
	}
}return 0;}
