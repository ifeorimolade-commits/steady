# Steady

A small SwiftUI lab for testing two ways people with limited movement select things on screen. I built it to explore questions like the ones brain computer interfaces raise: how does the feel of a cursor, its spring and its timing change how fast someone can choose?

## What it does

**Drag + Dwell.** Drag anywhere to move a soft cursor, the way a trackpad or a neural decoder moves a pointer. Flick it and it keeps going in the direction you were heading, then settles on a spring. Rest on a choice and a ring fills around it. When the ring closes, that choice is selected. No tap needed.

**Switch Scan.** The highlight steps through the choices on its own. One tap anywhere selects whatever is lit. This is how many people who rely on a single reliable movement (a switch, a blink, a head nod) use a device.

**Tune.** The slider panel changes the cursor's spring response and damping, the dwell time and the scan speed while you use it.

**Measure.** Every selection is timed. The bar at the bottom shows the count, average and median time to select, so a tuning change is judged by numbers, not by feel.

## Demo

https://github.com/user-attachments/assets/e9de333a-6ec0-4ccb-be99-c4d959fbefa3



A 30 second walkthrough: dwell selections, switch scanning, the Tune panel, then dwell again after tuning.

## A first test

I ran 10 timed selections in each mode on an iPhone simulator, as one tester (me), so treat these as a pilot, not a study.

| Setup | Median time to select |
| --- | --- |
| Drag + Dwell (0.9s dwell, 0.85 damping) | 1.1s |
| Switch Scan (1.1s per step) | 3.2s |
| Drag + Dwell (1.3s dwell, 0.80 damping) | 1.6s |

Dwell was about three times faster than scanning for me. Raising the dwell time added roughly half a second, almost exactly the extra hold time, so the hold dominates selection time more than the cursor spring does. I changed two settings at once in the last run, so the next test should change one at a time.

One thing the first build got wrong: the timer started when the screen opened, so a long pause counted as a slow selection and the average hit 267s while the median sat at 3.7s. Now the clock starts when you start moving (or when a scan begins), and the median is what I report.

## Details I cared about

- The cursor tracks the finger 1:1 while dragging, with no animation on the input path.
- On release, the landing point is projected from the release velocity using the same deceleration curve iOS uses for scrolling, then the cursor settles with a spring.
- After a selection, the cursor has to leave that choice before it can select it again, so resting does not cause repeat selections.
- Haptics fire on each scan step and on every selection.
- VoiceOver: every choice is a labeled button with its own action, and each selection is announced.
- Reduce Motion: springs and pulses switch to short, gentle transitions.

## Run it

1. Open `Steady.swiftpm` in Xcode 15 or later (or Swift Playgrounds 4.4+ on a Mac or iPad).
2. Pick an iPhone or iPad simulator, or your own device.
3. Press Run.

Requires iOS 17.

## Built with

SwiftUI, Observation (`@Observable`), `DragGesture` velocity, spring animations, `TimelineView`, `sensoryFeedback`, accessibility actions and announcements.

## Next ideas

- Export session times as CSV for analysis in Python or R.
- Add a target size setting and compare selection time against Fitts's law.
- Try an eye tracking or head pointer input as a third mode.
