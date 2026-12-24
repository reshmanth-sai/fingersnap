# Finger snap detection benchmark (accuracy, delay, CPU)

Measured 2026-12-24 on an Apple M5, macOS 27.2.1 (26B131). "Measured" below means produced by the scripts at the end of this file. No live microphone was used, so every live-room figure is **not measured**.

**Bottom line**
- Apple's built-in classifier is good at isolated snaps: 98% of 133 one-snap recordings at 1.0 s window, 0.75 overlap, 0.8 threshold, with 1.3 false triggers per hour on 5.39 h of read speech (7 events).
- A loudness-spike detector catches 99% of the same snaps but is unusable alone: 280 to 1,129 false triggers per hour on the same speech.
- Main weakness: **snapping while someone is talking**. The same classifier setting caught only 26% of snaps mixed at the same peak level as speech, and 59% when the snap peak was 10 dB louder.
- Look-alikes that fool it: opening cans, claps and water drops. Typing, mouse clicks, knocks and coughs rarely did.
- Suggested starting point: 1.0 s window, overlap 0.75, threshold 0.8. Median delay 0.25 s, about 2% of one core.

## Accuracy: hit rate and false triggers on real labelled recordings

### Takeaway
On quiet, isolated snaps the Apple classifier hits 95 to 98% at 0.5 to 1.5 s windows. The spike detector only looks as good on hits; its false triggers rule it out alone. Using the spike as a simple AND gate barely lowers false triggers.

### Cited Findings

