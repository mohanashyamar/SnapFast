import SwiftUI
import WidgetKit

@main
struct FastingWidgetBundle: WidgetBundle {
  var body: some Widget {
    FastingHomeWidget()
    FastingLiveWidget()
  }
}
