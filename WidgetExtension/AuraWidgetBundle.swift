import WidgetKit
import SwiftUI

@main
struct AuraWidgetBundle: WidgetBundle {
    var body: some Widget {
        AuraWidget<DigitalClockK>()
        AuraWidget<AnalogClockK>()
        AuraWidget<DateK>()
        AuraWidget<CalendarK>()
        AuraWidget<PhotoK>()
        AuraWidget<CollageK>()
        AuraWidget<CountdownK>()
        AuraWidget<QuoteK>()
        AuraWidget<HabitsK>()
        AuraWidget<ProgressK>()
        AuraWidget<BatteryK>()
        AuraWidget<TextK>()
        AuraWidget<EmojiK>()
        AuraWidget<NoteK>()
        AuraWidget<FitnessK>()
        AuraLiveActivity()
    }
}