**Data actually used**
- Snap clips: 199 FSD50K clips carry the "Finger_snapping" label (132 dev, 67 eval). 188 are labelled only as snapping; 187 of those had a findable onset, giving 701 snap events. 133 contain exactly one snap and are the main hit-rate set. The 11 clips mixing snaps with other labels were downloaded but not scored. — [FSD50K copy on Hugging Face](https://huggingface.co/datasets/Fhrozen/FSD50k)
- FSD50K is over 51k clips, over 100 h, manually labelled with 200 AudioSet classes. — [FSD50K paper](https://arxiv.org/abs/2010.00475)
- Negatives: 673 clips, 78.7 min. 200 from FSD50K eval (40 each clapping, computer keyboard, knock, cough, speech) and 473 from ESC-50 (12 classes, 40 each, less 7 sharing a Freesound source with the FSD50K clips). ESC-50 is 2,000 five-second clips, 40 per class, from Freesound, under a non-commercial licence. — [ESC-50](https://github.com/karolpiczak/ESC-50)
- Long speech: LibriSpeech dev-clean, 40 speakers, 5.39 h, no snaps expected. — [OpenSLR 12](https://www.openslr.org/resources/12/dev-clean.tar.gz)
- Total download about 855 MB. No synthetic snaps were used. The only artificial step is mixing real snaps into real speech, reported separately.

**Apple classifier, 0.75 overlap (measured, benchmark script below)**

| Window | Threshold | One-snap clips hit (n=133) | All snap events hit (n=701) | Negative clips falsely triggered (n=673) | False triggers per hour of speech (5.39 h) |
|---|---|---|---|---|---|
| 0.5 s | 0.5 | 98.5% | 91.3% | 12.9% | 5.9 |
| 0.5 s | 0.8 | 97.7% | 85.4% | 6.7% | 1.9 |
| 0.5 s | 0.9 | 94.7% | 81.7% | 4.6% | 0.9 |
| 1.0 s | 0.5 | 98.5% | 95.4% | 8.5% | 3.9 |
| **1.0 s** | **0.8** | **97.7%** | **92.4%** | **5.6%** | **1.3** |
| 1.0 s | 0.9 | 96.2% | 89.4% | 4.5% | 0.7 |
| 1.5 s | 0.5 | 97.0% | 95.3% | 6.8% | 3.7 |
| 1.5 s | 0.8 | 94.7% | 92.2% | 3.0% | 0.6 |
| 1.5 s | 0.9 | 94.7% | 89.2% | 2.7% | 0.0 (0 events) |
| 3.0 s | 0.5 | 88.7% | 90.4% | 2.7% | not measured at 0.75 |
| 3.0 s | 0.8 | 83.5% | 79.7% | 1.2% | not measured at 0.75 |

- Sampling error is real: 130 of 133 hits has a 95% interval of about 94% to 99%; 7 speech events in 5.39 h is about 0.5 to 2.7 per hour.
- All speech results (events in 5.39 h, thresholds 0.3 / 0.5 / 0.7 / 0.8 / 0.9): 0.5 s@0.5 overlap 58/22/10/8/4; 0.5@0.75 97/32/14/10/5; 1.0@0.5 45/13/5/4/3; 1.0@0.75 71/21/8/7/4; 1.0@0.9 129/43/18/11/5; 1.5@0.5 27/9/3/1/0; 1.5@0.75 58/20/7/3/0; 3.0@0.5 13/2/0/0/0; 3.0@0.9 35/15/5/2/1.

**What fools the classifier (clips triggered, 1.0 s window, 0.75 overlap, threshold 0.5 then 0.8)**

| Sound | n | @0.5 | @0.8 |
|---|---|---|---|
| Can opening (ESC-50) | 40 | 20 | 15 |
| Clapping (FSD50K) | 40 | 14 | 9 |
| Clapping (ESC-50) | 39 | 6 | 3 |
| Water drops (ESC-50) | 40 | 10 | 7 |
| Mouse click (ESC-50) | 40 | 2 | 2 |
| Keyboard (ESC-50 / FSD50K) | 37 / 40 | 1 / 1 | 1 / 0 |
| Knock (ESC-50 / FSD50K) | 38 / 40 | 0 / 1 | 0 / 0 |
| Cough (ESC-50 / FSD50K) | 39 / 40 | 0 / 0 | 0 / 0 |
| Speech clips (FSD50K) | 40 | 1 | 0 |
| Clock tick | 40 | 1 | 1 |
| Laughing, sneezing, footsteps, breathing | 40 each | 0 | 0 |

**Spike detector alone (measured).** Trigger: 2 ms level above 1 kHz jumps over the median of the previous second. "Shaped" also needs a 15 dB drop within 50 to 90 ms and at least 80% of energy above 1 kHz.

| Version | Rise needed | One-snap hit | Negative clips triggered | False triggers per hour of speech |
|---|---|---|---|---|
| Plain | 20 dB | 99.2% | 94.9% | 1,129 |
| Plain | 30 dB | 100% | 89.0% | 617 |
| Plain | 40 dB | 98.5% | 72.4% | 280 |
| Shaped | 20 dB | 92.5% | 43.5% | 193 |
| Shaped | 30 dB | 94.7% | 38.6% | 70 |
| Shaped | 40 dB | 93.2% | 30.2% | 23 |

**Both combined (measured)**
- Plain 20 dB spike AND classifier (1.0 s, 0.75, 0.8): 97.0% one-snap hit, 5.5% negative clips. Classifier alone: 97.7% and 5.6%. No useful accuracy gain.
- Shaped 30 dB spike AND the same classifier: 92.5% hit, 4.5% negative clips. It loses more hits than it saves.
- Requiring "finger_snapping" to also be the top label: 97.0% hit, 5.3% negative clips. Also marginal.
- The combination was not run on the long speech set: **not measured**.

**Snapping while someone talks (measured).** Each of the 133 single snaps was added to a random 6 s of LibriSpeech. Level is snap peak relative to speech peak.

| Setting | Threshold | Snap 10 dB quieter | Same peak | Snap 10 dB louder |
|---|---|---|---|---|
| 0.5 s, 0.75 | 0.5 / 0.8 | 15.8% / 9.8% | 33.1% / 22.6% | 56.4% / 44.4% |
| 1.0 s, 0.75 | 0.5 / 0.8 | 15.0% / 13.5% | 34.6% / 26.3% | 67.7% / 58.6% |
| 1.0 s, 0.9 | 0.5 / 0.8 | 19.5% / 13.5% | 40.6% / 32.3% | 72.9% / 61.7% |
| 1.5 s, 0.75 | 0.5 / 0.8 | 18.0% / 14.3% | 34.6% / 27.1% | 68.4% / 54.9% |
| Plain spike, 20 dB | n/a | 35.3% | 77.4% | 87.2% |

### Inferences
- For slide control, the safe usage pattern is to snap in a short pause, not mid-sentence. This follows from the speech-mix table.
- False triggers will cluster around claps (applause) and drink cans or clicks, which are plausible in a meeting room. A cooldown after each trigger limits the damage but does not remove it.
- Raising the threshold from 0.5 to 0.8 is worth it: about one hit in 133 lost, roughly two thirds of speech false triggers removed (1.0 s, 0.75).

### Gaps
- Real microphone, room, distance and fan noise: **not measured**. Freesound snaps are mostly close, clean recordings, so live hit rates will probably be lower.
- Apple does not publish the classifier's training data here. If it saw Freesound or AudioSet audio, these hit rates are optimistic.
- FSD50K labels cover a whole clip, not a time. Snap onsets were found by an automatic level detector above 1 kHz, which slightly favours the spike detector. Nobody listened to the clips. Missed "events" in multi-snap clips may include echoes or handling noise, so the one-snap set is the cleaner figure.
- Some "false" clapping or can triggers may be mislabelled clips. Not checked by ear.
- Spike levels are relative, since clip volumes are arbitrary. An absolute loudness threshold must be tuned on the actual Mac microphone.
- A double-snap rule was not measured. AudioSet was not used. LibriSpeech is read audiobook speech, not conversation or a live talk.

## Delay: window length and overlap

### Takeaway
Overlap sets the delay and window length sets the accuracy. A 1.0 s window with 0.75 overlap fires a median 0.25 s after the snap; the 3 s default is the worst choice for snaps.

### Cited Findings
- Delay here is snap onset to the **end of the first window that crosses the threshold**. It **excludes live microphone buffering**, model time and the key press. Measured on one-snap hits, threshold 0.8:

| Window | Overlap | New result every | One-snap hit | Delay p10 / median / p90 (ms) |
|---|---|---|---|---|
| 0.5 s | 0 | 500 ms | 66.9% | 148 / 279 / 440 |
| 0.5 s | 0.5 | 250 ms | 94.7% | 142 / 252 / 356 |
| 0.5 s | 0.75 | 125 ms | 97.7% | 133 / 199 / 270 |
| 0.5 s | 0.9 | 50 ms | 97.7% | 120 / 146 / 203 |
| 1.0 s | 0 | 1000 ms | 91.7% | 413 / 665 / 863 |
| 1.0 s | 0.5 | 500 ms | 96.2% | 166 / 354 / 564 |
| **1.0 s** | **0.75** | **250 ms** | **97.7%** | **144 / 251 / 360** |
| 1.0 s | 0.9 | 100 ms | 98.5% | 118 / 170 / 226 |
| 1.5 s | 0.5 | 750 ms | 91.0% | 256 / 453 / 719 |
| 1.5 s | 0.75 | 375 ms | 94.7% | 158 / 323 / 471 |
| 1.5 s | 0.9 | 150 ms | 96.2% | 123 / 210 / 307 |
| 3.0 s | 0.5 | 1500 ms | 72.2% | 957 / 1183 / 1395 |
| 3.0 s | 0.75 | 750 ms | 83.5% | 260 / 453 / 719 |
| 3.0 s | 0.9 | 300 ms | 86.5% | 175 / 337 / 511 |

- Higher overlap means more chances to be wrong: at 1.0 s and 0.8, speech false triggers were 0.7, 1.3 and 2.0 per hour for overlap 0.5, 0.75 and 0.9 (4, 7 and 11 events).
- **How much sound after the snap is needed** (measured; one window placed so it ends a set time after onset, threshold 0.8, n=133): 1.0 s window: 50 ms 0.8%, 100 ms 17.3%, 150 ms 86.5%, 200 ms 91.7%, 300 ms 98.5%. 0.5 s window: 100 ms 1.5%, 150 ms 77.4%, 200 ms 87.2%, 300 ms 95.5%.
- Same test on 4,805 spikes found in the negatives, 1.0 s window ending 300 ms after the spike, threshold 0.8: 1.3% of spikes accepted, 4.3% of the 673 clips triggered. Hits were 98.5%.
- When audio was fed at real-time pace from a file, the classifier's answer arrived a median 3 to 4 ms after the window's last audio was supplied (p95 4 to 5 ms, worst 67 ms). Model time is not the bottleneck.
- Apple says short windows suit short sounds, giving a drum tap as the example, and that "a duration of one second or longer is a great starting point". It also warns that confidence scores may change with window length. — [WWDC21 session 10036](https://developer.apple.com/videos/play/wwdc2021/10036/)

### Inferences
- The practical floor is about 0.15 to 0.3 s after the snap, because the model needs that much following audio. No overlap setting beats it.
- The best use of the spike detector is timing, not filtering: on a spike, wait 0.3 s and classify the last 1.0 s once. That gave 98.5% hits with a fixed 0.3 s delay and lets the classifier idle in silence. It is more code than a continuous request, whose median delay is already 0.25 s.

### Gaps
- End-to-end delay (microphone buffer to slide change): **not measured**.
- The spike-then-classify hits used the reference onset, not a live spike. The plain spike found 99.2% of the same snaps, so the chained rate would be about 98%; the chain itself was not run.

## CPU cost of continuous classification

### Takeaway
Cost is small: about 2% of one M5 core at 1.0 s / 0.75 when audio arrives in real time. CPU is not a reason to prefer the spike detector.

### Cited Findings
- Real-time paced (measured): one stream analyzer in one process, 35 s speech file fed in 20 ms pieces, first 5 s ignored, no `cool` wrapper and no background policy. 0.5 s/0.75: 2.8% of one core. 1.0 s/0.75: 2.1%. 1.0 s/0.9: 4.3%. 1.5 s/0.75: 1.5%.
- Full-speed file processing (measured): one thread, unthrottled; CPU time for 140 s of audio minus that for 20 s, divided by 120, which removes start-up. CPU ms per second of audio:

| Window | overlap 0.5 | overlap 0.75 | overlap 0.9 |
|---|---|---|---|
| 0.5 s | 4.8 | 10.5 | 22.6 |
| 1.0 s | 3.1 | 6.2 | 16.4 |
| 1.5 s | 2.3 | 4.4 | not measured |
| 3.0 s | 1.9 | not measured | 8.4 |

- The spike detector's level calculation cost 0.3 CPU ms per second of audio in numpy. This covers the envelope step only.
- Timings from the large accuracy runs are deliberately not used: they ran 8 threads and were partly moved to efficiency cores or throttled. Accuracy and window-based delay are unaffected by that.

### Inferences
- Real-time cost is higher than full-speed cost per second of audio (about 21 against 6 ms at 1.0 s/0.75), probably from per-buffer overhead and lower clock speeds when mostly idle. Use the real-time figure for planning.

### Gaps
- Battery and energy use, memory, microphone capture cost, and any work done outside the process (GPU, Neural Engine or system services): **not measured**. Older or Intel Macs: **not measured**.

## Snap acoustics and documented classifier limits

### Takeaway
A snap is a very short click with energy centred near 2 to 2.5 kHz and a tail of higher frequencies. The finger movement takes about 7 ms. I found no strong published spectrum study for finger snaps.

### Cited Findings
- Finger rotation in a snap takes 7.1 ± 3.4 ms (N = 5). This is the motion, not the sound's length. — [Acharya et al. 2021](https://par.nsf.gov/servlets/purl/10302108); the press release also says [seven milliseconds](https://www.eurekalert.org/news-releases/934621)
- One informal recording of one person put the spectral peak near 4,500 Hz. Weak evidence: single subject, unnamed recorder. — [arXiv 2403.09321](https://arxiv.org/html/2403.09321v1)
- Measured on the 133 one-snap FSD50K clips, first 30 ms (p10 / median / p90): strongest frequency 2,059 / 2,315 / 2,761 Hz; half of the energy lies below 2,153 / 2,449 / 6,097 Hz; 90% lies below 2,679 / 6,223 / 11,709 Hz. Level falls 20 dB in 3 / 5 / 18 ms. This disagrees with the 4,500 Hz figure; I trust the larger sample more.
- The built-in classifier accepts windows from 0.5 to 15 s and knows over 300 sounds. — [WWDC21 session 10036](https://developer.apple.com/videos/play/wwdc2021/10036/). Checked on this Mac: 303 labels, minimum 0.5 s, default window 3.0 s, default overlap 0.5, label `finger_snapping` present.
- Confidences are independent and do not add up to one, so each label can have its own threshold. Apple's sample uses 0.5. Apple also warns that some groups of sounds are hard to tell apart by audio alone. — [WWDC21 session 10036](https://developer.apple.com/videos/play/wwdc2021/10036/)
- `overlapFactor` is the overlap between successive windows and `windowDuration` is the audio sent per prediction. — [Apple SNClassifySoundRequest](https://developer.apple.com/documentation/soundanalysis/snclassifysoundrequest.md)
- The SoundCraft smartwatch prototype (UIST 2017) uses a microphone array to locate and classify hand-made sounds, tested in quiet and noise. — [SoundCraft abstract](https://hci.cs.umanitoba.ca/publications/details/soundcraft-enabling-spatial-interactions-on-smartwatches-using-hand-generat)

### Inferences
- The supported window range is expressed in 16,000ths of a second, which suggests a 16 kHz model that hears nothing above 8 kHz. Not confirmed by Apple text I read. Any microphone rate that keeps 2 to 8 kHz should do.

### Gaps
- Apple publishes no accuracy figure for `finger_snapping` that I found.
- A search summary credited SoundCraft with over 90% accuracy, but the abstract gives no number and the full text was blocked, so it is unverified.

### Appendix: rerunning the benchmark
Folder layout `<B>`: `scripts/`, `dl_meta/`, `dl_fsd/`, `dl_esc/`, `dl_libri/`, and a venv with numpy and scipy. Needs ffmpeg and swiftc. Get `dev.csv` and `eval.csv` from `https://huggingface.co/datasets/Fhrozen/FSD50k/resolve/main/labels/`, `esc50.csv` from `https://raw.githubusercontent.com/karolpiczak/ESC-50/master/meta/esc50.csv` (all into `dl_meta/`), and unpack LibriSpeech dev-clean into `dl_libri/`. Every clip gets 3 to 3.5 s of -70 dBFS noise either side so window alignment is random. False triggers within 1 s of each other count once. Wrap heavy steps in `~/.claude/bin/cool`.

```sh
python3 -I scripts/fetch.py $B && curl -sSL --fail -Z --parallel-max 12 -K $B/curl.cfg
swiftc -O scripts/classify.swift -o classify; swiftc -O scripts/live.swift -o live; ./classify --info
venv/bin/python -I scripts/prep.py $B
./classify list.txt 0.5:0,0.5:0.5,0.5:0.75,0.5:0.9,1:0,1:0.5,1:0.75,1:0.9,1.5:0,1.5:0.5,1.5:0.75,1.5:0.9,3:0,3:0.5,3:0.75,3:0.9 6 > win.csv
venv/bin/python -I scripts/speech.py $B
./classify speech.txt 0.5:0.5,0.5:0.75,1:0.5,1:0.75,1:0.9,1.5:0.5,1.5:0.75,3:0.5,3:0.9 6 > win_speech.csv
venv/bin/python -I scripts/analyse.py $B; venv/bin/python -I scripts/spike.py $B; venv/bin/python -I scripts/mix.py $B
./classify trig/list0.5.txt 0.5:0 4 > trig/win.csv; ./classify trig/list1.0.txt 1:0 4 >> trig/win.csv
./classify mix.txt 0.5:0.75,1:0.75,1:0.9,1.5:0.75 4 > win_mix.csv
venv/bin/python -I scripts/final.py $B
./classify one_file_list.txt 1:0.75 1 > /dev/null    # CPU cost on stderr; run on 140 s and 20 s files and subtract
./live some_35s.wav 1 0.75                            # real-time paced CPU and callback lag
```

#### Full measured table (all windows, overlaps, thresholds)
```
clips 187 one-snap clips 133 events 701 neg clips 673 neg min 78.7
win ov hop | th | hit clips | hit one-snap | hit events | delay one-snap ms p10 p50 p90 | FP clips % | FP events/h
0.5 0.0 0.500 | 0.3 | 82.9% | 78.2% | 71.8% | 141 283 460 | 12.8% | 91
0.5 0.0 0.500 | 0.5 | 78.1% | 72.9% | 65.8% | 143 277 442 | 8.6% | 59
0.5 0.0 0.500 | 0.7 | 74.9% | 69.9% | 61.2% | 146 277 436 | 5.9% | 38
0.5 0.0 0.500 | 0.8 | 72.7% | 66.9% | 56.3% | 148 279 440 | 4.6% | 29
0.5 0.0 0.500 | 0.9 | 67.4% | 59.4% | 51.6% | 160 287 427 | 2.8% | 18
0.5 0.5 0.250 | 0.3 | 97.9% | 98.5% | 91.0% | 117 235 338 | 15.9% | 120
0.5 0.5 0.250 | 0.5 | 96.3% | 96.2% | 87.4% | 131 238 344 | 11.3% | 84
0.5 0.5 0.250 | 0.7 | 94.7% | 95.5% | 83.0% | 138 245 355 | 7.7% | 52
0.5 0.5 0.250 | 0.8 | 93.6% | 94.7% | 79.7% | 142 252 356 | 5.6% | 36
0.5 0.5 0.250 | 0.9 | 89.8% | 89.5% | 75.0% | 162 268 371 | 3.9% | 24
0.5 0.75 0.125 | 0.3 | 97.9% | 98.5% | 94.2% | 109 164 230 | 19.0% | 140
0.5 0.75 0.125 | 0.5 | 97.9% | 98.5% | 91.3% | 119 175 238 | 12.9% | 97
0.5 0.75 0.125 | 0.7 | 96.3% | 97.7% | 88.2% | 130 191 256 | 9.1% | 65
0.5 0.75 0.125 | 0.8 | 96.3% | 97.7% | 85.4% | 133 199 270 | 6.7% | 46
0.5 0.75 0.125 | 0.9 | 93.6% | 94.7% | 81.7% | 141 209 286 | 4.6% | 29
0.5 0.9 0.050 | 0.3 | 97.9% | 98.5% | 95.3% | 96 126 162 | 23.8% | 171
0.5 0.9 0.050 | 0.5 | 97.9% | 98.5% | 93.2% | 108 138 187 | 16.0% | 117
0.5 0.9 0.050 | 0.7 | 96.8% | 97.7% | 91.2% | 117 141 195 | 11.1% | 82
0.5 0.9 0.050 | 0.8 | 96.3% | 97.7% | 89.0% | 120 146 203 | 8.6% | 60
0.5 0.9 0.050 | 0.9 | 95.2% | 96.2% | 85.9% | 125 155 245 | 6.4% | 40
1.0 0.0 1.000 | 0.3 | 96.3% | 97.0% | 89.0% | 401 673 880 | 6.8% | 43
1.0 0.0 1.000 | 0.5 | 94.7% | 94.7% | 84.6% | 411 670 874 | 4.5% | 30
1.0 0.0 1.000 | 0.7 | 93.0% | 92.5% | 82.0% | 411 662 863 | 3.7% | 22
1.0 0.0 1.000 | 0.8 | 92.0% | 91.7% | 78.9% | 413 665 863 | 3.3% | 20
1.0 0.0 1.000 | 0.9 | 88.8% | 90.2% | 76.3% | 419 665 862 | 2.8% | 16
1.0 0.5 0.500 | 0.3 | 97.3% | 98.5% | 95.0% | 140 339 536 | 10.0% | 60
1.0 0.5 0.500 | 0.5 | 96.8% | 97.7% | 92.3% | 152 346 553 | 6.4% | 40
1.0 0.5 0.500 | 0.7 | 96.3% | 97.0% | 90.3% | 162 352 556 | 4.6% | 30
1.0 0.5 0.500 | 0.8 | 95.7% | 96.2% | 88.6% | 166 354 564 | 4.0% | 25
1.0 0.5 0.500 | 0.9 | 92.5% | 94.7% | 85.4% | 173 355 578 | 3.6% | 20
1.0 0.75 0.250 | 0.3 | 98.4% | 98.5% | 97.0% | 107 221 334 | 12.5% | 82
1.0 0.75 0.250 | 0.5 | 97.9% | 98.5% | 95.4% | 130 238 345 | 8.5% | 51
1.0 0.75 0.250 | 0.7 | 97.9% | 98.5% | 94.2% | 140 244 355 | 6.4% | 40
1.0 0.75 0.250 | 0.8 | 97.3% | 97.7% | 92.4% | 144 251 360 | 5.6% | 35
1.0 0.75 0.250 | 0.9 | 95.7% | 96.2% | 89.4% | 151 256 362 | 4.5% | 27
1.0 0.9 0.100 | 0.3 | 98.4% | 98.5% | 97.0% | 95 153 203 | 14.7% | 101
1.0 0.9 0.100 | 0.5 | 98.4% | 98.5% | 96.1% | 107 162 220 | 10.1% | 62
1.0 0.9 0.100 | 0.7 | 97.9% | 98.5% | 94.7% | 110 167 225 | 7.4% | 50
1.0 0.9 0.100 | 0.8 | 97.3% | 98.5% | 93.4% | 118 170 226 | 7.0% | 44
1.0 0.9 0.100 | 0.9 | 95.7% | 97.7% | 91.3% | 128 175 234 | 5.3% | 34
1.5 0.0 1.500 | 0.3 | 91.4% | 90.2% | 89.9% | 906 1165 1364 | 5.5% | 43
1.5 0.0 1.500 | 0.5 | 90.9% | 89.5% | 87.6% | 912 1167 1365 | 4.0% | 30
1.5 0.0 1.500 | 0.7 | 88.8% | 86.5% | 83.9% | 911 1162 1359 | 2.1% | 18
1.5 0.0 1.500 | 0.8 | 85.6% | 83.5% | 81.0% | 912 1152 1355 | 1.8% | 15
1.5 0.0 1.500 | 0.9 | 78.1% | 75.2% | 74.9% | 906 1146 1353 | 1.8% | 14
1.5 0.5 0.750 | 0.3 | 95.2% | 95.5% | 95.7% | 245 441 688 | 7.1% | 43
1.5 0.5 0.750 | 0.5 | 94.1% | 94.0% | 93.4% | 245 444 691 | 5.8% | 35
1.5 0.5 0.750 | 0.7 | 92.5% | 91.7% | 91.2% | 256 453 732 | 3.1% | 21
1.5 0.5 0.750 | 0.8 | 91.4% | 91.0% | 88.9% | 256 453 719 | 2.5% | 16
1.5 0.5 0.750 | 0.9 | 88.8% | 89.5% | 85.7% | 266 453 722 | 2.1% | 14
1.5 0.75 0.375 | 0.3 | 97.3% | 97.7% | 97.3% | 131 285 433 | 8.9% | 58
1.5 0.75 0.375 | 0.5 | 96.3% | 97.0% | 95.3% | 138 286 434 | 6.8% | 40
1.5 0.75 0.375 | 0.7 | 94.7% | 94.7% | 93.6% | 158 306 451 | 3.6% | 24
1.5 0.75 0.375 | 0.8 | 94.7% | 94.7% | 92.2% | 158 323 471 | 3.0% | 18
1.5 0.75 0.375 | 0.9 | 92.5% | 94.7% | 89.2% | 190 333 484 | 2.7% | 16
1.5 0.9 0.150 | 0.3 | 97.9% | 98.5% | 98.4% | 88 150 266 | 10.7% | 68
1.5 0.9 0.150 | 0.5 | 96.8% | 97.7% | 97.0% | 102 169 274 | 7.3% | 46
1.5 0.9 0.150 | 0.7 | 95.7% | 96.2% | 96.0% | 117 193 307 | 5.5% | 36
1.5 0.9 0.150 | 0.8 | 95.2% | 96.2% | 94.0% | 123 210 307 | 4.3% | 27
1.5 0.9 0.150 | 0.9 | 94.1% | 94.7% | 91.4% | 137 227 311 | 3.3% | 18
3.0 0.0 3.000 | 0.3 | 82.4% | 78.2% | 86.2% | 2449 2670 2860 | 2.1% | 13
3.0 0.0 3.000 | 0.5 | 73.3% | 67.7% | 78.2% | 2491 2665 2855 | 1.0% | 8
3.0 0.0 3.000 | 0.7 | 60.4% | 52.6% | 69.5% | 2492 2674 2840 | 0.6% | 3
3.0 0.0 3.000 | 0.8 | 51.3% | 40.6% | 60.3% | 2495 2675 2832 | 0.4% | 2
3.0 0.0 3.000 | 0.9 | 34.8% | 21.8% | 45.5% | 2504 2682 2777 | 0.1% | 1
3.0 0.5 1.500 | 0.3 | 92.5% | 92.5% | 93.3% | 876 1175 1381 | 3.1% | 30
3.0 0.5 1.500 | 0.5 | 85.6% | 85.0% | 88.0% | 928 1175 1379 | 1.9% | 18
3.0 0.5 1.500 | 0.7 | 80.2% | 78.2% | 81.7% | 949 1178 1401 | 1.0% | 8
3.0 0.5 1.500 | 0.8 | 74.9% | 72.2% | 73.5% | 957 1183 1395 | 0.9% | 7
3.0 0.5 1.500 | 0.9 | 59.9% | 54.1% | 61.2% | 941 1185 1414 | 0.4% | 4
3.0 0.75 0.750 | 0.3 | 94.1% | 94.0% | 94.7% | 257 453 728 | 4.5% | 30
3.0 0.75 0.750 | 0.5 | 89.3% | 88.7% | 90.4% | 256 451 701 | 2.7% | 18
3.0 0.75 0.750 | 0.7 | 87.7% | 87.2% | 86.4% | 264 457 715 | 1.6% | 11
3.0 0.75 0.750 | 0.8 | 83.4% | 83.5% | 79.7% | 260 453 719 | 1.2% | 8
3.0 0.75 0.750 | 0.9 | 75.4% | 74.4% | 72.0% | 270 471 722 | 0.6% | 5
3.0 0.9 0.300 | 0.3 | 95.2% | 96.2% | 95.7% | 153 287 446 | 5.5% | 32
3.0 0.9 0.300 | 0.5 | 93.0% | 93.2% | 94.3% | 161 297 455 | 3.4% | 23
3.0 0.9 0.300 | 0.7 | 90.9% | 91.0% | 89.3% | 174 320 476 | 1.9% | 12
3.0 0.9 0.300 | 0.8 | 86.1% | 86.5% | 84.0% | 175 337 511 | 1.8% | 10
3.0 0.9 0.300 | 0.9 | 80.2% | 79.7% | 77.6% | 217 373 520 | 1.2% | 8

FP clips by group (window:overlap@th)
group n 0.5@0.5 0.5@0.8 1.0@0.5 1.0@0.8 1.5@0.5 1.5@0.8 3.0@0.5 3.0@0.8
esc_breathing 40 0 0 0 0 0 0 0 0
esc_can_opening 40 26 17 20 15 18 10 9 5
esc_clapping 39 24 10 6 3 8 1 0 0
esc_clock_tick 40 1 0 1 1 0 0 0 0
esc_coughing 39 0 0 0 0 0 0 0 0
esc_door_wood_knock 38 0 0 0 0 0 0 0 0
esc_footsteps 40 1 0 0 0 0 0 0 0
esc_keyboard_typing 37 1 0 1 1 0 0 0 0
esc_laughing 40 0 0 0 0 0 0 0 0
esc_mouse_click 40 2 1 2 2 3 0 0 0
esc_sneezing 40 5 0 0 0 0 0 0 0
esc_water_drops 40 7 4 10 7 5 3 3 0
fsd_clapping 40 17 11 14 9 10 5 5 2
fsd_computer_keyboard 40 2 2 1 0 0 0 0 0
fsd_cough 40 0 0 0 0 0 0 0 0
fsd_knock 40 0 0 1 0 1 0 0 0
fsd_speech 40 1 0 1 0 1 1 1 1
```

#### scripts/fetch.py
```py
"""Download benchmark clips. usage: python3 -I fetch.py <bench dir>"""
import csv,sys,os,random,subprocess
R=sys.argv[1]; H="https://huggingface.co/datasets/Fhrozen/FSD50k/resolve/main/clips"
E="https://raw.githubusercontent.com/karolpiczak/ESC-50/master/audio"
rows=[];urls=[]
fsd=[]
for sp in("dev","eval"):
    for r in csv.DictReader(open(f"{R}/dl_meta/{sp}.csv")):
        fsd.append((sp,int(r["fname"]),set(r["labels"].split(","))))
rnd=random.Random(1)
for sp,i,l in fsd:
    if "Finger_snapping" in l:
        rows.append((f"dl_fsd/{sp}_{i}.wav","snap_clean" if l<={"Finger_snapping","Hands"} else "snap_mixed",sp,"|".join(sorted(l))))
        urls.append((f"{H}/{sp}/{i}.wav",rows[-1][0]))
for lab in("Clapping","Computer_keyboard","Knock","Cough","Speech"):   # negatives, eval split only
    c=[x for x in fsd if x[0]=="eval" and lab in x[2] and "Finger_snapping" not in x[2]]
    for sp,i,l in rnd.sample(c,min(40,len(c))):
        p=f"dl_fsd/{sp}_{i}.wav"
        if p in {r[0] for r in rows}: continue
        rows.append((p,"fsd_"+lab.lower(),sp,"|".join(sorted(l)))); urls.append((f"{H}/{sp}/{i}.wav",p))
C={"clapping","keyboard_typing","mouse_click","door_wood_knock","coughing","laughing","footsteps","can_opening","clock_tick","water_drops","sneezing","breathing"}
for r in csv.DictReader(open(f"{R}/dl_meta/esc50.csv")):
    if r["category"] in C:
        p="dl_esc/"+os.path.basename(r["filename"]); rows.append((p,"esc_"+r["category"],"esc",r["category"])); urls.append((f"{E}/{r['filename']}",p))
csv.writer(open(f"{R}/clips.csv","w")).writerows(rows)
open(f"{R}/curl.cfg","w").write("\n".join(f'url="{u}"\noutput="{R}/{p}"' for u,p in urls))
print(len(rows))
```

#### scripts/common.py
```py
import csv,sys,json,numpy as np
from scipy.io import wavfile
from scipy.signal import butter,sosfilt
SR=44100
def load(p):
    sr,x=wavfile.read(p); assert sr==SR and x.ndim==1; return x.astype(np.float32)/32768
def env(x,hz=1000,ms=2):                      # high-passed RMS envelope, dB, one value per 1 ms
    y=sosfilt(butter(4,hz,"hp",fs=SR,output="sos"),x)**2
    h=SR//1000; c=np.concatenate([[0],np.cumsum(y,dtype=np.float64)]); i=np.arange(0,max(1,len(y)-ms*h),h)
    return 10*np.log10((c[i+ms*h]-c[i])/(ms*h)+1e-12)
def onsets(x):                                # reference snap onsets inside a snap-only clip
    e=env(np.concatenate([np.zeros(2205,np.float32),x,np.zeros(2205,np.float32)])); m=e.max(); out=[]; i=0
    while i<len(e):
        if e[i]>m-15 and e[i]-e[max(0,i-30):max(1,i-10)].max(initial=-120)>12:   # within 15 dB of loudest, 12 dB jump
            k=i+int(np.argmax(e[i:i+20])); j=k
            while j>0 and e[j-1]>e[k]-20 and k-j<20: j-=1
            out.append((j/1000-.05,float(e[k]))); i=k+150
        else: i+=1
    return out
```

#### scripts/prep.py
```py
"""Pad every clip with 3-3.5 s of -70 dBFS noise either side (random window phase); write reference onsets."""
import sys; R=sys.argv[1]; sys.path.insert(0,R+"/scripts")
from common import *
rng=np.random.default_rng(7); meta=[]
for p,g,s,l in csv.reader(open(R+"/clips.csv")):
    x=load(f"{R}/{p}"); n=len(x); f=min(220,n//2); r=np.linspace(0,1,f); y=x.copy(); y[:f]*=r; y[-f:]*=r[::-1]
    pre=int(SR*(3+rng.random()/2)); z=np.concatenate([np.zeros(pre),y,np.zeros(int(3.5*SR))])+rng.normal(0,10**(-70/20),pre+n+int(3.5*SR))
    q=f"{R}/prep/{p.split('/')[-1]}"; wavfile.write(q,SR,(np.clip(z,-1,1)*32767).astype(np.int16))
    meta.append(dict(path=q,group=g,split=s,labels=l,pre=pre/SR,dur=n/SR,src=p.split("/")[-1].split("-")[1] if s=="esc" else p.split("_")[-1][:-4],
      on=[(pre/SR+t,d) for t,d in onsets(x)] if g=="snap_clean" else []))
json.dump(meta,open(R+"/meta.json","w")); open(R+"/list.txt","w").write("\n".join(m["path"] for m in meta))
c=[len(m["on"]) for m in meta if m["group"]=="snap_clean"]; print("snap_clean events",sum(c),"hist",np.bincount(c))
fs={m["src"] for m in meta if m["split"]!="esc"}; print("esc/fsd shared freesound ids",sum(m["src"] in fs for m in meta if m["split"]=="esc"))
```

#### scripts/speech.py
```py
"""LibriSpeech -> one 16 kHz wav per speaker (long continuous speech), and snap-over-speech mixes."""
import sys,glob,os,subprocess; R=sys.argv[1]
os.makedirs(R+"/speech",exist_ok=True)
for sp in sorted(glob.glob(R+"/dl_libri/LibriSpeech/dev-clean/*")):
    o=f"{R}/speech/{os.path.basename(sp)}.wav"; l=o+".txt"
    open(l,"w").write("".join(f"file '{f}'\n" for f in sorted(glob.glob(sp+"/*/*.flac"))))
    subprocess.run(["ffmpeg","-v","error","-y","-f","concat","-safe","0","-i",l,"-c:a","pcm_s16le",o],check=True)
open(R+"/speech.txt","w").write("\n".join(sorted(glob.glob(R+"/speech/*.wav"))))
```

#### scripts/analyse.py
```py
"""Hit rate, delay and false triggers of the Apple classifier."""
import sys; R=sys.argv[1]; sys.path.insert(0,R+"/scripts")
from common import *
from collections import defaultdict
TH=(.3,.5,.7,.8,.9)
meta=json.load(open(R+"/meta.json")); W=defaultdict(list)
for p,w,o,t,d,s,l,c in csv.reader(open(R+"/win.csv")): W[p,float(w),float(o)].append((float(t),float(t)+float(d),float(s)))
cfg=sorted({k[1:] for k in W})
fsdids={m["src"] for m in meta if m["split"]!="esc"}
snap=[m for m in meta if m["group"]=="snap_clean" and m["on"]]; one=[m for m in snap if len(m["on"])==1]
neg=[m for m in meta if not m["group"].startswith("snap") and not(m["split"]=="esc" and m["src"] in fsdids)]
def best(m,c,on): return max((s for a,b,s in W[(m["path"],)+c] if a<=on and b>=on+.02),default=0)
def merged(ts,gap=1.0):
    n=0;last=-9
    for t in ts:
        if t-last>gap:n+=1
        last=t
    return n
if __name__=="__main__":
    ev=[(m,t) for m in snap for t,_ in m["on"]]
    print("clips",len(snap),"one-snap clips",len(one),"events",len(ev),"neg clips",len(neg),"neg min %.1f"%(sum(m["dur"] for m in neg)/60))
    print("win ov hop | th | hit clips | hit one-snap | hit events | delay one-snap ms p10 p50 p90 | FP clips % | FP events/h")
    for c in cfg:
        for th in TH:
            hc=np.mean([any(best(m,c,t)>=th for t,_ in m["on"]) for m in snap]); h1=[best(m,c,m["on"][0][0])>=th for m in one]
            he=np.mean([best(m,c,t)>=th for m,t in ev])
            dl=[min(b for a,b,s in W[(m["path"],)+c] if a<=m["on"][0][0] and b>=m["on"][0][0]+.02 and s>=th)-m["on"][0][0] for m,h in zip(one,h1) if h]
            fp=[merged([b for a,b,s in W[(m["path"],)+c] if s>=th]) for m in neg]
            q=np.percentile(dl,[10,50,90])*1000 if dl else [0]*3
            print(f"{c[0]} {c[1]} {c[0]*(1-c[1]):.3f} | {th} | {hc:.1%} | {np.mean(h1):.1%} | {he:.1%} | {q[0]:.0f} {q[1]:.0f} {q[2]:.0f} | {np.mean([f>0 for f in fp]):.1%} | {sum(fp)/sum(m['dur'] for m in neg)*3600:.0f}")
    print("\nFP clips by group (window:overlap@th)"); G=sorted({m["group"] for m in neg})
    cols=[((.5,.75),.5),((.5,.75),.8),((1.,.75),.5),((1.,.75),.8),((1.5,.75),.5),((1.5,.75),.8),((3.,.75),.5),((3.,.75),.8)]
    print("group n",*[f"{c[0]}@{t}" for c,t in cols])
    for g in G:
        ms=[m for m in neg if m["group"]==g]; print(g,len(ms),*[sum(any(s>=t for *_,s in W[(m["path"],)+c]) for m in ms) for c,t in cols])
```

#### scripts/spike.py
```py
"""Spike detector alone, spike+classifier, and snap acoustics."""
import sys; R=sys.argv[1]; sys.path.insert(0,R+"/scripts")
from analyse import *
from scipy.signal import welch
from scipy.ndimage import median_filter
def spikes(x,rise,shaped):
    e=np.maximum(env(x),-75); n=len(e); out=[]; i=50
    d=e[::20]; fl=np.repeat([np.median(d[max(0,k-50):k]) if k else e[0] for k in range(len(d))],20)[:n]   # floor: median of previous 1 s
    while i<n:
        if e[i]>fl[i]+rise and e[i]>e[i-15:i-5].max()+10:
            k=i+int(np.argmax(e[i:i+15])); ok=True
            if shaped:                                   # short decay and energy mostly above 1 kHz
                ok=e[k+50:k+90].mean()<e[k]-15 if k+90<n else False
                s=x[max(0,(k-2))*44:(k+12)*44]; P=np.abs(np.fft.rfft(s*np.hanning(len(s)),4096))**2; f=np.fft.rfftfreq(4096,1/SR)
                ok=ok and P[f>1000].sum()>.8*P[f>100].sum()
            if ok: out.append(k/1000); i=k+300; continue
            i=k+30
        else: i+=1
    return out
if __name__=="__main__":
    X={m["path"]:load(m["path"]) for m in snap+neg}
    A=[]                                                # acoustics of one-snap clips
    for m in one:
        x=X[m["path"]]; o=int(m["on"][0][0]*SR); s=x[max(0,o-44):o+int(.03*SR)]; P=np.abs(np.fft.rfft(s*np.hanning(len(s)),8192))**2; f=np.fft.rfftfreq(8192,1/SR); P[f<200]=0; C=np.cumsum(P)/P.sum()
        e=env(x)[int(m["on"][0][0]*1000):]; k=int(np.argmax(e[:30])); b=np.where(e[k:]<e[k]-20)[0]
        A.append((f[np.argmax(P)],f[np.searchsorted(C,.1)],f[np.searchsorted(C,.5)],f[np.searchsorted(C,.9)],b[0] if len(b) else np.nan))
    print("acoustics p10/p50/p90 over",len(A)); 
    for n,c in zip(("peak Hz","10% energy Hz","median energy Hz","90% energy Hz","ms to -20dB"),np.array(A).T): print(n,np.nanpercentile(c,[10,50,90]).round())
    hrs=sum(m["dur"] for m in neg)/3600; c1=[((.5,.75),.5),((1.,.75),.5),((1.,.75),.8),((1.5,.75),.5)]
    print("rise shaped | hit one-snap | hit events | FP clips % | FP events/h || with classifier: win@th hit one-snap, FP clips %, FP events/h")
    for sh in(False,True):
        for r in(10,15,20,30,40):
            S={p:spikes(x,r,sh) for p,x in X.items()}
            near=lambda m,t:any(-.02<=s-t<=.05 for s in S[m["path"]])
            row=[f"{r} {sh} | {np.mean([near(m,m['on'][0][0]) for m in one]):.1%} | {np.mean([near(m,t) for m in snap for t,_ in m['on']]):.1%} | {np.mean([len(S[m['path']])>0 for m in neg]):.1%} | {sum(merged(S[m['path']]) for m in neg)/hrs:.0f} |"]
            for c,t in c1:
                conf=[[s for s in S[m["path"]] if best(m,c,s)>=t] for m in neg]
                row.append(f"| {c[0]}@{t}: {np.mean([near(m,m['on'][0][0]) and best(m,c,m['on'][0][0])>=t for m in one]):.1%} {np.mean([len(z)>0 for z in conf]):.1%} {sum(map(merged,conf))/hrs:.0f}")
            print(*row)
            if r==20: print("   FP clips by group",{g:sum(len(S[m['path']])>0 for m in neg if m['group']==g) for g in sorted({m['group'] for m in neg})})
```

#### scripts/mix.py
```py
"""Build (a) event-triggered windows, (b) snap-over-speech mixes."""
import sys; R=sys.argv[1]; sys.path.insert(0,R+"/scripts")
from spike import *
from scipy.signal import resample_poly
import glob,os
os.makedirs(R+"/trig",exist_ok=True); rng=np.random.default_rng(3); L=[]
E1=[(m,m["on"][0][0]) for m in one]; N1=[(m,s) for m in neg for s in spikes(load(m["path"]),15,False)]
json.dump([(m["path"],m["group"],s) for m,s in N1],open(R+"/trig/neg.json","w")); C={}
for W0 in(.5,1.):
    for d in(.05,.1,.15,.2,.3,.4):
        for nm,E in(("pos",E1),("neg",N1)):
            b=[]
            for m,t in E:
                x=C.setdefault(m["path"],load(m["path"])); a=int(round((t+d-W0)*SR)); b.append(x[a:a+int(W0*SR)])
            p=f"{R}/trig/{nm}_{W0}_{d}.wav"; wavfile.write(p,SR,(np.concatenate(b)*32767).astype(np.int16)); L.append((p,W0))
for w in(.5,1.): open(f"{R}/trig/list{w}.txt","w").write("\n".join(p for p,a in L if a==w))
os.makedirs(R+"/mix",exist_ok=True); M=[]; sp=sorted(glob.glob(R+"/speech/*.wav"))
for i,(m,t) in enumerate(E1):
    sr,y=wavfile.read(sp[i%len(sp)]); a=int(rng.integers(0,len(y)-8*sr)); y=resample_poly(y[a:a+6*sr].astype(np.float64),441,160)/32768; y*=.25/np.abs(y).max()
    x=load(m["path"]); o=int(t*SR); s=x[o-400:o+SR//2].copy(); s*=np.concatenate([np.ones(len(s)-4410),np.linspace(1,0,4410)]); s/=np.abs(s).max(); q=int((3+rng.random()/2)*SR)
    for g in(-10,0,10):
        z=y.copy(); z[q:q+len(s)]+=s*.25*10**(g/20); p=f"{R}/mix/{i}_{g}.wav"; wavfile.write(p,SR,(np.clip(z,-1,1)*32767).astype(np.int16)); M.append((p,g,(q+400)/SR))
json.dump(M,open(R+"/mix.json","w")); open(R+"/mix.txt","w").write("\n".join(p for p,*_ in M)); print(len(E1),len(N1),len(M))
```

#### scripts/final.py
```py
import sys; R=sys.argv[1]; sys.path.insert(0,R+"/scripts")
from spike import *
import glob
S=defaultdict(list)
for p,w,o,t,d,s,l,c in csv.reader(open(R+"/win_speech.csv")): S[float(w),float(o)].append((p,float(t)+float(d),float(s)))
sp=sorted({x[0] for v in S.values() for x in v}); H=sum(wavfile.read(p)[1].shape[0]/16000 for p in sp)/3600
print("SPEECH hours %.2f speakers %d; false-trigger events total (per h)"%(H,len(sp)))
for c in sorted(S):
    by=defaultdict(list)
    for p,t,s in S[c]: by[p].append((t,s))
    r=[sum(merged(sorted(t for t,s in v if s>=th)) for v in by.values()) for th in TH]; print(c,*[f"{th}:{n} ({n/H:.1f})" for th,n in zip(TH,r)])
from scipy.signal import resample_poly
for sh in(False,True):
    n=[0,0,0]
    for p in sp:
        x=resample_poly(wavfile.read(p)[1].astype(np.float32)/32768,441,160).astype(np.float32)
        for i,r in enumerate((20,30,40)): n[i]+=merged(spikes(x,r,sh))
    print("spike on speech shaped",sh,"rise20/30/40",n,[round(a/H) for a in n])
T=defaultdict(list)
for p,w,o,t,d,s,l,c in csv.reader(open(R+"/trig/win.csv")): T[p.split("/")[-1][:-4]].append((float(t),float(s)))
N=json.load(open(R+"/trig/neg.json")); print("TRIGGERED window: W, post-onset s | hit@.3/.5/.8 | neg spikes accepted % | neg clips % (of 673)")
for W0 in(.5,1.):
    for d in(.05,.1,.15,.2,.3,.4):
        P=[s for _,s in sorted(T[f"pos_{W0}_{d}"])]; Q=[s for _,s in sorted(T[f"neg_{W0}_{d}"])]; assert abs(len(P)-len(one))<=1 and abs(len(Q)-len(N))<=1,(len(P),len(Q),len(N))
        print(W0,d,"|",*[f"{np.mean(np.array(P)>=t):.1%}" for t in(.3,.5,.8)],"|",*[f"{np.mean(np.array(Q)>=t):.1%}" for t in(.3,.5,.8)],"|",*[f"{len({N[i][0] for i,q in enumerate(Q[:len(N)]) if q>=t})/len(neg):.1%}" for t in(.3,.5,.8)])
M={p:(g,t) for p,g,t in json.load(open(R+"/mix.json"))}; X=defaultdict(float)
for p,w,o,t,d,s,l,c in csv.reader(open(R+"/win_mix.csv")):
    g,on=M[p]; k=(float(w),float(o),g,p); X[k]=max(X[k],float(s)*(float(t)<=on and float(t)+float(d)>=on+.02))
print("SNAP OVER SPEECH hit@.3/.5/.8, n=133 each")
for w,o in((.5,.75),(1.,.75),(1.,.9),(1.5,.75)):
    for g in(-10,0,10): v=np.array([s for k,s in X.items() if k[:3]==(w,o,g)]); print(w,o,f"{g:+d} dB",len(v),*[f"{(v>=t).mean():.1%}" for t in(.3,.5,.8)])
for sh in(False,True): print("spike rise20 shaped",sh,{g:f"{np.mean([any(-.02<=s-t<=.05 for s in spikes(load(p),20,sh)) for p,(h,t) in M.items() if h==g]):.1%}" for g in(-10,0,10)})
```

#### scripts/classify.swift
```swift
// usage: classify <list.txt> <configs "win:ov,win:ov"> <jobs>   -> CSV on stdout: path,win,ov,t0,dur,snap_conf,top_label,top_conf
// "classify --info" prints supported window lengths, sample rates and snap-like labels.
import AVFoundation
import SoundAnalysis
final class Obs: NSObject, SNResultsObserving {
    let tag: String; var out = ""; var err: Error?
    init(_ t: String) { tag = t }
    func request(_ r: SNRequest, didProduce res: SNResult) {
        guard let c = res as? SNClassificationResult, let top = c.classifications.first else { return }
        let s = c.classification(forIdentifier: "finger_snapping")!.confidence
        out += "\(tag),\(c.timeRange.start.seconds),\(c.timeRange.duration.seconds),\(s),\(top.identifier),\(top.confidence)\n"
    }
    func request(_ r: SNRequest, didFailWithError e: Error) { err = e }
}
let a = CommandLine.arguments
if a[1] == "--info" {
    let r = try SNClassifySoundRequest(classifierIdentifier: .version1)
    print("constraint", r.windowDurationConstraint, "\ndefault window", r.windowDuration.seconds, "default overlap", r.overlapFactor, "labels", r.knownClassifications.count)
    print(r.knownClassifications.filter { l in ["snap","clap","click","typ","knock","tap","cough"].contains { l.contains($0) } })
    exit(0)
}
let files = try String(contentsOfFile: a[1], encoding: .utf8).split(separator: "\n").map(String.init)
let cfgs = a[2].split(separator: ",").map { $0.split(separator: ":").map { Double($0)! } }
let lock = NSLock(); var next = 0
let t0 = Date(); var audio = 0.0
DispatchQueue.concurrentPerform(iterations: Int(a[3])!) { _ in
    while true {
        lock.lock(); let i = next; next += 1; lock.unlock()
        if i >= files.count { return }
        autoreleasepool {
            do {
                let url = URL(fileURLWithPath: files[i])
                let an = try SNAudioFileAnalyzer(url: url)
                var obs: [Obs] = []
                for c in cfgs {
                    let r = try SNClassifySoundRequest(classifierIdentifier: .version1)
                    r.windowDuration = CMTime(seconds: c[0], preferredTimescale: 48000); r.overlapFactor = c[1]
                    let o = Obs("\(files[i]),\(c[0]),\(c[1])"); obs.append(o); try an.add(r, withObserver: o)
                }
                an.analyze()
                let f = try AVAudioFile(forReading: url)
                lock.lock(); audio += Double(f.length) / f.fileFormat.sampleRate
                for o in obs { print(o.out, terminator: ""); if let e = o.err { FileHandle.standardError.write("ERR \(o.tag) \(e)\n".data(using: .utf8)!) } }
                lock.unlock()
            } catch { FileHandle.standardError.write("ERR \(files[i]) \(error)\n".data(using: .utf8)!) }
        }
    }
}
var u = rusage(); getrusage(RUSAGE_SELF, &u)
let cpu = Double(u.ru_utime.tv_sec + u.ru_stime.tv_sec) + Double(u.ru_utime.tv_usec + u.ru_stime.tv_usec) / 1e6
FileHandle.standardError.write(String(format: "audio_s=%.1f wall_s=%.2f cpu_s=%.2f\n", audio, -t0.timeIntervalSinceNow, cpu).data(using: .utf8)!)
```

#### scripts/live.swift
```swift
// Feeds a wav to SNAudioStreamAnalyzer at real-time pace (no microphone). usage: live file win overlap
import AVFoundation
import SoundAnalysis
var fed = 0.0; var lag: [Double] = []; var fedAt: [(Double, Date)] = []; let lk = NSLock()
final class O: NSObject, SNResultsObserving {
    func request(_ r: SNRequest, didProduce res: SNResult) {
        guard let c = res as? SNClassificationResult else { return }
        let now = Date(), end = c.timeRange.end.seconds
        lk.lock(); if let f = fedAt.first(where: { $0.0 >= end - 1e-3 }) { lag.append(now.timeIntervalSince(f.1) * 1000) }; lk.unlock()
    }
}
func cpu() -> Double { var u = rusage(); getrusage(RUSAGE_SELF, &u); return Double(u.ru_utime.tv_sec + u.ru_stime.tv_sec) + Double(u.ru_utime.tv_usec + u.ru_stime.tv_usec) / 1e6 }
let a = CommandLine.arguments
let f = try AVAudioFile(forReading: URL(fileURLWithPath: a[1])), fmt = f.processingFormat
let an = SNAudioStreamAnalyzer(format: fmt), r = try SNClassifySoundRequest(classifierIdentifier: .version1), o = O()
r.windowDuration = CMTime(seconds: Double(a[2])!, preferredTimescale: 48000); r.overlapFactor = Double(a[3])!
try an.add(r, withObserver: o)
let n = AVAudioFrameCount(fmt.sampleRate * 0.02); var pos: Int64 = 0; let t0 = Date(); var c0 = 0.0, w0 = Date()
while true {
    let b = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: n)!; try? f.read(into: b, frameCount: n)
    if b.frameLength < n { break }
    fed += 0.02; lk.lock(); fedAt.append((fed, Date())); lk.unlock()
    if abs(fed - 5) < 0.005 { c0 = cpu(); w0 = Date() }       // skip model load
    an.analyze(b, atAudioFramePosition: pos); pos += Int64(n)
    let d = fed - Date().timeIntervalSince(t0); if d > 0 { Thread.sleep(forTimeInterval: d) }
}
let used = cpu() - c0, wall = Date().timeIntervalSince(w0); lag.sort()
print(String(format: "win %@ ov %@: %.1f%% of one core over %.0f s, results %d, window-end to callback ms p50 %.0f p95 %.0f max %.0f", a[2], a[3], used / wall * 100, wall, lag.count, lag[lag.count/2], lag[lag.count*95/100], lag.last!))
```
