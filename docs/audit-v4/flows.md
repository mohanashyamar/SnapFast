# Flows

Tap counts start from the named screen and count a finger tap. A sheet open is one tap. Typing is not a tap.

## First run to first fast

1. Welcome, Continue (1).
2. Wake, a choice, Continue (2).
3. Modes, a choice, Continue (2).
4. Health acknowledgement, Continue (2).
5. Body, Continue (2).
6. Plan, a protocol, finish (2).
7. Today, Start fast when the window is closed (1).

About 12 taps before a fast exists, and the health step cannot be skipped. Friction: the welcome step spends the tallest region on empty sage (`onboarding-0-light.png`). Just start skips the questions, which is the short path. Zero and BodyFast also ask a short goal before the timer. Fastic and Simple put a long quiz and a paywall before the timer. SnapFast does not.

## Start a fast

Today, Start fast. 1 tap. No confirm and no undo (`today_screen.dart:456`). Zero's public timer starts from one popular-plan tap as well. The SnapFast gap is the missing undo, and the protocol sheet that clips the last plan (`start-sheet-light.png`).

## End a fast and log

Today, End fast (1). The code opens Fast complete when the elapsed time meets the target and faith is off (`today_screen.dart:682`). The 360 capture after that tap shows the eating home and not the sheet (`today-complete-light.png`). Logging the meal is a second tap, Snap a meal, then a search or a hand entry. Zero ends from the same timer button. Fastic adds a meal scanner on the way out. SnapFast's hand entry works offline (`snap-offline-light.png`).

## Review the week

Today stones are on the first screen. Progress is one tab tap. The curve for calories is below the tab bar on 360 (`progress-light.png`). Journal is one tab and shows seven day names. Zero and BodyFast put the week on the timer or a calendar. Calm's public streak calendar is a month grid. SnapFast is a strip, and a miss and a rest are the same slate.

## Join a circle or a challenge

Me, Circles, two taps. With Firebase off the page is the offline store (`providers.dart:92`). A challenge is Me, Challenges, then a plan choice, three taps, and it saves locally. Fastic uses public challenges with accounts. SnapFast challenges do not need an account. Circles do, and the account cannot finish until the continue URL is set.

## Upgrade

Me, SnapFast Pro, a plan card, Continue. Four taps. Restore is a fifth control and sits under the tab bar at 360 (`paywall-light.png`). The store returns no product until Play Console has `snapfast_premium` and `snapfast_lifetime`. Fastic and Simple show a paywall after a quiz, with a price. SnapFast shows the plan words and does not invent a price. That is the right copy until the store answers. The control that is missing on screen is Restore.
